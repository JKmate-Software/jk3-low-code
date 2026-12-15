# Design

## Context

- `abm/ImportarCartola` (1111210215) es un formulario sin tabla: `ddlCuentasDeFondos` →
  `ddlConciliaciones` (`PROC_GET_CONCILIA_X_CUENTA`, períodos sin cerrar) → `ddlFormatoBanco`
  (`PROC_GET_FOR_CART_BANC_X_BANCO`, filtrado por el `COD_BANCO` que devuelve
  `PROC_GET_BANCO_X_CONCILIAC`), `archivo` (FILE), `lblNombreArchivo` y el botón
  `CONTROL_FORM_111121437` "Grabar". Los lectores antiguos por banco (`divGrilla`, solo PROMED/AMSA)
  y `claudesantarosa` (solo Santa Rosa) quedan fuera de alcance.
- I-01 ya no aplica: tras el sync con FUTURO64, `PROC_GET_BANCO_X_CONCILIAC` no filtra por
  `FORMATO_IMPORTACION`.
- `PROC_IMPORT_CARTOLA(COD_FORMATO INTEGER, TEXTO BLOB TEXT, COD_CONCILIACION_ENTRA INTEGER,
  NRO_CUENTA_BANCO_ENTRA VARCHAR(35)) RETURNS (RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(100))`.
  Webservice 111121203 con `SELECT *`. Único consumidor: `FORM_SCRIPTS` de este formulario.
- `CARTOLAS_BANCOS.GLOSA` es `VARCHAR(20)`; `SEMI_CARTOLAS_BANCOS.GLOSA` y `CONCEPTO`, 100.
- El navegador lee el archivo con `readAsDataURL` + `atob` (bytes Latin-1) y `limpiarCsv` parte por
  `;` fijo y reescribe fechas. La reescritura se mantiene (decisión del desarrollador).

## Goals / Non-Goals

**Goals:**
- Que la importación con formato grabe lo que dice el archivo, en la columna correcta, sin abortar
  por descripciones largas, y avise con un mensaje claro cuando no puede.
- Ver antes de grabar cómo se lee el archivo, y después qué se grabó.

**Non-Goals:**
- Lectores antiguos por banco, `PROC_IMP_CSV_CARTOLA`, `PROC_GRABAR_*_CARTOLAS`, Santa Rosa (I-03,
  I-04).
- Error por línea con número de línea y columna (F-10): requiere `WHEN ANY`, prohibido por
  convención sin pedido explícito. La vista previa cubre el diagnóstico.
- Paréntesis y signo al final en importes (F-06), delimitador con separadores internos (F-14),
  usuario que importó (F-19), ampliar `CARTOLAS_BANCOS.GLOSA`.
- Quitar la reescritura de fechas del navegador.
- Despliegue en FUTURO.
- Importar Excel (`.xls`/`.xlsx`): próximo change, a pedido del desarrollador. La plataforma no trae
  un lector de Excel en el navegador y la convención prohíbe librerías por CDN, así que requiere
  decidir entre una librería alojada en JK3 o la conversión en el servidor. Para no rehacer nada,
  la lectura del archivo queda en una sola función (`leerArchivoCartola`, D5) que devuelve el texto
  por líneas: el Excel solo tendría que convertirse a ese texto, y formato, vista previa e
  importación se reutilizan tal cual.

## Decisions

**D1 — Una sola lectura del archivo: `PRV_LEER_LINEAS_CARTOLA` (privado).** Selectable,
`(P_COD_FORMATO, P_TEXTO)` → una fila por línea de movimiento con `NRO_LINEA` (línea física del
texto recibido) y todos los datos. Es el cuerpo de lectura actual de `PROC_IMPORT_CARTOLA` con:
- F-01: si la celda queda vacía, `V_IDX = V_IDX + 1` antes del `CONTINUE`.
- F-08: códigos de tipo leídos una vez por importación de la fila `TIPO_MOVIMIENTO`; si alguno está
  vacío, `MAX` sobre todas las filas del formato (compatibilidad con formatos que los repetían).
- F-20: `V_COLUMNA_FECHA = NULL` al empezar cada línea.
- F-12: sin asignación para los 9 destinos técnicos retirados.
- `DEBE`, `HABER`, `SALDO_INICIAL` en `NUMERIC(18,3)`.
Las conversiones (`PROC_LIMPIAR_NUMERO`, `PROC_FECHA_STR_TO_DATE`, `TIPO_DATO`), el salto de
encabezado y los recortes izquierda/derecha no cambian. La convención Debe/Haber tampoco: `DEBE` del
formato (débito del banco) → `HABER`; `HABER` del formato → `DEBE`. Sin validación propia ni
`WHEN`: un `CAST` fallido propaga la excepción (firebird-conventions, privados).

**D2 — `PROC_IMPORT_CARTOLA` (CREATE OR ALTER, misma entrada).** Salidas: `RESULTADO`,
`MENSAJE_ERROR` (se mantienen tipo y largo), y nuevas `LINEAS INTEGER`, `TOTAL_DEBE`,
`TOTAL_HABER NUMERIC(18,3)`. Orden:
1. Período cerrado (`FECHA_CIERRE` no nula) → `RESULTADO = 0` + mensaje, `SUSPEND`, `EXIT`.
2. Movimientos conciliados (`CARTOLAS_BANCOS_DET_CONCILIA`) → ídem (F-09: antes asignaba el texto a
   `RESULTADO SMALLINT`).
3. `DELETE` de `SEMI_CARTOLAS_BANCOS` y `CARTOLAS_BANCOS` del período (igual que hoy).
4. `FOR SELECT … FROM PRV_LEER_LINEAS_CARTOLA` → `INSERT` en `SEMI_CARTOLAS_BANCOS` (todos los
   campos) y en `CARTOLAS_BANCOS` con todos los campos que la tabla tiene; `GLOSA =
   LEFT(COALESCE(GLOSA, CONCEPTO), 20)` (F-02); `NRO_CARTOLA = COD_CARTOLA_IMPORTADA`; `ESTADO =
   'Vigente'`. Acumula `LINEAS` y totales.
5. `RESULTADO = 1`.
`NRO_CUENTA_BANCO_ENTRA` se conserva sin uso (quitarlo cambia la firma).

**D3 — Vista previa `PROC_LIST_VISTA_PREVIA_CARTOLA` (público, solo lectura).** `(P_COD_FORMATO,
P_TEXTO, P_COD_CONCILIACION)`. Primero un agregado sobre `PRV_LEER_LINEAS_CARTOLA` (líneas, débitos,
créditos, fuera del período) y después `SELECT FIRST 20` de la misma lectura, repitiendo los totales
en cada fila. En lenguaje del banco: `DEBITO` = `HABER` leído, `CREDITO` = `DEBE` leído (igual que
el ABM de formatos). `BANCO_DISTINTO = 1` si `FORMATOS_CARTOLAS_BANCOS.COD_BANCO` difiere del
`CUENTAS_FONDOS.COD_BANCO` de la cuenta del período (mismo join que `PROC_GET_BANCO_X_CONCILIAC`).
Sin líneas → una fila con `RESULTADO = 0` y un mensaje que sugiere revisar líneas a saltar y
separador. `BANCOS` no tiene nombre de banco: se informa solo el indicador.

**D4 — Pantalla.** Mismo lenguaje visual que los pasos 1 y 2 (clases `.pcb-*`/`.ayc*` copiadas a un
HTMLBOX de estilos propio, prefijo `.icb-`):
- `ayudaImportarCartola` (guía plegable: los 4 pasos y qué hace la vista previa).
- `secCuentaPeriodo` "1 Cuenta y período": `ddlCuentasDeFondos` "Cuenta bancaria",
  `ddlConciliaciones` "Período a conciliar".
- `secArchivoBanco` "2 Archivo del banco": `ddlFormatoBanco` "Formato del banco", `archivo`
  "Archivo de la cartola", `lblNombreArchivo` "Archivo elegido".
- `secVistaPrevia` "3 Revisar e importar": botón nuevo `btnVistaPrevia` "Vista previa", HTMLBOX
  `resumenCartola` (totales y avisos), SELGRID `GRILLA_VISTA_PREVIA` (Línea, Fecha, Descripción,
  Débito (cargo), Crédito (abono), Nº de operación, Fuera del período; importes con `jk_Numero`,
  GRID-02) y `CONTROL_FORM_111121437` renombrado "Importar".
- `divGrilla` y `claudesantarosa` quedan al final, como hoy (ocultos por precompilador).
Orden con `modificar_control` `ORDEN` (no `mover_control`).

**D5 — JS.**
- `archivo` CHANGE: `readAsArrayBuffer`; `TextDecoder('utf-8', { fatal: true })` y, si falla,
  `TextDecoder('windows-1252')` (los dos quitan el BOM). Tope de 4 MB igual. Al cambiar archivo o
  formato se limpia la vista previa.
- `ddlFormatoBanco` `onSelectItem`: guarda el `CARACTER_SEPARADOR` del formato desde el webservice
  `PROC_GET_FOR_CART_BANC_X_BANCO` (creado con `crear_webservice_desde_procedure` si no existe; el SP
  no cambia). `limpiarCsv(texto, separador)` usa ese separador (`;` si no hay).
- `verVistaPrevia()`: valida selección, llama `PROC_LIST_VISTA_PREVIA_CARTOLA`, llena la grilla y el
  resumen; errores con `BSAlert`.
- `importarCartola()`: valida; si no hay formato y no hay lectores antiguos (I-02) → `BSAlert`;
  llama la vista previa para los avisos; si hay líneas fuera del período o banco distinto →
  `BSConfirm`; después `PROC_IMPORT_CARTOLA` y `BSAlert` con líneas y totales, o `MENSAJE_ERROR`.
- `alert` → `BSAlert` en el camino con formato y en `DDLCONCILIACIONES_ONSELECTITEM`. Los textos con
  acento del JS como entidades HTML (el VFS rompe acentos y escapes).
- El camino antiguo (`CargarDatos`, `GrabarImportacion`, `CONTROL_FORM_111121431_CLICK`) no cambia;
  `importarCartola()` lo sigue llamando cuando no hay formato y sí hay lectores antiguos.

**D6 — Guía del ABM de formatos.** En `ayudaFormatoCartola` (100841252) se quita la nota ámbar de
rodeos (códigos repetidos en todas las filas, celdas vacías con 0, descripción de hasta 20
caracteres), que este change vuelve innecesaria. Mismo HTMLBOX, con `modificar_control`.

## Risks / Trade-offs

- [Importaciones que hoy "funcionan" por casualidad cambian de resultado: celdas vacías, códigos de
  tipo] → es la corrección pedida; la vista previa permite comparar antes de grabar.
- [Más campos en `CARTOLAS_BANCOS` alimentan ramas del cruce automático que hoy quedaban vacías
  (`NUMERO_DOCUMENTO` en la rama Estado/BCI)] → solo si el formato mapea esos destinos; se verifica
  en 5.2 con un formato que no los mapea (sin cambios) y se documenta.
- [La vista previa lee el archivo dos veces] → tope de 4 MB y `FIRST 20` en la segunda pasada.
- [`mover_control` invierte el orden] → orden con `ORDEN` en `modificar_control`; foto previa de los
  controles para detectar propiedades perdidas.
- [Un `CAST` fallido sigue sin número de línea] → la vista previa lo muestra antes de grabar; el
  detalle por línea queda fuera (F-10).
