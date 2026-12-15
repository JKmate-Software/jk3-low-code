# Proposal

## Why

Muchos bancos entregan el extracto como planilla Excel (`.xls` o `.xlsx`) y `abm/ImportarCartola`
(1111210215) solo lee texto separado (CSV/TXT): hoy hay que abrir la planilla y guardarla como CSV a
mano, lo que cambia fechas e importes según la configuración regional de cada PC. El desarrollador
pidió poder subir el Excel tal cual lo da el banco, reutilizando los formatos de cartola. Además, las
planillas suelen traer filas de totales o notas al pie sin fecha, que hoy se grabarían como
movimientos.

## What Changes

- **Excel en Importar Cartola**: el archivo elegido puede ser `.xls` (Excel 97-2003) o `.xlsx`. La
  pantalla lo detecta sola y lo convierte en el servidor a texto con el separador del formato
  elegido; vista previa, avisos e importación funcionan igual que con un CSV.
- **Lector en el servidor**: Función Externa nueva `LEER_EXCEL_CARTOLA` (C#, sin librerías
  externas): lee la primera hoja visible, fechas como `dd/mm/aaaa` y números con punto decimal sin
  separador de miles, sin importar cómo los muestre la planilla. Un archivo que no es Excel o está
  dañado devuelve un mensaje claro.
- **Líneas sin fecha**: en un formato que tiene columna de fecha, una línea sin fecha (totales, notas
  al pie) no se graba ni se suma; la vista previa y el mensaje final informan cuántas se ignoraron.
  Vale también para CSV. Formatos sin columna de fecha: sin cambios.
- **Guías en pantalla**: Importar Cartola menciona Excel; la de formatos de cartola explica cómo
  configurar un formato para Excel (columna 1 = A, punto decimal).
- **Circuito de prueba en DESARROLLO** (datos descartables): formato "PRUEBA EXCEL - LIBRO BANCO
  CONTINENTAL" (banco 425) y período 01/11/2026–16/11/2026 de la cuenta 1073742464, para importar
  `LIBRO BCO CONTI AL 15-11.xls` sin modificarlo.

## Capabilities

### New Capabilities
- `ImportarCartola/importacion-cartola-excel`: lectura de una cartola en planilla Excel (`.xls` /
  `.xlsx`) y su conversión al texto que interpretan los formatos de cartola.

### Modified Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: se agrega el tratamiento de líneas sin fecha
  (no se graban, se informan). La capability la crea el change `dreg-importar-cartola-entendible`,
  todavía sin archivar: este change se archiva después de aquel.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210215-ImportarCartola/`: eventos `FORM_SCRIPTS`
  (`leerArchivoCartola`, `datosParaImportar`, `verVistaPrevia`, `ejecutarImportacion`,
  `mostrarResumenCartola`, `importarCartola`) y `CONTROL_FORM_111121392_CHANGE`; texto del HTMLBOX
  `ayudaImportarCartola`. `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/`: texto del HTMLBOX
  `ayudaFormatoCartola`. Sin controles nuevos.
- **Tools MCP**: `crear_funcion_externa` (`LEER_EXCEL_CARTOLA`, código en
  `funcion-externa/LEER_EXCEL_CARTOLA.cs` de este change), `modificar_control` (guías),
  `compilar_y_previsualizar`. Los `.js` de eventos existentes se reescriben completos en `eventos/`.
- **BD** (scripts en `db-scripts/ImportarCartola/`, sin cambios de esquema):
  `PRV_LEER_LINEAS_CARTOLA` (salida nueva `SIN_FECHA`), `PROC_IMPORT_CARTOLA` y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (salida nueva `LINEAS_SIN_FECHA`), con respaldo en `rollback/`.
  Datos de prueba en `datos-prueba/` (alta y limpieza del formato y el período de prueba).
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_IMPORT_CARTOLA` → `abm/ImportarCartola` (`FORM_SCRIPTS`, webservice `PROC_IMPORT_CARTOLA`):
    riesgo **MEDIO** (deja de grabar líneas sin fecha en formatos con fecha; agrega un campo de
    resultado, BAJO). Único consumidor.
  - `PROC_LIST_VISTA_PREVIA_CARTOLA` → `abm/ImportarCartola` (`FORM_SCRIPTS`, webservice del mismo
    nombre): riesgo **MEDIO** (los totales excluyen las líneas sin fecha; agrega un campo, BAJO).
  - `PRV_LEER_LINEAS_CARTOLA`: sin consumidores fuera de los dos SPs anteriores (agrega una salida al
    final, BAJO).
- **Webservice**: la Función Externa se compila al iniciar el webservice: después de crearla hay que
  reiniciar el webservice de DESARROLLO (y enviarla al VCS para otras instancias).
- **Dependencias nuevas** en `dependencias/dependencias.json`: ninguna (las Funciones Externas no se
  declaran ahí; los webservices ya están linkeados).
- **FUTURO**: requiere desplegar también los SPs del change anterior y la Función Externa (fuera de
  este change).
