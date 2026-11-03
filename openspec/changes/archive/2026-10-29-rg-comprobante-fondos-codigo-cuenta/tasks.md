## 1. Respaldo de los SP existentes (DESARROLLO)

- [x] 1.1 Extraer con `isql -ch ISO8859_1 -x` el DDL actual de `CONS_MOVIMIENTO_DET` a
  `db-scripts/ver_movimientos_fondos/rollback/cons_movimiento_det_codigo_leyenda_total-rollback.sql`.
  Verificar que el archivo tiene el `CREATE OR ALTER PROCEDURE CONS_MOVIMIENTO_DET` completo, con
  `INNER JOIN CUENTAS` y `CODIGO NUMERIC(18,3)`.
- [x] 1.2 Lo mismo para `CONS_MOVIMIENTO_ENCAB`, a
  `rollback/cons_movimiento_encab_sin_cheque-rollback.sql`. Verificar que incluye el
  `INNER JOIN CHEQUES`.
- [x] 1.3 Lo mismo para `PROC_GET_NIT_DET_MOV_FONDOS`, a
  `rollback/proc_get_nit_det_mov_fondos_sin_repetidos-rollback.sql`. Verificar que incluye la
  concatenación `NRO_DOCUMENTO || ', ' || NRO_DOCUMENTO_CAB`.

## 2. Stored procedures (DESARROLLO)

- [x] 2.1 Aplicar `db-scripts/ver_movimientos_fondos/pendientes/proc_get_nit_det_mov_fondos_sin_repetidos.sql`.
  Verificar con un movimiento sin cliente ni proveedor en la cabecera y con dos líneas del mismo
  tercero: `SELECT NRO_DOCUMENTO_CAB, BENEFICIARIO_CAB FROM PROC_GET_NIT_DET_MOV_FONDOS(<cod>, NULL)`
  devuelve el documento y el nombre una sola vez, sin `", "` al final.
- [x] 2.2 Aplicar `pendientes/cons_movimiento_encab_sin_cheque.sql`. Verificar que
  `SELECT * FROM CONS_MOVIMIENTO_ENCAB(1075051888)`, que no tiene cheques, devuelve 1 fila. Verificar
  también que un movimiento con más de un cheque devuelve una sola fila.
- [x] 2.3 Aplicar `pendientes/cons_movimiento_det_codigo_leyenda_total.sql`. Verificar con
  `SELECT * FROM CONS_MOVIMIENTO_DET(1075051888)` que:
  - `CODIGO` sale entero (278 / 259);
  - `LEYENDA` trae el valor de `DET_MOVIMIENTOS_FONDOS`;
  - `TOTAL_DEBE_FMT` y `TOTAL_DEBE_MONTO_LETRAS` son iguales en todas las filas y coinciden con el
    `SUM(DEBE)` del movimiento.
- [x] 2.4 Verificar el `LEFT JOIN` con un movimiento real cuya cuenta de fondos no tenga
  `COD_CUENTA_CONTABLE` (buscarlo en DESARROLLO): la línea sale con `CODIGO` nulo. Si no hay ninguno,
  dejar constancia y no crear datos.
- [x] 2.5 Regresión de los consumidores de `PROC_GET_NIT_DET_MOV_FONDOS`: correr
  `PROC_GET_DATOS_MOVIMIENTO` y `LIST_ASIENTOS_CENTROS_COSTOS` con un movimiento real. Verificar que
  devuelven filas sin error y con el beneficiario sin repetidos.
  - Resultado (2026-10-27, acordado con el desarrollador): los dos corren sin error pero sin filas.
    `PROC_GET_DATOS_MOVIMIENTO` lee de `TABLA_TEMPORAL_FILTRO`, vacía en DESARROLLO (no se cargan
    datos), y `LIST_ASIENTOS_CENTROS_COSTOS` no devolvió filas en las fechas probadas. Ambos usan solo
    el bloque por `ITEM`, que no cambió. Se verificaron con datos `PROC_GET_DATOS_CHEQUE` (cheque
    86889) y `CONS_MOVIMIENTO_ENCAB` (1075051888, 1075047987).

## 3. Reporte CR_ComprobanteFondo (DESARROLLO)

- [x] 3.1 Con `obtener_json_reporte` de `CR_ComprobanteFondo` y después `modificar_json_reporte`,
  cambiar solo la fuente `CONS_MOVIMIENTO_DET` del diccionario: agregar la columna `LEYENDA`
  (`System.String`). `CODIGO` queda `System.String`, como el resto de las columnas de la fuente: con
  el SP en `BIGINT` ya llega sin decimales.

  No tocar páginas ni componentes. Verificar con otro `obtener_json_reporte` que solo cambió ese
  bloque.
- [x] 3.2 `abrir_vista_previa_reporte` de `CR_ComprobanteFondo` con un movimiento sin cheque y con dos
  líneas de cuentas contables distintas. Verificar que:
  - el Código es distinto en cada línea y no tiene decimales;
  - la cabecera aparece;
  - la Razón Social / NIT no repite terceros.
  - Resultado (2026-10-27): impreso por el desarrollador desde `abm/ver_movimientos_fondos`, PDF en
    `workspace/ver_mov_fondos/`. 1075051888: cabecera presente, códigos 278 / 259 sin decimales.
    1075051504: `80099776-0, 80090045-6` una vez cada uno. 1075051874: RETENCIONES IVA con Código
    vacío. La columna LEYENDA solo se muestra para PARQUESANTO DEL ECUADOR / SERVIES, que no existen
    en DESARROLLO: no se puede ver impresa; el dato del SP se verificó en 2.3.
- [x] 3.3 `abrir_vista_previa_reporte` de `reportePagare` con un movimiento de `abm/LiquidacionPaciente`.
  Verificar que el importe (`$ {TOTAL_DEBE_FMT}`) es el total del debe del movimiento.
  - Resultado (2026-10-27, verificado por SQL, acordado con el desarrollador): en DESARROLLO
    `abm/LiquidacionPaciente` no imprime `reportePagare` (ante `WFormReportePagareNota.aspx` muestra
    "El Tipo de reporte Pagare no esta configurado en esta versión") y además falla antes por el
    webservice `PROC_AUTORIZACION_X_USU_DESC` (112081177), cuyo SP no existe en DESARROLLO (ajeno a
    este change). `CONS_MOVIMIENTO_DET(1075051595)` (5 líneas al debe, 2 con centro de costo):
    `TOTAL_DEBE_FMT` = `106.100,00` y `TOTAL_DEBE_MONTO_LETRAS` iguales en las 6 filas y = `SUM(DEBE)`.

## 4. JSON del reporte para Campos de Paz

- [x] 4.1 Pedirle al desarrollador que exporte el blob `REPORTE` de `CR_ComprobanteFondo` con
  `COD_MODIFICACION = 12` de `MEDELLIN64` a `workspace/CR_ComprobanteFondo_v12_camposdepaz.json`
  (SQLHammer, Data | Blob → Save to file). Verificar que el archivo es JSON válido y que `Text18` vale
  `{PROC_GET_DATOS_MOVIMIENTO.CODIGO_CUENTA_FONDO}`.
- [x] 4.2 Generar `docs/explorations/75170-CR_ComprobanteFondo-camposdepaz.json` a partir de la v12:
  - cambiar `Text18` (Guid `9e7c44e1cea24444b2079dd507bb9b74`) a `{CONS_MOVIMIENTO_DET.CODIGO}`;
  - en la fuente `CONS_MOVIMIENTO_DET` del diccionario, agregar `CODIGO` y `LEYENDA`, ambos
    `System.String` como el resto de las columnas.

  Verificar con un diff contra la v12 que solo cambian esos tres nodos y que el resultado es JSON
  válido.
  - Resultado (2026-10-28): se editó el texto de la v12 (CRLF y formato intactos). El diff
    estructural da exactamente `Columns.7` (`CODIGO`) y `Columns.8` (`LEYENDA`) nuevos en
    `DataSources.8` (`CONS_MOVIMIENTO_DET`), más `Text18.Text.Value`. JSON válido. En la v12, `DEBE`
    y `HABER` de esa fuente son `System.Double` (no `String` como en DESARROLLO); no se tocaron.

## 5. Despliegue en el cliente (lo hace el desarrollador, no el agente)

- [x] 5.1 Entregarle al desarrollador el paquete para Campos de Paz:
  - los tres scripts de `pendientes/`, ya aplicados en DESARROLLO;
  - el JSON de la task 4.2;
  - el aviso de respaldar antes los tres SP del cliente (`RDB$PROCEDURE_SOURCE`).

  El agente no ejecuta nada en `MEDELLIN64`. El desarrollador confirma que el comprobante
  A-0001-00005047 muestra 13050501 en CLIENTES NACIONALES y 13050502 en CENIZARIOS Y OSARIOS.
  - Comparación con los SP del cliente (2026-10-28, código pasado por el desarrollador). No se pierde
    ninguna personalización:
    - `CONS_MOVIMIENTO_ENCAB`: el cliente ya no tiene el `INNER JOIN CHEQUES`, y tampoco
      `MOTIVO_ANULACION`. La v12 no usa esa columna. Desplegarlo es opcional: solo agrega esa salida.
    - `PROC_GET_NIT_DET_MOV_FONDOS`: el cliente ya evita la `", "` final y el desborde, pero repite
      terceros, que es el NIT repetido del 5047. Para el cliente se usa
      `docs/explorations/75170-proc_get_nit_det_mov_fondos-camposdepaz.sql`, igual al de DESARROLLO
      salvo `BENEFICIARIO_CAB VARCHAR(1029)`, el tipo actual del cliente. Si hay varios terceros
      distintos, el orden de la lista puede cambiar.
    - El testing de Medellín no tiene el A-0001-00005047: probar ahí con otro ajuste sin cheque con
      dos cuentas contables distintas.
    - Paquete: obligatorios `CONS_MOVIMIENTO_DET` (aplicados/) y el JSON de la task 4.2;
      recomendada la copia de `PROC_GET_NIT_DET_MOV_FONDOS` para el cliente; opcional
      `CONS_MOVIMIENTO_ENCAB`.
  - Resultado (2026-10-29): Milton validó en testing y el desarrollador desplegó en producción.
    A-0001-00005047 reimpreso (`workspace/CR_ComprobanteFondo-camposdepaz.PDF`): 13050501 en
    CLIENTES NACIONALES, 13050502 en CENIZARIOS Y OSARIOS, cabecera presente, NIT 24835227 una sola
    vez, totales 214.500,00 / 214.500,00.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Correr el smoke de los formularios que abren estos reportes; los dos ya están en
  `playwright/formularios.json`:
  - `npm test -- -g "ver_movimientos_fondos"`
  - `npm test -- -g "LiquidacionPaciente"`

  Verificar que pasan. Es solo un smoke: el contenido del comprobante lo verifican las tasks 3.2 y
  3.3.
  - Marcada por el desarrollador (2026-10-29); el agente no corrió el smoke.

## 7. Verificación manual

- [x] 7.1 Desde `abm/ver_movimientos_fondos`, imprimir un ajuste sin cheque con dos cuentas contables
  distintas. El desarrollador confirma, con captura, que se ven el Código de cada línea, la cabecera y
  el beneficiario.
  - Resultado (2026-10-29): verificado en producción con A-0001-00005047 (ver 5.1). No se imprimió
    un movimiento con cheque.
