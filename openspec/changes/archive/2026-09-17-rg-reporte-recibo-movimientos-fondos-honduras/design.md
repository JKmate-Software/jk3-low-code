## Context

Ver `proposal.md` - Why. El reporte a construir (armado manualmente por el desarrollador, fuera
de este change) replica un comprobante Delphi (`ReporteReciboZHondurasNuevo`, fuente relevada en
`Z:\DESARROLLO\workspace\D-6034\`). La investigación inicial (leer el `.pas`/`.dfm`) llevó a
suponer que hacía falta un procedure nuevo para consolidar `COMPROBANTES`/`PRE_COMPROBANTES` +
`CUOTAS_IMPUTADAS` + `LIST_DET_CUPONCHEQUEDOC_X_MOVIF`. Una segunda investigación, esta vez
directa contra la base `jk3-DESARROLLO` (`extract_ddl`/`get_dependencies`/`query_database`),
encontró que **ese contrato de datos ya existe casi completo**:

- **`CONS_RECIBO_MOVIMIENTO_ENCAB(COD_MOVIMIENTO_FONDO)`**: devuelve encabezado de
  empresa/sucursal (desde `EMPRESAS`/`SUCURSALES`, no hardcodeado), datos de cliente, concepto y
  total del movimiento (`MOVIMIENTOS_FONDOS`), e importe en letras ya resuelto
  (`MONTO_IMPORTE_EN_LETRAS_Y_DEC` + `PROC_CAPITALIZAR_TEXTO`). Ya tiene webservice activo
  (`COD_METODO_WEBSERVICE 111741613`) y ya lo consumen 4 reportes reales: `reporteReciboCaja`,
  `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`,
  `reporteReciboDeCobroTepic`.
- **`CUOTAS_IMPUTADAS_MOV(COD_MOVIMIENTO_FONDO)`**: variante de `CUOTAS_IMPUTADAS` (la función que
  usa el Delphi original) ya parametrizada por `COD_MOVIMIENTO_FONDO` -- mismo parámetro que
  `CONS_RECIBO_MOVIMIENTO_ENCAB`. Ya arma líneas de detalle de cuotas/créditos asociados al
  movimiento (múltiples renglones si corresponde). Sin consumidores previos (`JKMT_DONDE_SE_USA`
  vacío) -- extendida (ver Decisions) con un fallback a `MOVIMIENTOS_FONDOS.CONCEPTO` para
  movimientos sin cuotas/créditos. El desarrollador ya registró su webservice.
- **`PROC_REP_FACTURACION_ENCAB`** (el equivalente para facturas Honduras que el desarrollador ya
  implementó) muestra el patrón exacto a replicar para lo que le falta a
  `CONS_RECIBO_MOVIMIENTO_ENCAB`: bajo `IF (PROC_EXISTE_PRECOMPILADOR('PRJ_HONDURAS'))`, agrega
  forma de pago (Efectivo/Cheque/T-C + banco/tarjeta + número, vía
  `LIST_DET_CUPONCHEQUEDOC_X_MOVIF(COD_MOVIMIENTO_FONDO)`), recibo provisional, número de
  comprobante formateado (`PROC_NRO_COMPROBANTE_HONDURAS`), y el envoltorio
  `"LPS " || IMPORTE_LETRAS || " ***************"` sobre el importe en letras.

Esto reemplaza por completo la suposición original de la tarea D-6034 (que el origen fuera
directamente `MOVIMIENTOS_FONDOS`/`DET_MOVIMIENTOS_FONDOS`) y la primera iteración de este design
(que proponía crear `PROC_GET_RECIBO_MOV_FONDO`/`PROC_LIST_DET_RECIBO_MOV_FONDO`/
`UTIL_NUM_A_LETRAS` desde cero). Al ser toda esta investigación contra `jk3-DESARROLLO` -- la base
compartida donde `PRJ_HONDURAS` ya convive con otros precompiladores de país (Chile, Tepic,
Colombia, Valle Unidos) en el mismo código -- también quedan resueltos los riesgos que este
documento tenía anotados sobre si estos objetos existían en el esquema de Honduras.

## Goals / Non-Goals

**Goals:**
- Determinar qué procedures ya existentes se reutilizan tal cual y cuáles hay que extender, en vez
  de crear procedures nuevos.
- Definir el script concreto de extensión de `CONS_RECIBO_MOVIMIENTO_ENCAB` (columnas nuevas,
  guardadas bajo `PRJ_HONDURAS`) sin alterar su comportamiento para los 4 reportes que ya lo
  consumen.
- Dejar explícito qué queda a criterio del desarrollador al armar el reporte manualmente (ver Open
  Questions).

**Non-Goals:**
- No se crea, vincula ni diseña el reporte web JK3 en sí -- lo arma el desarrollador manualmente
  en la instancia HONDURAS, fuera de este change.
- No se decide ningún formulario/proceso JK3 destino -- no aplica, no se vincula nada.
- No se diseña el flujo de anulación/reimpresión (fuera de alcance, ver proposal).

## Decisions

### Extender `CONS_RECIBO_MOVIMIENTO_ENCAB` en vez de crear un procedure nuevo
`CONS_RECIBO_MOVIMIENTO_ENCAB(COD_MOVIMIENTO_FONDO)` ya resuelve toda la cabecera (empresa/
sucursal desde config real, cliente, concepto/total del movimiento, importe en letras). Se agrega,
bajo `IF (PROC_EXISTE_PRECOMPILADOR('PRJ_HONDURAS'))` (mismo patrón que ya usa
`PROC_REP_FACTURACION_ENCAB`), un bloque que resuelve:

- Forma de pago: `COMP_PAGO_EFECTIVO`/`COMP_PAGO_CHEQUE`/`COMP_PAGO_TARJETA` (`VARCHAR(1)`, `'X'`
  o vacío) + `COMP_PAGO_DESCRIP` + `COMP_PAGO_NRO`, obtenidos con
  `SELECT FIRST 1 ... FROM LIST_DET_CUPONCHEQUEDOC_X_MOVIF(:COD_MOVIMIENTO_FONDO)`, con la misma
  prioridad Cheque > T.C. > Efectivo que usa `PROC_REP_FACTURACION_ENCAB`. Verificado con
  `query_database` contra 3 casos reales (efectivo, tarjeta, cheque): la lógica coincide con el
  flag `EFECTIVO` que la propia `LIST_DET_CUPONCHEQUEDOC_X_MOVIF` ya calcula.
- `COMP_RECIBO_PROVISORIO` (`NRO_PROVISORIO_VEND`, de la misma llamada a
  `LIST_DET_CUPONCHEQUEDOC_X_MOVIF`) y `COMP_OBSERVACIONES_MOV` (`COMPROBANTES.OBSERVACIONES`,
  resuelto vía `COMPROBANTES.COD_MOVIMIENTO_FONDO` -- mismo join que el procedure ya usa hoy sin
  cambios para `DIRECCION_COBRO`, sin garantía de que exista una fila vinculada para todo
  movimiento; queda `NULL` si no hay ninguna, igual que ya pasa con `DIRECCION_COBRO`).
- **Número de recibo -- no requiere ningún campo nuevo.** Se descartó (tras verificarlo mal contra
  datos reales y corregirlo) un `MOVI_NRO_COMPROBANTE_FORMATO` calculado como
  `LETRA-LPAD(COD_TALONARIO,4,'0')-RIGHT(NRO_COMPROBANTE,8)`: `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE`
  (expuesto hoy como `MOVI_NRO_COMPROBANTE`, sin cambios) ya viene almacenado con el formato fiscal
  completo de 3 segmentos (confirmado contra varios registros reales, ej. `P-0001-00800009`,
  `G-0001-00008743`, `X-0001-00027375` -- el segmento medio no depende de `COD_TALONARIO`, dos
  talonarios distintos dan ambos "0001"). El formato de 4 segmentos de
  `PROC_NRO_COMPROBANTE_HONDURAS` es exclusivo de comprobantes fiscales factura/NC/ND y no aplica
  a este recibo (confirmado con el desarrollador).
- `IMPORTE_LETRAS` envuelto: `IMPORTE_LETRAS = 'LPS ' || :IMPORTE_LETRAS || ' ***************'`.

Todas las columnas nuevas se agregan al final de la lista `RETURNS` (no se reordena ni se toca
ninguna existente), quedan `NULL`/vacías fuera de `PRJ_HONDURAS` (comportamiento actual intacto
para `reporteReciboCaja`, `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`,
`reporteReciboDeCobroTepic`), y el `ALTER PROCEDURE` sigue el naming/límite de 31 caracteres de
`firebird-conventions` (el nombre no cambia).

**Alternativa descartada:** crear un procedure nuevo paralelo (`PROC_GET_RECIBO_MOV_FONDO` de una
iteración anterior de este design). Se descarta porque duplicaría toda la lógica de cabecera que
`CONS_RECIBO_MOVIMIENTO_ENCAB` ya resuelve, y porque el patrón establecido en este mismo codebase
para variar por país es extender el procedure existente por precompilador (`PRJ_CHILE`,
`PRJ_TEPIC`, `PRJ_COLOMBIA`, `PRJ_VALLE_UNIDOS` ya conviven así en procedures hermanos), no
bifurcar en uno paralelo.

### Detalle: extender `CUOTAS_IMPUTADAS_MOV` (mismo parámetro que la cabecera)
Se evaluaron tres alternativas antes de esta, en este orden:

1. `RECIBO_CUOTAS_IMPUTADAS(COD_TALONARIO, NRO_COMPROBANTE, COD_PREIMPRESION)` -- descartada
   porque pide un parámetro distinto al de `CONS_RECIBO_MOVIMIENTO_ENCAB`, forzando al reporte a
   resolver `COD_TALONARIO`/`NRO_COMPROBANTE` por otro lado.
2. `LIST_DET_MOVIMIENTOS_FONDOS(COD_TALONARIO, NRO_COMPROBANTE)` -- el que la tarea original D-6034
   señala como punto de partida ("Especificaciones técnicas"). Se probó contra datos reales y su
   `DESCRIPCION` sale de `CUENTAS_FONDOS` (nombre de cuenta contable genérico, ej. `"PROVEEDORES"`),
   no el texto de detalle específico del cliente/concepto que muestra el mockup -- descartada por
   no producir el contenido esperado, más allá del parámetro.
3. **`CUOTAS_IMPUTADAS_MOV(COD_MOVIMIENTO_FONDO)`** -- variante de `CUOTAS_IMPUTADAS` (la función
   que usa el Delphi original, aunque con una firma de 4 parámetros que ya no existe en
   `jk3-DESARROLLO`) ya parametrizada por `COD_MOVIMIENTO_FONDO`, mismo parámetro que la cabecera.
   Ya arma renglones de cuotas/créditos (múltiples si corresponde, validado con un caso real de 3
   cuotas). Le faltaba cubrir movimientos sin cuotas/créditos (devolvía vacío) -- se le agregó un
   fallback a una única línea con `MOVIMIENTOS_FONDOS.CONCEPTO` + `TOTAL`, validado con 2 casos
   reales (`"ORDEN DE PAGO CC"`, `"FACTURA - 1563793"`). Sin consumidores previos -- sin riesgo de
   romper nada existente.

**Punto abierto real, no resuelto:** el texto exacto del mockup Delphi para un renglón simple es
`"0-0001-00074401 - Pago RODRIGUEZ AURORA"` (código + "Pago" + nombre del cliente). Ninguno de los
tres procedures investigados en `jk3-DESARROLLO` reproduce ese formato exacto -- ni
`LIST_DET_MOVIMIENTOS_FONDOS` (cuenta contable genérica) ni `MOVIMIENTOS_FONDOS.CONCEPTO` (texto
descriptivo pero de otro formato, ej. `"FACTURA - 1563793"`). Es posible que ese texto salga
específicamente de la función `CUOTAS_IMPUTADAS` de 4 parámetros que el propio Delphi invoca, que
no existe con esa firma en este codebase -- ver Risks. Queda pendiente confirmar con el
desarrollador si el texto de `MOVIMIENTOS_FONDOS.CONCEPTO` alcanza o si hay que seguir buscando el
origen real de ese formato (tarea 3.2 de `tasks.md`).

### Importe en letras: no hace falta ninguna función nueva
Se había propuesto crear `UTIL_NUM_A_LETRAS` (iteración anterior de este design) asumiendo que
JK3 no tenía conversión número-a-letras. Es incorrecto: `MONTO_IMPORTE_EN_LETRAS_Y_DEC` +
`PROC_CAPITALIZAR_TEXTO` ya la resuelven y ya las usa `CONS_RECIBO_MOVIMIENTO_ENCAB`. Solo falta
el envoltorio `"LPS ... ***"`, ya cubierto en la decisión de arriba.

### Propuesta/Parcela/Manzana/Localidad: copiadas de `PROC_REP_FACTURACION_ENCAB`
El mockup Delphi trae una línea "Propuesta: 104258 FID-C-03-004 FIDELIDAD" y una localidad de
cliente ("SAN PEDRO SULA COL. VILLA FLORENCIA") que no estaban cubiertas por la primera extensión
de `CONS_RECIBO_MOVIMIENTO_ENCAB`. `PROC_REP_FACTURACION_ENCAB` ya resuelve exactamente este dato
para facturas (`COMP_PROPUESTA`/`COMP_PARCELA`/`COMP_PARCELA_MANZANA`/`COMP_LOCALIDAD`), así que se
copió esa misma lógica (bajo `PRJ_HONDURAS`, igual criterio que el resto de las extensiones):

- `COMP_LOCALIDAD = COMPROBANTES.LOCALIDAD`, resuelto vía el mismo join por `COD_MOVIMIENTO_FONDO`
  que ya usa `DIRECCION_COBRO`.
- `COD_PROPUESTA` se resuelve con la misma prioridad que ya usa el procedure para `COD_CLIENTE`:
  preferir el de la `COMPROBANTES` vinculada, si no el propio `MOVIMIENTOS_FONDOS.COD_PROPUESTA`
  (agregado a la consulta principal).
- `COMP_PROPUESTA = PROPUESTA.LEGAJO`, `COMP_PARCELA = PARCELA.LEGAJO`,
  `COMP_PARCELA_MANZANA = MANZANA.NOMBRE` -- mismas consultas, sin adaptar nada.

Verificado contra la base (columnas presentes, sin error, `NULL` fuera de `PRJ_HONDURAS`) -- ver
`tasks.md` 1.8. Pendiente confirmar con un movimiento real que sí tenga propuesta asociada (la
comparación final contra `Recibo.pdf`, tarea 3.2).

### Encabezado de empresa: resuelto, sin acción pendiente
`CONS_RECIBO_MOVIMIENTO_ENCAB` ya trae el encabezado de empresa/sucursal desde `EMPRESAS`/
`SUCURSALES` (no hardcodeado), cumpliendo el criterio de aceptación original de la tarea D-6034
sin ningún trabajo adicional -- la preocupación de una iteración anterior de este design (que el
Delphi lo tiene hardcodeado) no aplica a la implementación JK3.

## Risks / Trade-offs

- [`CONS_RECIBO_MOVIMIENTO_ENCAB` ya tiene 4 consumidores reales] -> mitigado agregando solo
  columnas nuevas al final de `RETURNS`, sin tocar las existentes, y probando explícitamente
  (`tasks.md`) que los 4 reportes actuales no cambian de comportamiento fuera de `PRJ_HONDURAS`.
  Riesgo clasificado BAJO.
- [Resuelto] El reporte necesita un único parámetro (`COD_MOVIMIENTO_FONDO`) para ambos
  procedures -- `CONS_RECIBO_MOVIMIENTO_ENCAB` y `CUOTAS_IMPUTADAS_MOV` ya comparten esa misma
  firma, no hace falta resolver `COD_TALONARIO`/`NRO_COMPROBANTE` por separado.
- [`CUOTAS_IMPUTADAS_MOV` no tenía consumidores reales antes de este change -- su comportamiento
  con datos reales de Honduras no está probado en producción] -> mitigado con la verificación
  contra comprobantes reales ya hecha en `tasks.md` (1.6/2.3); falta la comparación visual final
  contra `Recibo.pdf` (3.2).
- [El texto del renglón simple de detalle no reproduce el formato exacto del mockup Delphi
  (`"0-0001-00074401 - Pago <cliente>"`)] -> ver Decisions, Detalle -- queda pendiente confirmar
  con el desarrollador si `MOVIMIENTOS_FONDOS.CONCEPTO` alcanza como aproximación aceptable.

## Open Questions

- ¿De dónde sale exactamente el código `"0-0001-00074401"` del mockup Delphi (código de cliente,
  de cuenta corriente, de un ítem de propuesta/parcela)? No se encontró en `jk3-DESARROLLO` ningún
  objeto que lo reproduzca. Si el desarrollador identifica la tabla/campo real de origen, este
  change necesitaría otra extensión a `CUOTAS_IMPUTADAS_MOV` (o al SP que corresponda) antes de
  poder cerrar la comparación final contra `Recibo.pdf`.
