# Proposal

## Why

`abm/ImportarCartola` (1111210215) es el paso 3 del circuito de conciliación y el que más datos
falsos puede generar: `PROC_IMPORT_CARTOLA` corre todas las columnas cuando una celda viene vacía
(un abono se graba como cargo sin error, F-01), aborta la importación completa con cualquier
descripción de más de 20 caracteres (F-02), rompe con un error de conversión cuando el período ya
está conciliado (F-09) y pierde datos que la conciliación usa (F-12). Además la pantalla no muestra
qué se leyó del archivo antes ni después de grabar (F-16). Es el paso siguiente del plan de la
auditoría (`docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md`, §7.1, §7.2 y
§8), después de formatos (paso 1) y períodos (paso 2).

## What Changes

- **Lectura del archivo con formato** en un SP privado nuevo `PRV_LEER_LINEAS_CARTOLA`, que usan
  la vista previa y la importación (una sola lógica):
  - una celda vacía igual ocupa su columna (F-01);
  - los códigos de débito/crédito se leen de la fila `TIPO_MOVIMIENTO` del formato, no de la última
    columna leída (F-08); los formatos que los repetían en todas las filas siguen funcionando;
  - la fecha no hereda el valor de una línea anterior (F-20);
  - los destinos técnicos retirados de la lista en el paso 1 se ignoran (ya no pisan el id de
    importación ni el período, F-12);
  - importes en `NUMERIC(18,3)` (antes `(12,3)`).
- **`PROC_IMPORT_CARTOLA`** (misma firma de entrada; agrega salidas `LINEAS`, `TOTAL_DEBE`,
  `TOTAL_HABER`):
  - período conciliado o cerrado → `RESULTADO = 0` con `MENSAJE_ERROR` (F-09);
  - `GLOSA` de `CARTOLAS_BANCOS` = primeros 20 caracteres de la glosa o la descripción (F-02, sin
    cambiar la tabla);
  - copia a `CARTOLAS_BANCOS` todos los datos que hoy se pierden (`NUMERO_DOCUMENTO`,
    `CODIGO_OFICINA`, `CODIGO_GLOSA`, `NRO_COMPROBANTE`, `NRO_CHEQUE`, etc., F-12).
- **Vista previa** (F-16): SP nuevo `PROC_LIST_VISTA_PREVIA_CARTOLA`, solo lectura: primeras 20
  líneas interpretadas (fecha, descripción, débito, crédito, Nº de operación) y totales, más avisos
  de líneas fuera del período y de formato de otro banco.
- **Pantalla**: secciones (Cuenta y período / Archivo del banco / Vista previa), rótulos claros,
  guía en pantalla, botón **Vista previa** con grilla y resumen, y **Importar** (antes "Grabar") que
  avisa y pide confirmación si hay líneas fuera del período o el banco no coincide, y al terminar
  informa líneas y totales importados.
- **Archivo en el navegador**: se lee con su codificación real (UTF-8 o ANSI, F-15) y la
  reescritura de fechas, que se **mantiene**, usa el separador del formato en vez de `;` fijo (F-04
  parcial).
- **Sin formato**: si el cliente no usa los lectores antiguos por banco, "Importar" pide elegir el
  formato en vez de no hacer nada (I-02).
- Guía del ABM de formatos: se quitan las notas de rodeo que este change vuelve innecesarias (códigos
  repetidos en todas las filas y celdas vacías completadas con 0).

## Capabilities

### New Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: lectura de una cartola bancaria con un formato
  configurado, vista previa y grabación en `SEMI_CARTOLAS_BANCOS` / `CARTOLAS_BANCOS` para el
  período elegido.

### Modified Capabilities
- (ninguna; `formatos_cartolas_bancos/configuracion-formato-cartola` no cambia de requisitos, solo
  el texto de su ayuda)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210215-ImportarCartola/` — controles `ddlCuentasDeFondos`,
  `ddlConciliaciones`, `ddlFormatoBanco`, `archivo`, `lblNombreArchivo`, `CONTROL_FORM_111121437`
  (Grabar → Importar); eventos `FORM_SCRIPTS`, `FORM_ONLOAD`, `CONTROL_FORM_111121392_CHANGE`,
  `CONTROL_FORM_111121437_CLICK`, `DDLCONCILIACIONES_ONSELECTITEM`. No se tocan los lectores antiguos
  por banco (`divGrilla`, `GRILLACARTOLA`, `CargarDatos`, `GrabarImportacion`) ni `claudesantarosa`.
  `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/`: solo el texto del HTMLBOX `ayudaFormatoCartola`.
- **Tools MCP**: `modificar_control`, `crear_control` (secciones, guía, botón Vista previa, SELGRID
  `GRILLA_VISTA_PREVIA`, resumen), `agregar_columna_grilla`, `crear_evento_control`,
  `crear_webservice_desde_procedure`, `compilar_y_previsualizar`. El orden se fija con `ORDEN` en
  `modificar_control` (`mover_control` invierte el orden, ver paso 2).
- **BD** (scripts en `db-scripts/ImportarCartola/`): `PRV_LEER_LINEAS_CARTOLA` (nuevo),
  `PROC_IMPORT_CARTOLA` (modificado, con respaldo en `rollback/`), `PROC_LIST_VISTA_PREVIA_CARTOLA`
  (nuevo). Sin cambios de esquema.
- **Consumidores de `PROC_IMPORT_CARTOLA`** (`JKMT_DONDE_SE_USA`): `abm/ImportarCartola`
  (`FORM_SCRIPTS`, webservice `PROC_IMPORT_CARTOLA`), riesgo **MEDIO** (cambia la lógica interna; la
  firma de entrada se mantiene y solo se agregan campos de resultado, BAJO). Es el único consumidor.
- **Dependencias nuevas** a declarar en `dependencias/dependencias.json`: webservice
  `PROC_LIST_VISTA_PREVIA_CARTOLA`.
- **Comportamiento**: las importaciones con celdas vacías, descripciones largas o códigos de tipo
  solo en su fila pasan a grabarse bien; antes fallaban o grababan datos corridos. Los campos nuevos
  que llegan a `CARTOLAS_BANCOS` (p. ej. `NUMERO_DOCUMENTO`) pasan a estar disponibles para el cruce
  automático de `PROC_CONCILIACION_CARTOLAS_JK3` en las ramas que los usan.
- **FUTURO**: su `PROC_IMPORT_CARTOLA` es la versión anterior a `NUMERO_COLUMNA`; llevar este change
  allá requiere el script de despliegue correspondiente (fuera de este change).
