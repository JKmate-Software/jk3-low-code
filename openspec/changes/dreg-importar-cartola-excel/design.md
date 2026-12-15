# Design

## Context

- Motivación y alcance: ver `proposal.md`. Parte de lo que dejó `dreg-importar-cartola-entendible`
  (sin archivar): toda lectura del archivo pasa por `leerArchivoCartola` (`FORM_SCRIPTS`), el texto
  se limpia con `limpiarCsv(texto, separadorFormato)` y lo interpretan `PRV_LEER_LINEAS_CARTOLA`
  (vía `PROC_LIST_VISTA_PREVIA_CARTOLA` y `PROC_IMPORT_CARTOLA`).
- El webservice JK3 solo tiene ClosedXML (lo usa `WS_metodo2csv`, cargado desde `DLLExternas`), que
  lee `.xlsx` pero no `.xls` BIFF8, el formato del archivo de prueba y de muchos bancos. No hay
  ExcelDataReader/NPOI. La convención JS prohíbe librerías por CDN.
- Funciones Externas: clase `FuncionesCSharp : BaseFuncionesCSharp` con `Ejecutar()`, parámetros en
  `base.Parametro` (JSON); el webservice las compila al iniciar. Patrón de archivo en base64 ya usado
  por `CARGADEARCHIVO`. En JS, `WebserviceJKMT.FuncionExterna(nombre, params, ok, error)` y `ok`
  recibe el objeto devuelto (`resultado` de la respuesta).
- `limpiarCsv` descarta líneas vacías y reescribe `dd/mm/aaaa` a `d/m/aaaa`; con `SEPARADOR_FECHA`
  `/` (obligatorio desde el paso 1) `PROC_FECHA_STR_TO_DATE` lo interpreta bien. Verificado:
  `PROC_FECHA_STR_TO_DATE('2/11/2026','DDMMAAAA','/')` = 2026-11-02.
- Hay formatos de prueba sin columna `FECHA` (5, 6, 7, 9, 10).

## Goals / Non-Goals

**Goals:**
- Subir el Excel del banco tal cual, con el mismo formato, vista previa e importación que un CSV.
- Que una fila sin fecha no termine grabada como movimiento.

**Non-Goals:**
- Elegir la hoja (se lee la primera visible), celdas combinadas, fórmulas sin valor calculado
  guardado, Excel con contraseña, `.xlsb` y `.ods`.
- Usar `TIPO_ARCHIVO` del formato para decidir cómo leer (sigue informativo; el contenido del
  archivo manda).
- Excel con los lectores antiguos por banco (PROMED/AMSA) ni en Santa Rosa.
- Despliegue en FUTURO y envío de la Función Externa al VCS central.
- Formatos legados sin separador de fecha (p. ej. el 11): `limpiarCsv` les rompe los días de un
  dígito; ya no se pueden guardar así desde el paso 1 (se anota como hallazgo).

## Decisions

**D1 — Lector propio en C# sin librerías, en una Función Externa `LEER_EXCEL_CARTOLA`.** Lee
`.xls` (contenedor OLE2 + registros BIFF8: SST con `CONTINUE`, `LABELSST`, `LABEL`, `NUMBER`, `RK`,
`MULRK`, `FORMULA`+`STRING`, `BOOLERR`, `FORMAT`/`XF` para detectar fechas, `DATEMODE`) y `.xlsx`
(`System.IO.Compression` + `System.Xml.Linq`: `workbook.xml`, `sharedStrings.xml`, `styles.xml`,
primera hoja visible). Las clases auxiliares van anidadas en `FuncionesCSharp` para no chocar con
otras funciones. Respuesta: diccionario `{RESULTADO, MENSAJE_ERROR, TEXTO, HOJA, LINEAS}` (claves en
mayúsculas con cualquier política del serializador). Prototipado y probado con .NET 9: con el
archivo de prueba, `.xls` y su copia `.xlsx` dan exactamente el mismo texto que la referencia
`xlrd` (64 líneas). Código: `funcion-externa/LEER_EXCEL_CARTOLA.cs`.
- *Alternativas*: ClosedXML (no lee `.xls`); agregar ExcelDataReader/NPOI al webservice (instalar
  DLLs en cada servidor, fuera del alcance del desarrollador); SheetJS en el navegador (librería
  externa, prohibida por convención); pedir guardar como CSV (lo que se quiere evitar).

**D2 — El separador lo pone el formato, la conversión es perezosa.** Al elegir el archivo, la
pantalla guarda los bytes en base64 (`archivoExcel`) y no convierte. Antes de la vista previa o de
importar, `prepararTextoCartola(alTerminar)` llama a `LEER_EXCEL_CARTOLA` con
`SEPARADOR = separadorFormato` y deja el texto en `Datos_Csv`; si el separador no cambió, reutiliza
el texto ya convertido. Así el formato puede elegirse antes o después del archivo. El texto convertido
pasa por `limpiarCsv` como un CSV (una sola lógica). Detección por contenido: `D0 CF 11 E0` (`.xls`)
o `50 4B` (`.xlsx`).
- *Alternativa*: convertir al elegir el archivo con `;` fijo: se rompe con formatos de otro
  separador.

**D3 — Normalización en el servidor.** Fechas (celdas numéricas con formato de fecha incorporado o
personalizado con `d`/`y`) → `dd/mm/aaaa`; números → invariante con punto, sin miles; textos sin
saltos de línea ni comillas, con el separador reemplazado por coma. Filas vacías → línea vacía (la
descarta `limpiarCsv`, igual que en un CSV). El formato para Excel se configura con separador decimal
`.` y fecha `DMA` con `/`; lo explica la guía de formatos.

**D4 — Líneas sin fecha: se marcan en el privado y deciden los llamadores.**
`PRV_LEER_LINEAS_CARTOLA` agrega al final la salida `SIN_FECHA` (1 si el formato tiene fila `FECHA`
y la línea quedó sin fecha). `PROC_IMPORT_CARTOLA` las saltea y las cuenta; `PROC_LIST_VISTA_PREVIA_CARTOLA`
las excluye de la lista y de los totales y las cuenta. Ambos agregan `LINEAS_SIN_FECHA` al final de
sus salidas (los webservices usan `SELECT *`, la firma de entrada no cambia).
- *Alternativa*: descartarlas dentro del privado: la vista previa no podría informarlas.

**D5 — Pantalla.** `mostrarResumenCartola` agrega el aviso de líneas sin fecha (informativo, no pide
confirmación: no se graban); `ejecutarImportacion` lo suma al mensaje final. `importarCartola` sin
formato y con Excel: `BSAlert` en vez del lector antiguo. Textos con acento como entidades HTML. Las
guías se cambian con `modificar_control` (solo texto).

**D6 — Circuito de prueba como datos descartables** (`datos-prueba/`): formato de banco 425 con
`CANT_FILAS_EXCLUIR = 1`, `;`, columnas 1 FECHA, 4 CONCEPTO, 5 SERIAL, 6 HABER (el DEBE del libro es
crédito para el banco), 7 DEBE, 12 COD_MOVIMIENTO_BANCO; período abierto 01/11–16/11/2026 con saldo
inicial 33.960.379. Validados antes con `PROC_VAL_FORMATO_CARTOLA` y
`PROC_VAL_PERIODO_CONCILIACION`. Script de limpieza incluido.

## Risks / Trade-offs

- [El compilador de Funciones Externas puede no referenciar `System.IO.Compression` o
  `System.Xml.Linq`] → La task de alta la verifica con un `.xlsx` real; si falla solo `.xlsx`, usar
  ClosedXML para ese caso (ya lo usa `WS_metodo2csv`).
- [Hay que reiniciar el webservice para cargar la función] → Lo hace el desarrollador; la task lo
  pide y no se marca hasta la prueba.
- [Un formato de Excel configurado con coma decimal leería mal los importes con decimales] → La guía
  lo indica; la vista previa muestra totales antes de grabar.
- [Archivo grande en base64 (≈ +33 %)] → Se mantiene el límite de 4 MB del control `archivo`.
- [Una fila sin fecha con texto en una columna de importe sigue cortando con error de conversión] →
  Igual que hoy; la vista previa muestra el error antes de grabar.
- [Fórmulas sin valor calculado guardado (archivos generados por algunos sistemas)] → Celda vacía;
  se ve en la vista previa.

## Migration Plan

1. Respaldos en `rollback/`, scripts 01–03 con confirmación (`jkmate-apply`).
2. Crear la Función Externa, reiniciar el webservice de DESARROLLO, probarla.
3. Eventos y guías, compilar.
4. Datos de prueba con confirmación; prueba con el archivo del desarrollador.
Rollback: scripts de `rollback/`, versión anterior de los eventos (`COD_MODIFICACION`) y desactivar la
Función Externa (`ACTIVO`).
