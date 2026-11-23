// Funcion Externa ANALIZAR_ARCHIVO_CARTOLA (abm/formatos_cartolas_bancos, change dreg-formatos-cartola-carga-archivo).
// Analiza un archivo de muestra del banco (Excel .xls/.xlsx, CSV o TXT) y propone la configuracion del formato:
// separador, lineas de encabezado a saltar y, por columna, el dato que contiene (idioma del banco:
// DEBE = debito/cargo, HABER = credito/abono), tipo, formato de fecha y separadores numericos.
// No escribe nada. Lector de Excel: misma logica que LEER_EXCEL_CARTOLA (copiada abajo, sin librerias externas).
// Parametro (JSON): CONTENIDO = archivo en base64, NOMBRE_ARCHIVO = nombre (solo para distinguir Csv de Txt).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Xml.Linq;

namespace WSServidorJK_V3.Models
{
    // Devuelve { RESULTADO, MENSAJE_ERROR, TIPO_ARCHIVO, CARACTER_SEPARADOR, DELIMITADOR_CADENA, CANT_FILAS_EXCLUIR,
    // FILAS_DATOS, ENCABEZADO_EN_MUESTRA, MUESTRA, COLUMNAS, AVISOS }.
    public class FuncionesCSharp : BaseFuncionesCSharp
    {
        public object Ejecutar()
        {
            try
            {
                var parametros = Newtonsoft.Json.Linq.JObject.Parse(base.Parametro ?? "{}");
                string contenido = (string)parametros["CONTENIDO"] ?? "";
                string nombreArchivo = (string)parametros["NOMBRE_ARCHIVO"] ?? "";
                int coma = contenido.IndexOf(',');
                if (contenido.StartsWith("data:") && coma >= 0)
                    contenido = contenido.Substring(coma + 1);
                byte[] datos = System.Convert.FromBase64String(contenido);
                if (datos.Length == 0)
                    return Falla("El archivo está vacío.");

                var avisos = new List<string>();
                List<string[]> filas;
                string tipoArchivo, separador, delimitador = "";
                bool excel;

                if (datos.Length >= 4 && ((datos[0] == 0xD0 && datos[1] == 0xCF && datos[2] == 0x11 && datos[3] == 0xE0)
                    || (datos[0] == 0x50 && datos[1] == 0x4B)))
                {
                    HojaExcel hoja = LectorExcelCartola.Leer(datos);
                    filas = FilasDeExcel(hoja);
                    tipoArchivo = "Xls";
                    separador = ";";
                    excel = true;
                }
                else
                {
                    string texto;
                    if (!TryTexto(datos, out texto))
                        return Falla("El archivo no es un Excel ni un texto separado (CSV o TXT).");
                    char sep;
                    filas = FilasDeTexto(texto, out sep, out delimitador);
                    if (filas == null)
                        return Falla("No se pudo detectar el separador de columnas del archivo.");
                    separador = sep.ToString();
                    tipoArchivo = nombreArchivo.ToLowerInvariant().EndsWith(".txt") ? "Txt" : "Csv";
                    excel = false;
                }

                if (filas.Count == 0)
                    return Falla("El archivo no tiene filas con datos.");

                int cantExcluir, filasDatos, encabezadoEnMuestra;
                List<List<string>> muestra;
                List<Columna> cols = AnalizadorCartola.Analizar(filas, excel, avisos, out cantExcluir,
                    out filasDatos, out muestra, out encabezadoEnMuestra);
                if (cols == null)
                    return Falla("No se encontró una columna de fecha en el archivo: no se puede proponer el formato.");

                var lista = new List<object>();
                foreach (Columna c in cols)
                {
                    lista.Add(new Dictionary<string, object>
                    {
                        { "NUMERO_COLUMNA", c.Indice + 1 },
                        { "ENCABEZADO", c.Encabezado },
                        { "MUESTRA", c.Muestra },
                        { "CAMPO_REFERENCIA", c.Destino },
                        { "TIPO_DATO", c.TipoDato },
                        { "FORMATO_FECHA", c.FormatoFecha },
                        { "SEPARADOR_FECHA", c.SepFecha },
                        { "SEPARADOR_DECIMAL", c.SepDecimal },
                        { "SEPARADOR_MILES", c.SepMiles },
                        { "USAR_VALOR_ABSOLUTO", c.Absoluto },
                        { "CAMPO_REFERENCIA_NEGATIVO", c.NegativoDe },
                        { "VALOR_DEBE", c.ValorDebe },
                        { "VALOR_HABER", c.ValorHaber },
                        { "CONFIANZA", c.Confianza },
                        { "MOTIVO", c.Motivo }
                    });
                }

                return new Dictionary<string, object>
                {
                    { "RESULTADO", 1 },
                    { "MENSAJE_ERROR", null },
                    { "TIPO_ARCHIVO", tipoArchivo },
                    { "CARACTER_SEPARADOR", separador },
                    { "DELIMITADOR_CADENA", delimitador },
                    { "CANT_FILAS_EXCLUIR", cantExcluir },
                    { "FILAS_DATOS", filasDatos },
                    { "ENCABEZADO_EN_MUESTRA", encabezadoEnMuestra },
                    { "MUESTRA", muestra },
                    { "COLUMNAS", lista },
                    { "AVISOS", avisos }
                };
            }
            catch (System.Exception ex)
            {
                return Falla("No se pudo analizar el archivo: " + ex.Message);
            }
        }

        // Diccionario (no objeto anonimo) para que las claves lleguen en mayusculas al navegador.
        static Dictionary<string, object> Falla(string mensaje)
        {
            return new Dictionary<string, object>
            {
                { "RESULTADO", 0 },
                { "MENSAJE_ERROR", mensaje },
                { "TIPO_ARCHIVO", "" },
                { "CARACTER_SEPARADOR", "" },
                { "DELIMITADOR_CADENA", "" },
                { "CANT_FILAS_EXCLUIR", 0 },
                { "FILAS_DATOS", 0 },
                { "ENCABEZADO_EN_MUESTRA", 0 },
                { "MUESTRA", new List<object>() },
                { "COLUMNAS", new List<object>() },
                { "AVISOS", new List<string>() }
            };
        }

        // ------------------------------------------------ entrada: filas de un Excel o de un texto

        // Una fila por cada fila de la hoja con al menos una celda (las vacias no cuentan, igual que al importar).
        static List<string[]> FilasDeExcel(HojaExcel hoja)
        {
            var filas = new List<string[]>();
            if (hoja.Filas.Count == 0) return filas;
            int ultimaFila = hoja.Filas.Keys.Max();
            int ultimaColumna = hoja.Filas.Values.Where(f => f.Count > 0).Select(f => f.Keys.Max()).DefaultIfEmpty(0).Max();
            for (int r = 0; r <= ultimaFila; r++)
            {
                Dictionary<int, CeldaExcel> fila;
                if (!hoja.Filas.TryGetValue(r, out fila) || fila.Count == 0) continue;
                var celdas = new string[ultimaColumna + 1];
                for (int c = 0; c <= ultimaColumna; c++)
                {
                    CeldaExcel celda;
                    celdas[c] = fila.TryGetValue(c, out celda) ? LectorExcelCartola.Formatear(celda, hoja.Fecha1904, ';') : "";
                }
                filas.Add(celdas);
                if (filas.Count >= 5000) break;
            }
            return filas;
        }

        static bool TryTexto(byte[] datos, out string texto)
        {
            texto = null;
            int n = Math.Min(datos.Length, 8192);
            for (int i = 0; i < n; i++)
                if (datos[i] == 0) return false;
            if (datos.Length >= 4 && datos[0] == 0x25 && datos[1] == 0x50 && datos[2] == 0x44 && datos[3] == 0x46)
                return false; // %PDF
            try
            {
                texto = new UTF8Encoding(false, true).GetString(datos);
            }
            catch
            {
                texto = Encoding.GetEncoding("ISO-8859-1").GetString(datos);
            }
            if (texto.Length > 0 && texto[0] == (char)0xFEFF) texto = texto.Substring(1);
            return true;
        }

        static List<string[]> FilasDeTexto(string texto, out char sep, out string delim)
        {
            sep = ';';
            delim = "";
            var lineas = new List<string>();
            foreach (string l in texto.Split('\n'))
            {
                string t = l.TrimEnd('\r');
                if (t.Trim().Length > 0) lineas.Add(t);
                if (lineas.Count >= 5000) break;
            }
            if (lineas.Count == 0) return null;

            char[] candidatos = new[] { ';', ',', '\t', '|' };
            int muestraN = Math.Min(lineas.Count, 60);
            double mejor = 0;
            char elegido = '\0';
            foreach (char c in candidatos)
            {
                var cuentas = new Dictionary<int, int>();
                for (int i = 0; i < muestraN; i++)
                {
                    bool hay;
                    int n = ParsearLinea(lineas[i], c, out hay).Length;
                    int actual;
                    cuentas.TryGetValue(n, out actual);
                    cuentas[n] = actual + 1;
                }
                int modaN = 0, modaC = 0;
                foreach (var kv in cuentas)
                    if (kv.Value > modaC || (kv.Value == modaC && kv.Key > modaN)) { modaC = kv.Value; modaN = kv.Key; }
                if (modaN < 2) continue;
                double puntaje = (double)modaC / muestraN + modaN * 0.001;
                if (puntaje > mejor) { mejor = puntaje; elegido = c; }
            }
            if (elegido == '\0') return null;
            sep = elegido;

            var filas = new List<string[]>();
            int conComillas = 0;
            foreach (string l in lineas)
            {
                bool hay;
                filas.Add(ParsearLinea(l, elegido, out hay));
                if (hay) conComillas++;
            }
            if (conComillas * 10 > lineas.Count * 3) delim = "\"";
            return filas;
        }

        static string[] ParsearLinea(string linea, char sep, out bool hayComillas)
        {
            var campos = new List<string>();
            var sb = new StringBuilder();
            bool enComillas = false;
            hayComillas = false;
            for (int i = 0; i < linea.Length; i++)
            {
                char ch = linea[i];
                if (ch == '"')
                {
                    if (enComillas && i + 1 < linea.Length && linea[i + 1] == '"') { sb.Append('"'); i++; }
                    else { enComillas = !enComillas; hayComillas = true; }
                    continue;
                }
                if (ch == sep && !enComillas)
                {
                    campos.Add(sb.ToString().Trim());
                    sb.Clear();
                    continue;
                }
                sb.Append(ch);
            }
            campos.Add(sb.ToString().Trim());
            return campos.ToArray();
        }

        // ------------------------------------------------ analisis

        public class InfoFecha
        {
            public char Sep;
            public int A, B, C;
            public bool AnioPrimero;
        }

        public class Columna
        {
            public int Indice;
            public string Encabezado = "";
            public string Norm = "";
            public int NoVacias, Fechas, Numeros, Negativos, Enteros;
            public bool SoloDigitos = true;
            public int LargoMin = int.MaxValue, LargoMax = 0;
            public double LargoTotal;
            public Dictionary<string, string> Distintos = new Dictionary<string, string>();
            public int VotosPunto, VotosComa, MilesPunto, MilesComa, Amb3Punto, Amb3Coma, EnterosPuros;
            public string Tipo = "Texto"; // Fecha, Numerico, Texto
            public string Destino = "";
            public string TipoDato = "";
            public int Confianza;
            public string Motivo = "";
            public string FormatoFecha = "", SepFecha = "", SepDecimal = "", SepMiles = "", NegativoDe = "";
            public string ValorDebe = "", ValorHaber = "";
            public int Absoluto;
            public List<string> Muestra = new List<string>();
            public double?[] Valores;
        }

        public static class AnalizadorCartola
        {
            static readonly string[] KwConcepto = { "concepto", "descripcion", "detalle", "glosa", "historico", "observacion", "leyenda", "texto" };
            static readonly string[] KwDebito = { "debito", "cargo", "egreso", "retiro", "extraccion", "salida" };
            static readonly string[] KwCredito = { "credito", "abono", "ingreso", "deposito", "entrada", "acreditacion" };
            static readonly string[] KwSaldo = { "saldo", "balance" };
            static readonly string[] KwId = { "operacion", "referencia", "comprobante", "secuencia", "transaccion", "documento", "serial" };
            static readonly string[] KwTipo = { "tipo", "signo", "naturaleza" };
            static readonly string[] KwImporte = { "importe", "monto", "valor", "total" };
            static readonly string[] KwNoImporte = { "identificacion", "cedula", "cuit", "cuil", "dni", "ruc", "telefono", "codigo", "numero", "nro", "factura", "cuenta" };
            static readonly string[] CodigosDebito = { "D", "DB", "DEB", "DEBITO", "CARGO", "-", "E", "EGRESO", "S", "SALIDA", "RETIRO" };
            static readonly string[] CodigosCredito = { "C", "CR", "CRE", "CREDITO", "ABONO", "+", "I", "INGRESO", "ENTRADA", "DEPOSITO" };

            public static List<Columna> Analizar(List<string[]> entrada, bool excel, List<string> avisos,
                out int cantExcluir, out int filasDatos, out List<List<string>> muestra, out int encabezadoEnMuestra)
            {
                cantExcluir = 0;
                filasDatos = 0;
                muestra = new List<List<string>>();
                encabezadoEnMuestra = 0;

                int ncols = 0;
                foreach (string[] f in entrada) ncols = Math.Max(ncols, f.Length);
                ncols = Math.Min(ncols, 60);
                var filas = new List<string[]>();
                foreach (string[] f in entrada)
                {
                    var g = new string[ncols];
                    for (int c = 0; c < ncols; c++) g[c] = c < f.Length && f[c] != null ? f[c].Trim() : "";
                    filas.Add(g);
                }
                int n = filas.Count;

                // 1) Inicio de la tabla: primera fila con una fecha que se repite en las filas siguientes (misma columna).
                int inicio = -1;
                for (int r = 0; r < n && inicio < 0; r++)
                {
                    int requeridas = Math.Min(3, n - r);
                    for (int c = 0; c < ncols; c++)
                    {
                        int seguidas = 0;
                        while (seguidas < requeridas && IsFecha(filas[r + seguidas][c])) seguidas++;
                        if (seguidas >= requeridas) { inicio = r; break; }
                    }
                }
                if (inicio < 0) return null;
                cantExcluir = inicio;

                // 2) Filas de movimientos: las que tienen fecha en alguna de las columnas de fecha del inicio.
                var columnasFecha = new List<int>();
                for (int c = 0; c < ncols; c++)
                    if (IsFecha(filas[inicio][c])) columnasFecha.Add(c);
                var mov = new List<string[]>();
                for (int r = inicio; r < n; r++)
                {
                    bool esMov = false;
                    foreach (int c in columnasFecha) if (IsFecha(filas[r][c])) { esMov = true; break; }
                    if (esMov) mov.Add(filas[r]);
                }
                filasDatos = mov.Count;

                // 3) Encabezado: la fila anterior al inicio, si es solo texto.
                string[] encabezado = null;
                if (inicio >= 1)
                {
                    string[] h = filas[inicio - 1];
                    int llenas = 0;
                    bool hayFechaNum = false;
                    foreach (string x in h)
                    {
                        if (x.Length == 0) continue;
                        llenas++;
                        bool neg; string cuerpo;
                        if (IsFecha(x) || TryNumero(x, out neg, out cuerpo)) hayFechaNum = true;
                    }
                    if (llenas >= 2 && !hayFechaNum) encabezado = h;
                }

                // 4) Estadisticas por columna
                var cols = new List<Columna>();
                for (int c = 0; c < ncols; c++)
                {
                    var col = new Columna { Indice = c };
                    if (encabezado != null) { col.Encabezado = encabezado[c]; col.Norm = Normalizar(encabezado[c]); }
                    foreach (string[] f in mov)
                    {
                        string v = f[c];
                        if (v.Length == 0) continue;
                        col.NoVacias++;
                        col.LargoTotal += v.Length;
                        col.LargoMin = Math.Min(col.LargoMin, v.Length);
                        col.LargoMax = Math.Max(col.LargoMax, v.Length);
                        string clave = v.ToUpperInvariant();
                        if (col.Distintos.Count < 50 && !col.Distintos.ContainsKey(clave)) col.Distintos[clave] = v;
                        foreach (char ch in v) if (!char.IsDigit(ch)) { col.SoloDigitos = false; break; }
                        if (col.Muestra.Count < 3) col.Muestra.Add(v.Length > 40 ? v.Substring(0, 40) : v);
                        if (IsFecha(v)) { col.Fechas++; continue; }
                        bool negativo; string cuerpoNum;
                        if (TryNumero(v, out negativo, out cuerpoNum))
                        {
                            col.Numeros++;
                            if (negativo) col.Negativos++;
                            Votar(col, cuerpoNum, excel);
                        }
                    }
                    if (col.NoVacias > 0)
                    {
                        if (col.Fechas * 10 >= col.NoVacias * 8) col.Tipo = "Fecha";
                        else if (col.Numeros * 10 >= col.NoVacias * 8) col.Tipo = "Numerico";
                    }
                    cols.Add(col);
                }

                // Valores numericos (con el separador decimal propio de cada columna)
                foreach (Columna col in cols)
                {
                    if (col.Tipo != "Numerico") continue;
                    ElegirSeparadores(col, excel, avisos);
                    col.Valores = new double?[mov.Count];
                    for (int i = 0; i < mov.Count; i++)
                    {
                        bool neg; string cuerpo;
                        if (TryNumero(mov[i][col.Indice], out neg, out cuerpo) && !IsFecha(mov[i][col.Indice]))
                        {
                            double d;
                            if (double.TryParse(LimpiarNumero(cuerpo, col.SepDecimal), NumberStyles.Float, CultureInfo.InvariantCulture, out d))
                                col.Valores[i] = neg ? -d : d;
                        }
                    }
                }

                var libres = new List<Columna>(cols);

                // 5) FECHA
                Columna fecha = null;
                double mejorFecha = -1;
                foreach (Columna col in cols)
                {
                    if (col.Tipo != "Fecha") continue;
                    double puntaje = 1;
                    if (col.Norm.Contains("fecha")) puntaje += 1;
                    if (col.Norm.Contains("valor") || col.Norm.Contains("proceso") || col.Norm.Contains("contab")) puntaje -= 0.5;
                    if (puntaje > mejorFecha) { mejorFecha = puntaje; fecha = col; }
                }
                if (fecha == null) return null;
                ConfigurarFecha(fecha, mov, excel, avisos);
                Asignar(fecha, "FECHA", fecha.Confianza, fecha.Motivo);
                libres.Remove(fecha);
                foreach (Columna col in cols)
                    if (col.Tipo == "Fecha" && col != fecha)
                        avisos.Add("Columna " + (col.Indice + 1) + Rotulo(col) + ": es otra columna de fecha; no se importa.");

                // 6) SALDO (por encabezado o porque cada valor es el anterior mas el movimiento)
                Columna saldo = null;
                foreach (Columna col in libres)
                    if (col.Tipo == "Numerico" && TieneAlguna(col.Norm, KwSaldo)) { saldo = col; break; }
                string motivoSaldo = "el encabezado dice saldo";
                if (saldo == null)
                {
                    foreach (Columna s in libres)
                    {
                        if (s.Tipo != "Numerico" || s.Valores == null) continue;
                        if (EsSaldoCorrido(s, libres)) { saldo = s; motivoSaldo = "cada valor es el anterior más el movimiento"; break; }
                    }
                }
                if (saldo != null)
                {
                    Asignar(saldo, "SALDO", motivoSaldo.StartsWith("el enc") ? 3 : 2, "Saldo: " + motivoSaldo + ".");
                    FijarNumerico(saldo);
                    libres.Remove(saldo);
                }

                // 7) COD_MOVIMIENTO_BANCO por encabezado
                Columna idCol = null;
                foreach (Columna col in libres)
                {
                    if (col.NoVacias == 0 || !TieneAlguna(col.Norm, KwId)) continue;
                    if (col.Tipo == "Numerico" && !col.SoloDigitos) continue;
                    idCol = col;
                    break;
                }
                if (idCol != null)
                {
                    Asignar(idCol, "COD_MOVIMIENTO_BANCO", col2(idCol), "N.º de operación: el encabezado lo indica.");
                    idCol.TipoDato = "Caracter";
                    libres.Remove(idCol);
                }

                // 8) Importes
                var importes = new List<Columna>();
                foreach (Columna col in libres)
                    if (col.Tipo == "Numerico" && !(col.SoloDigitos && TieneAlguna(col.Norm, KwId))) importes.Add(col);

                // Columnas numericas que son identificadores (cedula, factura...) no son importes.
                foreach (Columna col in new List<Columna>(importes))
                    if (TieneAlguna(col.Norm, KwNoImporte) && !TieneAlguna(col.Norm, KwImporte)
                        && !TieneAlguna(col.Norm, KwDebito) && !TieneAlguna(col.Norm, KwCredito))
                        importes.Remove(col);

                // Una columna entera con valores muy largos y distintos es un numero de operacion, no un importe.
                if (idCol == null)
                {
                    foreach (Columna col in new List<Columna>(importes))
                    {
                        bool pareceId = col.SoloDigitos && col.NoVacias >= 3 && col.Negativos == 0
                            && (double)col.Distintos.Count / col.NoVacias >= 0.9 && col.LargoTotal / col.NoVacias >= 7
                            && col.LargoMax - col.LargoMin <= 2 && !TieneAlguna(col.Norm, KwDebito) && !TieneAlguna(col.Norm, KwCredito)
                            && !TieneAlguna(col.Norm, KwImporte);
                        if (pareceId)
                        {
                            Asignar(col, "COD_MOVIMIENTO_BANCO", 2, "N.º de operación: números largos y distintos entre sí.");
                            col.TipoDato = "Caracter";
                            libres.Remove(col);
                            importes.Remove(col);
                            idCol = col;
                            break;
                        }
                    }
                }

                bool hayTipoMovimiento = false;
                if (importes.Count >= 2)
                {
                    Columna deb = null, cre = null;
                    string motDeb = "", motCre = "";
                    foreach (Columna col in importes)
                    {
                        if (deb == null && TieneAlguna(col.Norm, KwDebito)) { deb = col; motDeb = "el encabezado habla de débito o cargo"; }
                        else if (cre == null && TieneAlguna(col.Norm, KwCredito)) { cre = col; motCre = "el encabezado habla de crédito o abono"; }
                    }
                    // "Debe"/"Haber" literal: es el idioma del libro de la empresa, al reves que el del banco.
                    foreach (Columna col in importes)
                    {
                        if (col == deb || col == cre) continue;
                        if (deb == null && TieneToken(col.Norm, "haber")) { deb = col; motDeb = "el encabezado dice Haber (libro de la empresa: es un cargo para el banco)"; avisos.Add("La columna " + (col.Indice + 1) + Rotulo(col) + " dice Haber: parece un libro de la empresa, no la cartola del banco. Se tomó al revés (como débito); verificar."); }
                        else if (cre == null && TieneToken(col.Norm, "debe")) { cre = col; motCre = "el encabezado dice Debe (libro de la empresa: es un abono para el banco)"; avisos.Add("La columna " + (col.Indice + 1) + Rotulo(col) + " dice Debe: parece un libro de la empresa, no la cartola del banco. Se tomó al revés (como crédito); verificar."); }
                    }
                    int conf = 3;
                    if (deb == null || cre == null)
                    {
                        // Completar el par con la otra columna si hay exactamente dos y son excluyentes
                        Columna otra = null;
                        if (importes.Count == 2)
                        {
                            foreach (Columna col in importes) if (col != deb && col != cre) otra = col;
                            if (Excluyentes(importes[0], importes[1]))
                            {
                                if (deb == null && cre == null) { deb = importes[0]; cre = importes[1]; motDeb = "primera de dos columnas de importe excluyentes"; motCre = "segunda de dos columnas de importe excluyentes"; conf = 1; avisos.Add("Las columnas " + (importes[0].Indice + 1) + " y " + (importes[1].Indice + 1) + " no dicen cuál es débito y cuál crédito: se tomó la primera como débito (DEBE). Verificar."); }
                                else if (deb == null) { deb = otra; motDeb = "la otra columna de importe"; conf = 2; }
                                else { cre = otra; motCre = "la otra columna de importe"; conf = 2; }
                            }
                        }
                    }
                    if (deb != null && cre != null)
                    {
                        Asignar(deb, "DEBE", conf, "Débito (DEBE): " + motDeb + ".");
                        Asignar(cre, "HABER", conf, "Crédito (HABER): " + motCre + ".");
                        FijarImporte(deb, false);
                        FijarImporte(cre, false);
                        libres.Remove(deb);
                        libres.Remove(cre);
                        foreach (Columna col in importes)
                            if (col != deb && col != cre)
                                avisos.Add("Columna " + (col.Indice + 1) + Rotulo(col) + ": es otra columna numérica; no se importa.");
                    }
                    else
                    {
                        // Sin par claro: la primera es el importe y las demas se avisan
                        Columna unica = importes[0];
                        ImporteUnico(unica, libres, mov, avisos, ref hayTipoMovimiento);
                        for (int k = 1; k < importes.Count; k++)
                            avisos.Add("Columna " + (importes[k].Indice + 1) + Rotulo(importes[k]) + ": es otra columna numérica; no se importa.");
                    }
                }
                else if (importes.Count == 1)
                {
                    ImporteUnico(importes[0], libres, mov, avisos, ref hayTipoMovimiento);
                }
                else
                {
                    avisos.Add("No se encontró ninguna columna de importe: el formato necesita DEBE y/o HABER.");
                }

                // 9) CONCEPTO
                Columna concepto = null;
                foreach (Columna col in libres)
                    if (col.Tipo == "Texto" && col.NoVacias > 0 && TieneAlguna(col.Norm, KwConcepto)) { concepto = col; break; }
                int confConcepto = 3;
                string motConcepto = "el encabezado la describe";
                if (concepto == null)
                {
                    double mayor = 0;
                    foreach (Columna col in libres)
                    {
                        if (col.Tipo != "Texto" || col.NoVacias == 0 || col.SoloDigitos) continue;
                        double prom = col.LargoTotal / col.NoVacias;
                        if (prom >= 8 && prom > mayor) { mayor = prom; concepto = col; }
                    }
                    confConcepto = 2;
                    motConcepto = "es el texto más largo del archivo";
                }
                if (concepto != null)
                {
                    Asignar(concepto, "CONCEPTO", confConcepto, "Descripción: " + motConcepto + ".");
                    concepto.TipoDato = "Caracter";
                    libres.Remove(concepto);
                }

                // 10) Resto: numero de operacion por contenido si todavia no hay y la columna lo parece
                foreach (Columna col in libres)
                    if (col.NoVacias > 0)
                        avisos.Add("Columna " + (col.Indice + 1) + Rotulo(col) + ": no se reconoció qué dato contiene; no se importa.");

                // Muestra: encabezado (si hay) y las primeras filas de movimientos
                if (encabezado != null)
                {
                    muestra.Add(new List<string>(encabezado.Select(x => Cortar(x))));
                    encabezadoEnMuestra = 1;
                }
                for (int i = 0; i < mov.Count && i < 6; i++)
                    muestra.Add(new List<string>(mov[i].Select(x => Cortar(x))));

                // Los separadores numericos solo valen para importes y saldo; el de fecha, solo para la fecha.
                foreach (Columna col in cols)
                {
                    col.Valores = null;
                    if (col.Destino != "DEBE" && col.Destino != "HABER" && col.Destino != "SALDO")
                    {
                        col.SepDecimal = "";
                        col.SepMiles = "";
                    }
                    if (col.Destino != "FECHA")
                    {
                        col.SepFecha = "";
                        col.FormatoFecha = "";
                    }
                }
                return cols;
            }

            static int col2(Columna c)
            {
                return c.SoloDigitos ? 3 : 2;
            }

            static string Cortar(string x)
            {
                return x.Length > 40 ? x.Substring(0, 40) : x;
            }

            static string Rotulo(Columna c)
            {
                return c.Encabezado.Length > 0 ? " («" + c.Encabezado + "»)" : "";
            }

            static void Asignar(Columna c, string destino, int confianza, string motivo)
            {
                c.Destino = destino;
                c.Confianza = confianza;
                c.Motivo = motivo;
                if (destino == "FECHA") c.TipoDato = "Fecha";
                else if (destino == "DEBE" || destino == "HABER" || destino == "SALDO") c.TipoDato = "Numérico";
                else c.TipoDato = "Caracter";
            }

            static void FijarNumerico(Columna c)
            {
                // separadores ya elegidos en ElegirSeparadores
            }

            static void FijarImporte(Columna c, bool conSigno)
            {
                if (c.Negativos > 0 && !conSigno)
                {
                    c.Absoluto = 1;
                    c.Motivo += " Tiene valores negativos: se guarda el importe sin signo.";
                }
            }

            // Una sola columna de importe: con signo, con columna de tipo (D/C) o sin dato para distinguir.
            static void ImporteUnico(Columna imp, List<Columna> libres, List<string[]> mov, List<string> avisos, ref bool hayTipo)
            {
                bool conPositivos = imp.Negativos < imp.Numeros;
                if (imp.Negativos > 0 && conPositivos)
                {
                    Asignar(imp, "HABER", 3, "Importe con signo: los positivos son créditos (HABER) y los negativos débitos (DEBE).");
                    imp.NegativoDe = "DEBE";
                    imp.Absoluto = 1;
                    libres.Remove(imp);
                    return;
                }
                if (TieneAlguna(imp.Norm, KwDebito))
                {
                    Asignar(imp, "DEBE", 3, "Débito (DEBE): el encabezado habla de débito o cargo.");
                    FijarImporte(imp, false);
                    libres.Remove(imp);
                    avisos.Add("Solo hay una columna de importe y es de débitos: si el banco informa también créditos, falta la otra columna.");
                    return;
                }
                if (TieneAlguna(imp.Norm, KwCredito))
                {
                    Asignar(imp, "HABER", 3, "Crédito (HABER): el encabezado habla de crédito o abono.");
                    FijarImporte(imp, false);
                    libres.Remove(imp);
                    avisos.Add("Solo hay una columna de importe y es de créditos: si el banco informa también débitos, falta la otra columna.");
                    return;
                }
                // Columna de tipo: texto corto con dos valores distintos
                Columna tipo = null;
                foreach (Columna col in libres)
                {
                    if (col == imp || col.Tipo != "Texto" || col.NoVacias * 10 < mov.Count * 8) continue;
                    if (col.Distintos.Count != 2 || col.LargoMax > 10) continue;
                    if (tipo == null || TieneAlguna(col.Norm, KwTipo)) tipo = col;
                }
                if (tipo != null)
                {
                    string cDeb = null, cCre = null;
                    foreach (var kv in tipo.Distintos)
                    {
                        string k = kv.Key.Trim();
                        string sinAcento = Normalizar(k).ToUpperInvariant();
                        if (Array.IndexOf(CodigosDebito, sinAcento) >= 0 || Array.IndexOf(CodigosDebito, k) >= 0) cDeb = kv.Value;
                        else if (Array.IndexOf(CodigosCredito, sinAcento) >= 0 || Array.IndexOf(CodigosCredito, k) >= 0) cCre = kv.Value;
                    }
                    Asignar(imp, "HABER", 2, "Importe: va como HABER y la columna de tipo marca cuáles son débitos.");
                    Asignar(tipo, "TIPO_MOVIMIENTO", 2, "Tipo de movimiento: dos valores cortos distintos junto a un importe.");
                    tipo.TipoDato = "Caracter";
                    if (cDeb != null && cCre != null && cDeb != cCre)
                    {
                        tipo.ValorHaber = cDeb;   // código que usa el banco para los débitos
                        tipo.ValorDebe = cCre;    // código que usa el banco para los créditos
                    }
                    else
                    {
                        avisos.Add("Columna " + (tipo.Indice + 1) + Rotulo(tipo) + ": no se pudo saber cuál valor es débito y cuál crédito (" + string.Join(" / ", tipo.Distintos.Values.ToArray()) + "); completar los códigos a mano.");
                        tipo.Confianza = 1;
                    }
                    FijarImporte(imp, false);
                    libres.Remove(imp);
                    libres.Remove(tipo);
                    hayTipo = true;
                    return;
                }
                Asignar(imp, "HABER", 1, "Importe sin signo ni columna de tipo: se tomó como crédito (HABER).");
                libres.Remove(imp);
                avisos.Add("La columna " + (imp.Indice + 1) + Rotulo(imp) + " es la única de importe, sin signo ni columna que distinga débitos de créditos: se propuso como crédito (HABER). Verificar.");
            }

            static bool Excluyentes(Columna a, Columna b)
            {
                if (a.Valores == null || b.Valores == null) return false;
                int ambas = 0, alguna = 0;
                for (int i = 0; i < a.Valores.Length; i++)
                {
                    bool ha = a.Valores[i].HasValue && Math.Abs(a.Valores[i].Value) > 0.0000001;
                    bool hb = b.Valores[i].HasValue && Math.Abs(b.Valores[i].Value) > 0.0000001;
                    if (ha || hb) alguna++;
                    if (ha && hb) ambas++;
                }
                return alguna > 0 && ambas * 20 <= alguna;
            }

            static bool EsSaldoCorrido(Columna s, List<Columna> columnas)
            {
                foreach (Columna a in columnas)
                {
                    if (a == s || a.Tipo != "Numerico" || a.Valores == null) continue;
                    int pares = 0, aciertos = 0;
                    for (int i = 1; i < s.Valores.Length; i++)
                    {
                        if (!s.Valores[i].HasValue || !s.Valores[i - 1].HasValue || !a.Valores[i].HasValue) continue;
                        double mv = a.Valores[i].Value;
                        if (Math.Abs(mv) < 0.0000001) continue;
                        pares++;
                        double d = s.Valores[i].Value - s.Valores[i - 1].Value;
                        double r = -d;
                        if (Math.Abs(d - mv) < 0.011 || Math.Abs(d + mv) < 0.011 || Math.Abs(r - mv) < 0.011 || Math.Abs(r + mv) < 0.011) aciertos++;
                    }
                    if (pares >= 3 && aciertos * 10 >= pares * 7) return true;
                }
                return false;
            }

            // ---- fecha

            static void ConfigurarFecha(Columna col, List<string[]> mov, bool excel, List<string> avisos)
            {
                var sepCuentas = new Dictionary<char, int>();
                int primero = 0, ultimo = 0, total = 0;
                bool a12 = false, b12 = false, c12 = false;
                foreach (string[] f in mov)
                {
                    InfoFecha fi;
                    if (!TryFecha(f[col.Indice], out fi)) continue;
                    total++;
                    int actual;
                    sepCuentas.TryGetValue(fi.Sep, out actual);
                    sepCuentas[fi.Sep] = actual + 1;
                    if (fi.AnioPrimero) primero++; else ultimo++;
                    if (fi.A > 12) a12 = true;
                    if (fi.B > 12) b12 = true;
                    if (fi.C > 12) c12 = true;
                }
                char sep = '/';
                int mejor = -1;
                foreach (var kv in sepCuentas) if (kv.Value > mejor) { mejor = kv.Value; sep = kv.Key; }
                col.SepFecha = sep.ToString();
                col.Tipo = "Fecha";
                bool ambigua = false;
                string orden;
                if (ultimo >= primero)
                {
                    if (a12 && !b12) orden = "DMA";
                    else if (b12 && !a12) orden = "MDA";
                    else { orden = "DMA"; ambigua = true; }
                }
                else
                {
                    if (b12 && !c12) orden = "ADM";
                    else if (c12 && !b12) orden = "AMD";
                    else { orden = "AMD"; ambigua = true; }
                }
                col.FormatoFecha = orden;
                col.Confianza = 3;
                col.Motivo = "Fecha: la mayoría de los valores tienen formato de fecha (" + orden + ", separador " + sep + ").";
                if (ambigua && !excel && !(orden == "AMD" && sep == '-'))
                {
                    col.Confianza = 2;
                    col.Motivo += " El orden es dudoso: ningún valor lo decide.";
                    avisos.Add("Fecha (columna " + (col.Indice + 1) + Rotulo(col) + "): ningún valor decide el orden de día y mes; se propuso " + orden + ". Verificarlo con una fecha conocida.");
                }
                if (total == 0) col.Confianza = 1;
            }

            public static bool IsFecha(string s)
            {
                InfoFecha f;
                return TryFecha(s, out f);
            }

            public static bool TryFecha(string s, out InfoFecha f)
            {
                f = null;
                if (s == null) return false;
                s = s.Trim();
                if (s.Length < 6 || s.Length > 30) return false;
                int sp = s.IndexOfAny(new[] { ' ', 'T' });
                if (sp > 0)
                {
                    if (s.Substring(sp + 1).IndexOf(':') < 0) return false;
                    s = s.Substring(0, sp);
                }
                char sep = '\0';
                foreach (char ch in s) if (!char.IsDigit(ch)) { sep = ch; break; }
                if (sep != '/' && sep != '-' && sep != '.') return false;
                string[] p = s.Split(sep);
                if (p.Length != 3) return false;
                foreach (string x in p)
                {
                    if (x.Length < 1 || x.Length > 4) return false;
                    foreach (char ch in x) if (!char.IsDigit(ch)) return false;
                }
                bool anioPrimero = p[0].Length == 4;
                if (anioPrimero)
                {
                    if (p[1].Length > 2 || p[2].Length > 2) return false;
                }
                else
                {
                    bool anioUltimo = p[2].Length == 4 || (p[2].Length == 2 && p[0].Length <= 2);
                    if (!anioUltimo || p[1].Length > 2 || p[0].Length > 2) return false;
                }
                f = new InfoFecha
                {
                    Sep = sep,
                    A = int.Parse(p[0], CultureInfo.InvariantCulture),
                    B = int.Parse(p[1], CultureInfo.InvariantCulture),
                    C = int.Parse(p[2], CultureInfo.InvariantCulture),
                    AnioPrimero = anioPrimero
                };
                return true;
            }

            // ---- numeros

            public static bool TryNumero(string s, out bool negativo, out string cuerpo)
            {
                negativo = false;
                cuerpo = "";
                if (s == null) return false;
                s = s.Trim();
                if (s.Length == 0) return false;
                if (s.Length > 2 && s.StartsWith("(") && s.EndsWith(")")) { negativo = true; s = s.Substring(1, s.Length - 2).Trim(); }
                s = s.Replace("$", "").Trim();
                if (s.EndsWith("-")) { negativo = true; s = s.Substring(0, s.Length - 1).Trim(); }
                if (s.StartsWith("-")) { negativo = true; s = s.Substring(1).Trim(); }
                else if (s.StartsWith("+")) s = s.Substring(1).Trim();
                if (s.Length == 0 || !char.IsDigit(s[0]) || !char.IsDigit(s[s.Length - 1])) return false;
                foreach (char ch in s)
                    if (!char.IsDigit(ch) && ch != '.' && ch != ',' && ch != '\'' && ch != ' ') return false;
                cuerpo = s.Replace("'", "").Replace(" ", "");
                return true;
            }

            static int Contar(string s, char c)
            {
                int n = 0;
                foreach (char ch in s) if (ch == c) n++;
                return n;
            }

            static void Votar(Columna col, string cuerpo, bool excel)
            {
                int p = cuerpo.LastIndexOf('.'), m = cuerpo.LastIndexOf(',');
                if (p < 0 && m < 0) { col.EnterosPuros++; return; }
                if (p >= 0 && m >= 0)
                {
                    if (p > m) { col.VotosPunto++; col.MilesComa++; }
                    else { col.VotosComa++; col.MilesPunto++; }
                    return;
                }
                char x = p >= 0 ? '.' : ',';
                int idx = p >= 0 ? p : m;
                int dig = cuerpo.Length - idx - 1;
                if (Contar(cuerpo, x) > 1)
                {
                    if (x == '.') col.MilesPunto++; else col.MilesComa++;
                    return;
                }
                if (dig == 3 && !(excel && x == '.'))
                {
                    if (x == '.') col.Amb3Punto++; else col.Amb3Coma++;
                    return;
                }
                if (x == '.') col.VotosPunto++; else col.VotosComa++;
            }

            static void ElegirSeparadores(Columna col, bool excel, List<string> avisos)
            {
                string dec = null;
                if (col.VotosPunto > col.VotosComa) dec = ".";
                else if (col.VotosComa > col.VotosPunto) dec = ",";
                string miles = "";
                if (dec == null)
                {
                    if (col.MilesPunto + col.MilesComa > 0)
                    {
                        miles = col.MilesPunto >= col.MilesComa ? "." : ",";
                        dec = miles == "." ? "," : ".";
                    }
                    else if (col.Amb3Punto + col.Amb3Coma > 0)
                    {
                        miles = col.Amb3Punto >= col.Amb3Coma ? "." : ",";
                        dec = miles == "." ? "," : ".";
                        avisos.Add("Columna " + (col.Indice + 1) + (col.Encabezado.Length > 0 ? " («" + col.Encabezado + "»)" : "")
                            + ": los números tienen 3 dígitos después de «" + miles + "»; se tomó como separador de miles. Verificar.");
                    }
                    else
                    {
                        dec = excel ? "." : ",";
                    }
                }
                else
                {
                    string otro = dec == "." ? "," : ".";
                    int votosMiles = otro == "." ? col.MilesPunto + col.Amb3Punto : col.MilesComa + col.Amb3Coma;
                    miles = votosMiles > 0 ? otro : "";
                }
                col.SepDecimal = dec;
                col.SepMiles = miles;
            }

            static string LimpiarNumero(string cuerpo, string dec)
            {
                var sb = new StringBuilder();
                foreach (char ch in cuerpo)
                {
                    if (char.IsDigit(ch)) sb.Append(ch);
                    else if (dec.Length > 0 && ch == dec[0]) sb.Append('.');
                }
                return sb.ToString();
            }

            // ---- texto

            static string Normalizar(string s)
            {
                if (string.IsNullOrEmpty(s)) return "";
                string d = s.Normalize(NormalizationForm.FormD);
                var sb = new StringBuilder();
                foreach (char ch in d)
                {
                    if (CharUnicodeInfo.GetUnicodeCategory(ch) == UnicodeCategory.NonSpacingMark) continue;
                    sb.Append(char.IsLetterOrDigit(ch) ? char.ToLowerInvariant(ch) : ' ');
                }
                return string.Join(" ", sb.ToString().Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries));
            }

            static bool TieneAlguna(string norm, string[] palabras)
            {
                if (norm.Length == 0) return false;
                foreach (string p in palabras) if (norm.Contains(p)) return true;
                return false;
            }

            static bool TieneToken(string norm, string token)
            {
                foreach (string t in norm.Split(' ')) if (t == token) return true;
                return false;
            }
        }

        // ------------------------------------------------ lector de Excel (misma logica que LEER_EXCEL_CARTOLA; clases anidadas para no chocar con otras funciones)

        public class CeldaExcel
        {
            public bool EsNumero;
            public bool EsFecha;
            public double Numero;
            public string Texto;
        }

        public class HojaExcel
        {
            public string Nombre = "";
            public bool Fecha1904;
            public Dictionary<int, Dictionary<int, CeldaExcel>> Filas = new Dictionary<int, Dictionary<int, CeldaExcel>>();

            public void Poner(int fila, int columna, CeldaExcel celda)
            {
                if (!Filas.TryGetValue(fila, out var f))
                {
                    f = new Dictionary<int, CeldaExcel>();
                    Filas[fila] = f;
                }
                f[columna] = celda;
            }
        }

        public static class LectorExcelCartola
        {
            public static HojaExcel Leer(byte[] datos)
            {
                if (datos == null || datos.Length < 8)
                    throw new Exception("El archivo está vacío.");
                if (datos[0] == 0xD0 && datos[1] == 0xCF && datos[2] == 0x11 && datos[3] == 0xE0)
                    return LeerXls(datos);
                if (datos[0] == 0x50 && datos[1] == 0x4B)
                    return LeerXlsx(datos);
                throw new Exception("El archivo no es un Excel (.xls o .xlsx).");
            }

            public static string ATexto(HojaExcel hoja, char separador)
            {
                if (hoja.Filas.Count == 0)
                    return "";
                int ultimaFila = hoja.Filas.Keys.Max();
                int ultimaColumna = hoja.Filas.Values.Where(f => f.Count > 0).Select(f => f.Keys.Max()).DefaultIfEmpty(0).Max();
                var sb = new StringBuilder();
                for (int r = 0; r <= ultimaFila; r++)
                {
                    hoja.Filas.TryGetValue(r, out var fila);
                    if (fila == null || fila.Count == 0)
                    {
                        // Fila vacia: linea vacia, que la pantalla descarta igual que en un CSV.
                        sb.Append('\n');
                        continue;
                    }
                    for (int c = 0; c <= ultimaColumna; c++)
                    {
                        if (c > 0) sb.Append(separador);
                        if (fila != null && fila.TryGetValue(c, out var celda))
                            sb.Append(Formatear(celda, hoja.Fecha1904, separador));
                    }
                    sb.Append('\n');
                }
                return sb.ToString();
            }

            public static string Formatear(CeldaExcel celda, bool fecha1904, char separador)
            {
                if (celda.EsNumero)
                {
                    if (celda.EsFecha)
                    {
                        try
                        {
                            double serie = celda.Numero + (fecha1904 ? 1462 : 0);
                            DateTime f = DateTime.FromOADate(serie);
                            return f.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);
                        }
                        catch
                        {
                            // Serie fuera de rango: se devuelve el numero tal cual.
                        }
                    }
                    return ((decimal)celda.Numero).ToString(CultureInfo.InvariantCulture);
                }
                string t = celda.Texto ?? "";
                t = t.Replace('\r', ' ').Replace('\n', ' ').Replace('\t', ' ');
                if (separador != ',')
                    t = t.Replace(separador, ',');
                else
                    t = t.Replace(separador, ' ');
                return t.Replace("\"", "").Trim();
            }

            // ---------------------------------------------------------------- formatos de fecha

            static readonly HashSet<int> FormatosFechaIncorporados = new HashSet<int>
            {
                14, 15, 16, 17, 18, 19, 20, 21, 22, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36,
                45, 46, 47, 50, 51, 52, 53, 54, 55, 56, 57, 58
            };

            static bool EsFormatoFecha(int idFormato, Dictionary<int, string> formatos)
            {
                if (FormatosFechaIncorporados.Contains(idFormato))
                    return true;
                if (!formatos.TryGetValue(idFormato, out var codigo) || string.IsNullOrEmpty(codigo))
                    return false;
                var limpio = new StringBuilder();
                bool enComillas = false, enCorchetes = false;
                for (int i = 0; i < codigo.Length; i++)
                {
                    char ch = codigo[i];
                    if (ch == '"') { enComillas = !enComillas; continue; }
                    if (enComillas) continue;
                    if (ch == '[') { enCorchetes = true; continue; }
                    if (ch == ']') { enCorchetes = false; continue; }
                    if (enCorchetes) continue;
                    if (ch == '\\' || ch == '_' || ch == '*') { i++; continue; }
                    if (ch == ';') break;
                    limpio.Append(char.ToLowerInvariant(ch));
                }
                string s = limpio.ToString();
                return s.Contains("d") || s.Contains("y") || (s.Contains("m") && (s.Contains("h") || s.Contains("s")));
            }

            // ---------------------------------------------------------------- XLSX

            static HojaExcel LeerXlsx(byte[] datos)
            {
                var hoja = new HojaExcel();
                using (var zip = new ZipArchive(new MemoryStream(datos), ZipArchiveMode.Read))
                {
                    XNamespace ns = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";
                    XNamespace nsRel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships";
                    XNamespace nsPkg = "http://schemas.openxmlformats.org/package/2006/relationships";

                    string rutaHoja = null;
                    var libro = CargarXml(zip, "xl/workbook.xml");
                    if (libro != null)
                    {
                        var pr = libro.Root.Element(ns + "workbookPr");
                        var d1904 = pr?.Attribute("date1904")?.Value;
                        hoja.Fecha1904 = d1904 == "1" || string.Equals(d1904, "true", StringComparison.OrdinalIgnoreCase);
                        var primera = libro.Root.Element(ns + "sheets")?.Elements(ns + "sheet")
                            .FirstOrDefault(e => (string)e.Attribute("state") != "hidden" && (string)e.Attribute("state") != "veryHidden");
                        if (primera != null)
                        {
                            hoja.Nombre = (string)primera.Attribute("name") ?? "";
                            string idRel = (string)primera.Attribute(nsRel + "id");
                            var rels = CargarXml(zip, "xl/_rels/workbook.xml.rels");
                            var rel = rels?.Root.Elements(nsPkg + "Relationship").FirstOrDefault(e => (string)e.Attribute("Id") == idRel);
                            if (rel != null)
                            {
                                string destino = ((string)rel.Attribute("Target")).Replace('\\', '/');
                                rutaHoja = destino.StartsWith("/") ? destino.TrimStart('/') : "xl/" + destino;
                            }
                        }
                    }
                    if (rutaHoja == null || zip.GetEntry(rutaHoja) == null)
                        rutaHoja = "xl/worksheets/sheet1.xml";

                    var compartidos = new List<string>();
                    var sst = CargarXml(zip, "xl/sharedStrings.xml");
                    if (sst != null)
                        foreach (var si in sst.Root.Elements(ns + "si"))
                            compartidos.Add(string.Concat(si.Descendants(ns + "t").Select(t => t.Value)));

                    var formatos = new Dictionary<int, string>();
                    var estilosFormato = new List<int>();
                    var estilos = CargarXml(zip, "xl/styles.xml");
                    if (estilos != null)
                    {
                        var numFmts = estilos.Root.Element(ns + "numFmts");
                        if (numFmts != null)
                            foreach (var nf in numFmts.Elements(ns + "numFmt"))
                                formatos[(int)nf.Attribute("numFmtId")] = (string)nf.Attribute("formatCode");
                        var xfs = estilos.Root.Element(ns + "cellXfs");
                        if (xfs != null)
                            foreach (var xf in xfs.Elements(ns + "xf"))
                                estilosFormato.Add((int?)xf.Attribute("numFmtId") ?? 0);
                    }

                    var xmlHoja = CargarXml(zip, rutaHoja);
                    if (xmlHoja == null)
                        throw new Exception("El Excel no tiene hojas con datos.");
                    var sheetData = xmlHoja.Root.Element(ns + "sheetData");
                    if (sheetData == null)
                        return hoja;
                    int filaImplicita = 0;
                    foreach (var row in sheetData.Elements(ns + "row"))
                    {
                        int fila = row.Attribute("r") != null ? (int)row.Attribute("r") - 1 : filaImplicita;
                        filaImplicita = fila + 1;
                        int colImplicita = 0;
                        foreach (var c in row.Elements(ns + "c"))
                        {
                            int col = c.Attribute("r") != null ? ColumnaDeReferencia((string)c.Attribute("r")) : colImplicita;
                            colImplicita = col + 1;
                            string tipo = (string)c.Attribute("t") ?? "n";
                            string v = c.Element(ns + "v")?.Value;
                            var celda = new CeldaExcel();
                            if (tipo == "s")
                            {
                                if (v == null) continue;
                                int idx = int.Parse(v, CultureInfo.InvariantCulture);
                                celda.Texto = idx < compartidos.Count ? compartidos[idx] : "";
                            }
                            else if (tipo == "inlineStr")
                                celda.Texto = string.Concat(c.Descendants(ns + "t").Select(t => t.Value));
                            else if (tipo == "str" || tipo == "e")
                                celda.Texto = v ?? "";
                            else if (tipo == "b")
                                celda.Texto = v == "1" ? "VERDADERO" : "FALSO";
                            else if (tipo == "d")
                            {
                                if (DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out var fd))
                                {
                                    celda.EsNumero = true;
                                    celda.EsFecha = true;
                                    celda.Numero = fd.ToOADate() - (hoja.Fecha1904 ? 1462 : 0);
                                }
                                else
                                    celda.Texto = v ?? "";
                            }
                            else
                            {
                                if (string.IsNullOrEmpty(v)) continue;
                                if (!double.TryParse(v, NumberStyles.Float, CultureInfo.InvariantCulture, out var num))
                                {
                                    celda.Texto = v;
                                }
                                else
                                {
                                    celda.EsNumero = true;
                                    celda.Numero = num;
                                    int s = (int?)c.Attribute("s") ?? 0;
                                    int idFmt = s < estilosFormato.Count ? estilosFormato[s] : 0;
                                    celda.EsFecha = EsFormatoFecha(idFmt, formatos);
                                }
                            }
                            if (!celda.EsNumero && string.IsNullOrEmpty(celda.Texto)) continue;
                            hoja.Poner(fila, col, celda);
                        }
                    }
                }
                return hoja;
            }

            static XDocument CargarXml(ZipArchive zip, string ruta)
            {
                var entrada = zip.GetEntry(ruta);
                if (entrada == null) return null;
                using (var s = entrada.Open())
                    return XDocument.Load(s);
            }

            static int ColumnaDeReferencia(string referencia)
            {
                int col = 0;
                foreach (char ch in referencia)
                {
                    if (ch >= 'A' && ch <= 'Z') col = col * 26 + (ch - 'A' + 1);
                    else if (ch >= 'a' && ch <= 'z') col = col * 26 + (ch - 'a' + 1);
                    else break;
                }
                return col - 1;
            }

            // ---------------------------------------------------------------- XLS (OLE2 + BIFF8)

            static HojaExcel LeerXls(byte[] datos)
            {
                byte[] libro = LeerFlujoOle(datos, "Workbook") ?? LeerFlujoOle(datos, "Book");
                if (libro == null)
                    throw new Exception("No se encontró la hoja de cálculo dentro del .xls.");

                var hoja = new HojaExcel();
                var formatos = new Dictionary<int, string>();
                var xfFormato = new List<int>();
                var compartidos = new List<string>();
                var hojas = new List<Tuple<int, string>>();

                // Globales del libro: hasta el primer EOF.
                int pos = 0;
                bool versionBiff8 = false;
                while (pos + 4 <= libro.Length)
                {
                    int id = BitConverter.ToUInt16(libro, pos);
                    int largo = BitConverter.ToUInt16(libro, pos + 2);
                    int ini = pos + 4;
                    if (ini + largo > libro.Length) break;
                    if (id == 0x0809)
                    {
                        versionBiff8 = BitConverter.ToUInt16(libro, ini) == 0x0600;
                    }
                    else if (id == 0x0022)
                    {
                        hoja.Fecha1904 = BitConverter.ToUInt16(libro, ini) == 1;
                    }
                    else if (id == 0x041E)
                    {
                        int ifmt = BitConverter.ToUInt16(libro, ini);
                        int p = ini + 2;
                        formatos[ifmt] = LeerCadenaBiff(libro, ref p, true);
                    }
                    else if (id == 0x00E0)
                    {
                        xfFormato.Add(BitConverter.ToUInt16(libro, ini + 2));
                    }
                    else if (id == 0x0085)
                    {
                        int offset = BitConverter.ToInt32(libro, ini);
                        byte visible = libro[ini + 4];
                        byte tipo = libro[ini + 5];
                        int p = ini + 6;
                        string nombre = LeerCadenaBiff(libro, ref p, false);
                        if (tipo == 0 && visible == 0)
                            hojas.Add(Tuple.Create(offset, nombre));
                    }
                    else if (id == 0x00FC)
                    {
                        pos = LeerSst(libro, pos, compartidos);
                        continue;
                    }
                    else if (id == 0x000A)
                    {
                        break;
                    }
                    pos = ini + largo;
                }
                if (!versionBiff8)
                    throw new Exception("El .xls es de una versión muy antigua de Excel (anterior a 97). Guardalo de nuevo como .xls o .xlsx.");
                if (hojas.Count == 0)
                    throw new Exception("El Excel no tiene hojas visibles.");

                hoja.Nombre = hojas[0].Item2;
                pos = hojas[0].Item1;
                bool esperandoCadena = false;
                int filaCadena = 0, colCadena = 0;
                while (pos + 4 <= libro.Length)
                {
                    int id = BitConverter.ToUInt16(libro, pos);
                    int largo = BitConverter.ToUInt16(libro, pos + 2);
                    int ini = pos + 4;
                    if (ini + largo > libro.Length) break;
                    if (id == 0x000A) break;
                    switch (id)
                    {
                        case 0x00FD: // LABELSST
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int isst = BitConverter.ToInt32(libro, ini + 6);
                            string t = isst >= 0 && isst < compartidos.Count ? compartidos[isst] : "";
                            if (t.Length > 0) hoja.Poner(r, c, new CeldaExcel { Texto = t });
                            break;
                        }
                        case 0x0204: // LABEL
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int p = ini + 6;
                            string t = LeerCadenaBiff(libro, ref p, true);
                            if (t.Length > 0) hoja.Poner(r, c, new CeldaExcel { Texto = t });
                            break;
                        }
                        case 0x0203: // NUMBER
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int xf = BitConverter.ToUInt16(libro, ini + 4);
                            double v = BitConverter.ToDouble(libro, ini + 6);
                            hoja.Poner(r, c, CeldaNumero(v, xf, xfFormato, formatos));
                            break;
                        }
                        case 0x027E: // RK
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int xf = BitConverter.ToUInt16(libro, ini + 4);
                            double v = DecodificarRk(BitConverter.ToUInt32(libro, ini + 6));
                            hoja.Poner(r, c, CeldaNumero(v, xf, xfFormato, formatos));
                            break;
                        }
                        case 0x00BD: // MULRK
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int cantidad = (largo - 6) / 6;
                            for (int i = 0; i < cantidad; i++)
                            {
                                int p = ini + 4 + i * 6;
                                int xf = BitConverter.ToUInt16(libro, p);
                                double v = DecodificarRk(BitConverter.ToUInt32(libro, p + 2));
                                hoja.Poner(r, c + i, CeldaNumero(v, xf, xfFormato, formatos));
                            }
                            break;
                        }
                        case 0x0006: // FORMULA (valor calculado guardado)
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            int xf = BitConverter.ToUInt16(libro, ini + 4);
                            if (libro[ini + 12] == 0xFF && libro[ini + 13] == 0xFF)
                            {
                                byte tipo = libro[ini + 6];
                                if (tipo == 0) { esperandoCadena = true; filaCadena = r; colCadena = c; }
                                else if (tipo == 1) hoja.Poner(r, c, new CeldaExcel { Texto = libro[ini + 8] != 0 ? "VERDADERO" : "FALSO" });
                            }
                            else
                            {
                                hoja.Poner(r, c, CeldaNumero(BitConverter.ToDouble(libro, ini + 6), xf, xfFormato, formatos));
                            }
                            break;
                        }
                        case 0x0207: // STRING (resultado de la formula anterior)
                        {
                            if (esperandoCadena)
                            {
                                int p = ini;
                                string t = LeerCadenaBiff(libro, ref p, true);
                                if (t.Length > 0) hoja.Poner(filaCadena, colCadena, new CeldaExcel { Texto = t });
                                esperandoCadena = false;
                            }
                            break;
                        }
                        case 0x0205: // BOOLERR
                        {
                            int r = BitConverter.ToUInt16(libro, ini), c = BitConverter.ToUInt16(libro, ini + 2);
                            if (libro[ini + 7] == 0)
                                hoja.Poner(r, c, new CeldaExcel { Texto = libro[ini + 6] != 0 ? "VERDADERO" : "FALSO" });
                            break;
                        }
                    }
                    pos = ini + largo;
                }
                return hoja;
            }

            static CeldaExcel CeldaNumero(double v, int xf, List<int> xfFormato, Dictionary<int, string> formatos)
            {
                int ifmt = xf < xfFormato.Count ? xfFormato[xf] : 0;
                return new CeldaExcel { EsNumero = true, Numero = v, EsFecha = EsFormatoFecha(ifmt, formatos) };
            }

            static double DecodificarRk(uint rk)
            {
                double v;
                // unchecked: el servidor compila con aritmetica checked y un RK entero negativo (bit alto en 1)
                // desbordaria al convertir uint a int.
                if ((rk & 0x02) != 0)
                    v = unchecked((int)rk) >> 2;
                else
                    v = BitConverter.Int64BitsToDouble(((long)(rk & 0xFFFFFFFC)) << 32);
                if ((rk & 0x01) != 0)
                    v /= 100;
                return v;
            }

            // Cadena BIFF8 sin cortes de registro: largo (1 o 2 bytes), opciones, [runs], [ext], caracteres.
            static string LeerCadenaBiff(byte[] b, ref int p, bool largo16)
            {
                int cch = largo16 ? BitConverter.ToUInt16(b, p) : b[p];
                p += largo16 ? 2 : 1;
                byte opciones = b[p++];
                bool alto = (opciones & 0x01) != 0;
                int runs = 0, ext = 0;
                if ((opciones & 0x08) != 0) { runs = BitConverter.ToUInt16(b, p); p += 2; }
                if ((opciones & 0x04) != 0) { ext = BitConverter.ToInt32(b, p); p += 4; }
                string s = alto ? Encoding.Unicode.GetString(b, p, cch * 2) : Latin1(b, p, cch);
                p += cch * (alto ? 2 : 1) + runs * 4 + ext;
                return s;
            }

            static string Latin1(byte[] b, int p, int n)
            {
                var ch = new char[n];
                for (int i = 0; i < n; i++) ch[i] = (char)b[p + i];
                return new string(ch);
            }

            // SST: las cadenas pueden cortarse entre el registro SST y sus CONTINUE (0x003C).
            static int LeerSst(byte[] libro, int pos, List<string> compartidos)
            {
                var partes = new List<Tuple<int, int>>();
                int largo = BitConverter.ToUInt16(libro, pos + 2);
                partes.Add(Tuple.Create(pos + 4, largo));
                int siguiente = pos + 4 + largo;
                while (siguiente + 4 <= libro.Length && BitConverter.ToUInt16(libro, siguiente) == 0x003C)
                {
                    int l = BitConverter.ToUInt16(libro, siguiente + 2);
                    partes.Add(Tuple.Create(siguiente + 4, l));
                    siguiente += 4 + l;
                }

                int parte = 0;
                int p = partes[0].Item1;
                int fin = partes[0].Item1 + partes[0].Item2;
                Func<bool> avanzarParte = () =>
                {
                    parte++;
                    if (parte >= partes.Count) return false;
                    p = partes[parte].Item1;
                    fin = partes[parte].Item1 + partes[parte].Item2;
                    return true;
                };
                Func<int, byte[]> leerBytes = (n) =>
                {
                    var r = new byte[n];
                    int k = 0;
                    while (k < n)
                    {
                        if (p >= fin && !avanzarParte()) throw new Exception("SST truncado.");
                        int tomar = Math.Min(n - k, fin - p);
                        Array.Copy(libro, p, r, k, tomar);
                        p += tomar; k += tomar;
                    }
                    return r;
                };

                int total = BitConverter.ToInt32(leerBytes(8), 4);
                for (int i = 0; i < total; i++)
                {
                    if (p >= fin && !avanzarParte()) break;
                    int cch = BitConverter.ToUInt16(leerBytes(2), 0);
                    byte opciones = leerBytes(1)[0];
                    bool alto = (opciones & 0x01) != 0;
                    int runs = 0, ext = 0;
                    if ((opciones & 0x08) != 0) runs = BitConverter.ToUInt16(leerBytes(2), 0);
                    if ((opciones & 0x04) != 0) ext = BitConverter.ToInt32(leerBytes(4), 0);
                    var sb = new StringBuilder(cch);
                    int restantes = cch;
                    while (restantes > 0)
                    {
                        if (p >= fin)
                        {
                            if (!avanzarParte()) break;
                            alto = (libro[p++] & 0x01) != 0; // cada CONTINUE repite la opcion de ancho
                        }
                        int disponibles = alto ? (fin - p) / 2 : fin - p;
                        int tomar = Math.Min(restantes, disponibles);
                        if (alto) sb.Append(Encoding.Unicode.GetString(libro, p, tomar * 2));
                        else sb.Append(Latin1(libro, p, tomar));
                        p += tomar * (alto ? 2 : 1);
                        restantes -= tomar;
                    }
                    if (runs * 4 + ext > 0) leerBytes(runs * 4 + ext);
                    compartidos.Add(sb.ToString());
                }
                return siguiente;
            }

            // Compound File Binary (OLE2): devuelve el contenido de un flujo de la raiz por nombre.
            static byte[] LeerFlujoOle(byte[] d, string nombreFlujo)
            {
                int tamSector = 1 << BitConverter.ToUInt16(d, 0x1E);
                int tamMini = 1 << BitConverter.ToUInt16(d, 0x20);
                int cantFat = BitConverter.ToInt32(d, 0x2C);
                int dirInicio = BitConverter.ToInt32(d, 0x30);
                uint corteMini = BitConverter.ToUInt32(d, 0x38);
                int miniFatInicio = BitConverter.ToInt32(d, 0x3C);
                int difatInicio = BitConverter.ToInt32(d, 0x44);

                Func<int, int> offsetSector = s => (s + 1) * tamSector;

                var sectoresFat = new List<int>();
                for (int i = 0; i < 109 && sectoresFat.Count < cantFat; i++)
                    sectoresFat.Add(BitConverter.ToInt32(d, 0x4C + i * 4));
                int difat = difatInicio;
                while (sectoresFat.Count < cantFat && difat >= 0)
                {
                    int o = offsetSector(difat);
                    int porSector = tamSector / 4 - 1;
                    for (int i = 0; i < porSector && sectoresFat.Count < cantFat; i++)
                        sectoresFat.Add(BitConverter.ToInt32(d, o + i * 4));
                    difat = BitConverter.ToInt32(d, o + porSector * 4);
                }
                var fat = new List<int>();
                foreach (int s in sectoresFat)
                {
                    int o = offsetSector(s);
                    for (int i = 0; i < tamSector / 4 && o + i * 4 + 4 <= d.Length; i++)
                        fat.Add(BitConverter.ToInt32(d, o + i * 4));
                }

                Func<int, byte[]> leerCadena = inicio =>
                {
                    var ms = new MemoryStream();
                    int s = inicio, guarda = 0;
                    while (s >= 0 && s < fat.Count && guarda++ < fat.Count)
                    {
                        int o = offsetSector(s);
                        ms.Write(d, o, Math.Min(tamSector, d.Length - o));
                        s = fat[s];
                    }
                    return ms.ToArray();
                };

                byte[] directorio = leerCadena(dirInicio);
                int raizInicio = -1;
                long raizTam = 0;
                for (int e = 0; e * 128 + 128 <= directorio.Length; e++)
                {
                    int o = e * 128;
                    int largoNombre = BitConverter.ToUInt16(directorio, o + 64);
                    byte tipo = directorio[o + 66];
                    if (tipo == 0 || largoNombre < 2) continue;
                    string nombre = Encoding.Unicode.GetString(directorio, o, largoNombre - 2);
                    int inicio = BitConverter.ToInt32(directorio, o + 116);
                    long tam = BitConverter.ToUInt32(directorio, o + 120);
                    if (tipo == 5) { raizInicio = inicio; raizTam = tam; continue; }
                    if (tipo != 2 || !string.Equals(nombre, nombreFlujo, StringComparison.OrdinalIgnoreCase)) continue;

                    if (tam >= corteMini)
                    {
                        byte[] todo = leerCadena(inicio);
                        return todo.Take((int)Math.Min(tam, todo.Length)).ToArray();
                    }
                    // Flujo chico: vive en el mini stream de la raiz.
                    byte[] miniStream = leerCadena(raizInicio);
                    byte[] miniFatBytes = leerCadena(miniFatInicio);
                    var miniFat = new List<int>();
                    for (int i = 0; i + 4 <= miniFatBytes.Length; i += 4)
                        miniFat.Add(BitConverter.ToInt32(miniFatBytes, i));
                    var ms = new MemoryStream();
                    int s = inicio, guarda = 0;
                    while (s >= 0 && s < miniFat.Count && guarda++ < miniFat.Count)
                    {
                        ms.Write(miniStream, s * tamMini, Math.Min(tamMini, miniStream.Length - s * tamMini));
                        s = miniFat[s];
                    }
                    return ms.ToArray().Take((int)tam).ToArray();
                }
                return null;
            }
        }
    }
}
