// Funcion Externa LEER_EXCEL_CARTOLA (abm/ImportarCartola, change dreg-importar-cartola-excel).
// Lector de planillas Excel (.xls BIFF8 y .xlsx) a texto separado, sin librerias externas.
// Solo usa la BCL (.NET 8): System.IO.Compression y System.Xml.Linq.
// Devuelve la primera hoja visible: una linea por fila de Excel (las filas vacias salen como linea
// vacia, igual que en un CSV), mismas columnas en todas las lineas, fechas dd/MM/yyyy y numeros con
// punto decimal sin separador de miles.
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
    // Funcion Externa LEER_EXCEL_CARTOLA. Parametro (JSON): CONTENIDO = archivo en base64,
    // SEPARADOR = separador de columnas del formato (por defecto ;).
    // Devuelve { RESULTADO, MENSAJE_ERROR, TEXTO, HOJA, LINEAS }: RESULTADO 1 con el texto, 0 con el motivo.
    // LINEAS = filas con datos de la hoja.
    public class FuncionesCSharp : BaseFuncionesCSharp
    {
        public object Ejecutar()
        {
            try
            {
                var parametros = Newtonsoft.Json.Linq.JObject.Parse(base.Parametro ?? "{}");
                string contenido = (string)parametros["CONTENIDO"] ?? "";
                string separador = (string)parametros["SEPARADOR"];
                char sep = string.IsNullOrEmpty(separador) ? ';' : separador[0];
                int coma = contenido.IndexOf(',');
                if (contenido.StartsWith("data:") && coma >= 0)
                    contenido = contenido.Substring(coma + 1);
                byte[] datos = System.Convert.FromBase64String(contenido);
                HojaExcel hoja = LectorExcelCartola.Leer(datos);
                string texto = LectorExcelCartola.ATexto(hoja, sep);
                return Respuesta(1, null, texto, hoja.Nombre, hoja.Filas.Count);
            }
            catch (System.Exception ex)
            {
                return Respuesta(0, "No se pudo leer el Excel: " + ex.Message, "", "", 0);
            }
        }

        // Diccionario (no objeto anonimo) para que las claves lleguen en mayusculas al navegador,
        // cualquiera sea la politica de nombres del serializador JSON del webservice.
        static System.Collections.Generic.Dictionary<string, object> Respuesta(int resultado, string mensaje,
            string texto, string hoja, int lineas)
        {
            return new System.Collections.Generic.Dictionary<string, object>
            {
                { "RESULTADO", resultado },
                { "MENSAJE_ERROR", mensaje },
                { "TEXTO", texto },
                { "HOJA", hoja },
                { "LINEAS", lineas }
            };
        }

        // ------------------------------------------------ lector (clases anidadas para no chocar con otras funciones)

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

            static string Formatear(CeldaExcel celda, bool fecha1904, char separador)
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
