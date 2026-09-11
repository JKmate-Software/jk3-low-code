## Context

Ver `proposal.md` - Why. Modelo de datos ya validado contra datos reales de la base de Tepic
(consultas `SELECT` durante la exploración de la tarea JKmate #5968):

- Cabecera del cobro: `MOVIMIENTOS_FONDOS` (fecha, cliente, comprobante, total).
- Cuotas de mantenimiento canceladas por ese cobro: `CUOTAS_PERIODICAS` (join por
  `COD_MOVIMIENTO_FONDO`) — ahí vive `DESCUENTO` (= Bonificación del Excel).
- Contrato de mantenimiento: `CONFIG_CUOTAS_PERIODICAS` (join por `COD_CONFIGURACION` de
  `CUOTAS_PERIODICAS`) — tiene `COD_SUCURSAL` y `COD_MEDIO_COBRO` directos. La sucursal/zona/
  cobrador cuelgan del **contrato**, no de la transacción de pago puntual (confirmado:
  `COMPROBANTES.COD_MEDIO_COBRO` da `NULL` en pagos reales de mantenimiento).
- Zona y cobrador: `CONFIG_CUOTAS_PERIODICAS.COD_MEDIO_COBRO` → `MEDIOS_COBROS.COD_ZONA_COBRANZA`
  → `ZONA_COBRANZA.DESCRIPCION` (Zona/Ruta) y `ZONA_COBRANZA.COD_COBRADOR` → `COBRADORES.NOMBRE`.
  **No usar** `MEDIOS_COBROS.COD_COBRADOR_ASIGNADO` (viene `NULL` en los casos reales revisados).
- `CONS_TODOS_DEUDAS_FECHA` es la referencia de estructura/lógica de joins para el SP nuevo (mismo
  circuito de datos de cuotas/contrato/zona/cobrador), pero devuelve el universo opuesto (deuda
  pendiente, no cobros realizados) y **no se modifica** -- el SP nuevo es independiente.
- Precedente de circuito de datos (grano distinto, no reutilizable tal cual): reporte
  `reporteReciboDeCobroTepic`, sobre `CONS_RECIBO_MOVIMIENTO_ENCAB`/`CONS_RECIBO_MOVIMIENTO_COBROS`,
  imprime el recibo de UN movimiento puntual (no un listado por período/sucursal/cobrador).
- El formulario `abm/cobranza_mantenimiento` (`JK3-ADA/Forms/111741702-cobranza_mantenimiento/`) ya
  está montado en esta instancia y es donde se agregan los controles de filtro y el botón.

## Goals / Non-Goals

**Goals:**
- Un único SP de consulta parametrizado que devuelva el dataset unificado (ver spec
  `cobranza_mantenimiento/listado-cobros-mantenimiento`), basado en la estructura/lógica de
  `CONS_TODOS_DEUDAS_FECHA` sin modificarlo.
- Controles de filtro (Periodo obligatorio, Sucursal opcional, Cobrador opcional) y un botón nuevo
  en `abm/cobranza_mantenimiento` que dispare la generación del reporte.

**Non-Goals:**
- Modificar `CONS_TODOS_DEUDAS_FECHA` o cualquier reporte de deuda pendiente existente -- se usa
  únicamente como referencia de lectura para el SP nuevo.
- **Crear el Reporte Web (`reporteCobranzaMantenimientoTepic`) y su webservice**: quedan a cargo del
  desarrollador, manualmente, por fuera de este change. Este change entrega el SP (dato) y la UI de
  disparo (formulario); la pieza de presentación/Stimulsoft y el webservice que la alimenta no se
  crean acá.
- Definir un mecanismo de precompilador multi-cliente (`PRJ_TEPIC`) del lado del SP: a diferencia
  de `reporteReciboDeCobroTepic`, este SP nace ya acotado a un reporte Tepic-específico, sin
  necesidad de proxy `TABLA_PRECOMPILADORES` (ver Decisión de naming).

## Decisions

### Nombre del SP: `PROC_LIST_COBROS_MANTENIMIENTO`
La tarea sugería `CONS_COBRANZA_MANTENIMIENTO_X_FECHA`, pero excede el límite de 31 caracteres de
identificador de Firebird 3 (35 caracteres). Según `firebird-conventions`, el prefijo correcto para
un SP de listado/búsqueda es `PROC_LIST_` (no `CONS_`, que es un patrón legado presente en SPs ya
existentes como `CONS_RECIBO_MOVIMIENTO_ENCAB`/`CONS_TODOS_DEUDAS_FECHA` pero no la convención
vigente). `PROC_LIST_COBROS_MANTENIMIENTO` tiene 30 caracteres, respeta el prefijo vigente y no
lleva sufijo de cliente porque el alcance Tepic-específico ya lo da el formulario/reporte que lo
consume (mismo patrón que el precedente: los SPs de `reporteReciboDeCobroTepic` tampoco llevan
"TEPIC" en el nombre).

**Corrección tras inspeccionar el DDL real** (`CONS_TODOS_DEUDAS_FECHA` y el precedente más cercano
`PROC_LIST_COBRANZAS_CLIENTES`, ambos SPs de listado/reporte reales de esta base): ninguno de los
dos usa prefijo `P_` en sus parámetros, ni el contrato `RESULTADO`/`MENSAJE_ERROR` -- ese contrato
en la práctica se reserva para SPs de acción (alta/baja/modificación), no para los de listado
ejecutados como tabla (`FOR SELECT ... SUSPEND`). Se prioriza el precedente real de esta misma
familia de SPs sobre la regla genérica de `firebird-conventions`:

Parámetros (sin prefijo `P_`, siguiendo el estilo real de `CONS_TODOS_DEUDAS_FECHA`/
`PROC_LIST_COBRANZAS_CLIENTES`): `FECHA_DESDE DATE`, `FECHA_HASTA DATE`, `FILTRO_SUCURSAL INTEGER`
(opcional/NULL), `FILTRO_COBRADOR INTEGER` (opcional/NULL). Sin columnas `RESULTADO`/
`MENSAJE_ERROR` en el `RETURNS`.

Su estructura (`FOR SELECT` externo sobre `CONFIG_CUOTAS_PERIODICAS` con filtros opcionales
`(:PARAM IS NULL OR COLUMNA = :PARAM)`, `FOR SELECT` interno anidado por cuotas, `SUSPEND` por
fila) se basa en `CONS_TODOS_DEUDAS_FECHA`, adaptando el filtro de fecha/estado para traer cobros
ya realizados en vez de deuda pendiente. `CONS_TODOS_DEUDAS_FECHA` se usa solo como referencia de
lectura, no se toca.

Resolución de Cobrador: `PROC_LIST_COBRANZAS_CLIENTES` (precedente real de esta misma base) resuelve
el cobrador con `COALESCE(MC.COD_COBRADOR_ASIGNADO, ZC.COD_COBRADOR)`, no solo `ZC.COD_COBRADOR`
como se había asumido en la exploración original de la tarea. Ambas fuentes son compatibles: en los
datos reales de Tepic revisados, `MEDIOS_COBROS.COD_COBRADOR_ASIGNADO` da `NULL`, así que el
`COALESCE` cae igual en `ZONA_COBRANZA.COD_COBRADOR` -- se adopta el `COALESCE` por ser más robusto
y consistente con el resto de la base (cubre también el caso, fuera de Tepic, donde
`COD_COBRADOR_ASIGNADO` sí esté poblado).

### Encabezado del reporte y formato de importes (revisión de feedback del desarrollador)
El `RETURNS` de `PROC_LIST_COBROS_MANTENIMIENTO` se amplía con:

- `PERIODO VARCHAR(50)`, `SUCURSAL VARCHAR(100)`, `COBRADOR VARCHAR(50)`: valores de encabezado
  para el reporte, calculados una vez al principio del SP (no dependen de la fila) y repetidos en
  cada `SUSPEND` -- es el patrón habitual en SPs de reporte de esta base para que el motor
  Stimulsoft pueda tomarlos de cualquier fila para la banda de encabezado. `PERIODO` se arma
  formateando `FECHA_DESDE`/`FECHA_HASTA` (mismo mecanismo `FORMATO_FECHA_COMP` visto en
  `CONS_RECIBO_MOVIMIENTO_ENCAB`). `SUCURSAL` sale de `SUCURSALES.NOMBRE` cuando
  `FILTRO_SUCURSAL` no es `NULL`, o un texto fijo ("Todas") cuando sí lo es. `COBRADOR` sale de
  `COBRADORES.NOMBRE` cuando `FILTRO_COBRADOR` no es `NULL`, o "Todos" en caso contrario.
- `IMPORTE_FMT VARCHAR(50)`, `DESCUENTO_FMT VARCHAR(50)`, `TOTAL_FMT VARCHAR(50)`: versión
  formateada según el país de la instancia de Importe/Descuento/Total, usando
  `FORMATO_IMPORTES_CON_SEP` -- mismo mecanismo que `CONS_RECIBO_MOVIMIENTO_ENCAB` usa para
  `MOVI_TOTAL_FMT`/`MOVI_NETO_FMT`/`MOVI_IVA_FMT` (separador decimal/miles y prefijo según
  precompilador activo).

**Ajuste posterior (pedido del desarrollador):** `IMPORTE`/`DESCUENTO`/`TOTAL` numéricos se sacan
del `RETURNS` -- pasan a ser variables `DECLARE VARIABLE` internas del SP (siguen existiendo para
calcular `TOTAL = IMPORTE - DESCUENTO` y para la totalización de abajo), pero ya no son columnas de
salida. Solo se exponen `IMPORTE_FMT`/`DESCUENTO_FMT`/`TOTAL_FMT`.

Se agregan además 3 columnas de encabezado/totalización -- mismo patrón que
`PERIODO`/`SUCURSAL`/`COBRADOR` (calculadas una vez, repetidas en cada `SUSPEND`):
`TOTALIZADO_IMPORTE_FMT VARCHAR(50)`, `TOTALIZADO_DESCUENTO_FMT VARCHAR(50)`,
`TOTALIZADO_TOTAL_FMT VARCHAR(50)`. Se calculan con una consulta `SELECT SUM(...)` agregada, hecha
una sola vez antes del `FOR` externo, sobre el mismo join y los mismos filtros que el listado
principal (`CUOTAS_PERIODICAS` + `MOVIMIENTOS_FONDOS` + `CONFIG_CUOTAS_PERIODICAS` +
`MEDIOS_COBROS` + `ZONA_COBRANZA`, con `FECHA_DESDE`/`FECHA_HASTA`/`FILTRO_SUCURSAL`/
`FILTRO_COBRADOR` y las mismas condiciones de `ANULADO`/`COD_MOVIMIENTO_FONDO`), envueltos en
`COALESCE(SUM(...), 0)` para el caso sin filas, y formateados con el mismo
`FORMATO_IMPORTES_CON_SEP` que las columnas por fila. Prefijo `TOTALIZADO_` elegido para no
confundirse con el `TOTAL_FMT` por fila (Importe − Descuento de esa fila puntual).

**Limitación conocida:** si el filtro no devuelve ninguna fila, el SP no emite ningún `SUSPEND` --
tampoco para los campos de encabezado/totalización, que dependen de existir al menos una fila. Es
la misma limitación que ya tenía el patrón de encabezado `PERIODO`/`SUCURSAL`/`COBRADOR`; el
reporte debe manejar el caso de grilla vacía en su propio diseño (Stimulsoft), no es una regresión
de este ajuste.

### Resolución de los 3 puntos abiertos (respuesta del cliente de Tepic)
El cliente respondió los 3 puntos que habían quedado sin fuente confirmada:

1. **No. Propuesta**: el cliente confirmó que quiere el número de propuesta "tal cual se maneja en
   JakeMate" (sin el prefijo alfanumérico del sistema anterior) -- es exactamente `PROPUESTA.LEGAJO`,
   ya devuelto por el SP. Sin cambios de código.
2. **Folio Manual**: el cliente confirmó que es el mismo comprobante con el que se cobró el
   mantenimiento (ej. `A-O002-00008682`), y que agregarlo como columna aparte duplicaría el campo
   Comprobante (`NRO_COMPROBANTE`, ya devuelto por el SP desde `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE`,
   que ya incluye ese mismo formato completo talonario-serie-número). Se omite por redundante. Sin
   cambios de código.
3. **Gestión Cobrador**: el cliente confirmó que es SI/NO según si el cliente tiene un seguimiento
   capturado en el formulario de telecobranza -- identificado como la tabla `DATOS_CAMPANIAS`
   (`COD_CONFIGURACION` + `GESTIONADO`). Se agrega un `ALTER PROCEDURE` sobre
   `PROC_LIST_COBROS_MANTENIMIENTO` (ya aplicado) para sumar la salida `GESTION_COBRADOR
   VARCHAR(2)`: `'SI'` si existe una fila en `DATOS_CAMPANIAS` para ese `COD_CONFIGURACION` con
   `GESTIONADO = 1`, `'NO'` en caso contrario. `DATOS_CAMPANIAS` está vacía en DESARROLLO al momento
   de escribir esto (0 filas) -- el join es correcto igual (siempre da `'NO'` hasta que se cargue
   una campaña real), no es evidencia de un join mal armado.

### Origen de datos de los combos Sucursal/Cobrador: `PROC_GET_SUCURSALES`/`PROC_GET_COBRADORES`
Los controles `FLTR_COBRANZA_MTTO_SUCURSAL`/`FLTR_COBRANZA_MTTO_COBRADOR` (`SELECT AJAX`) pasan a
consumir los procedures catálogo ya existentes en la base -- `PROC_GET_SUCURSALES` (`RETURNS
DESCRIPCION, CODIGO`) y `PROC_GET_COBRADORES` (`RETURNS COD_COBRADOR, NOMBRE`, entre otras) -- en
vez del `DATASET` SQL ad-hoc con fila sintética `(Todas)`/`(Todos)` documentado antes. Mapeo:
`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` = `CODIGO`/`DESCRIPCION` para Sucursal, `COD_COBRADOR`/
`NOMBRE` para Cobrador.

Ninguno de los dos procedures trae una fila en blanco -- cuando el usuario no selecciona nada en el
`SELECT AJAX`, el valor que se envía es `NULL` genuino (no una opción con clave `NULL` como en el
`DATASET` ad-hoc anterior). No hace falta ya la fila sintética `(Todas)`/`(Todos)`: el requirement
"Filtro opcional por Sucursal y Cobrador" (escenario "Sin filtros opcionales") ya exige que
`PROC_LIST_COBROS_MANTENIMIENTO` trate `FILTRO_SUCURSAL`/`FILTRO_COBRADOR = NULL` como "sin
filtrar" -- comportamiento que el `WHERE` del SP ya implementa
(`(:FILTRO_SUCURSAL IS NULL OR ...)`) desde la primera versión, sin necesidad de ningún cambio en
el procedure.

### Nombre del futuro Reporte: `reporteCobranzaMantenimientoTepic` (referencia, no se crea acá)
Nombre sugerido para cuando el desarrollador cree el Reporte Web manualmente, siguiendo el patrón
del precedente `reporteReciboDeCobroTepic` (prefijo `reporte` + descripción en PascalCase + sufijo
`Tepic`), en ausencia de una convención de naming de Reportes más específica documentada en
`jk3-javascript-conventions`. Es solo una referencia para mantener consistencia -- la creación en sí
queda fuera de este change.

### Formulario: controles de filtro + botón en `abm/cobranza_mantenimiento`
Se agregan al formulario ya montado (`111741702-cobranza_mantenimiento`) en vez de crear un
formulario nuevo, porque el pedido del desarrollador ya identifica ese formulario como el lugar
correcto para disparar el reporte -- no hay ambigüedad de reutilizar vs. crear (ver
`skills/readme.md`/`dependencias/dependencias.json` del formulario antes de nombrar los controles,
para no colisionar con un control ya existente de nombre similar).

### Dataset unificado en vez de dos bloques (como el Excel)
El Excel de origen trae dos bloques casi idénticos ("COBROS DE DOMICILIO" / "COBROS POR OTRAS
FORMAS DE PAGO"). Se unifican en un solo dataset con un campo indicador de medio de cobro, en vez
de mantener dos tablas separadas, porque ambos bloques comparten el mismo modelo de datos
subyacente (mismo join, mismas columnas) y la única diferencia real es el origen del medio de
cobro — replicar dos bloques solo agregaría redundancia sin beneficio para el filtro por
Sucursal/Cobrador, que aplica igual a ambos.

## Risks / Trade-offs

- **`DATOS_CAMPANIAS` vacía en DESARROLLO** → Mitigación: no se puede probar con datos reales que
  `GESTION_COBRADOR` devuelva `'SI'` en algún caso hasta que exista una campaña cargada; el join en
  sí es correcto (confirmado por estructura de la tabla y por el cliente), y el caso `'NO'` sí se
  puede probar (es el único dato disponible hoy).
- **Botón del formulario sin Reporte/webservice todavía creados** → Mitigación: el evento del botón
  puede crearse apuntando al nombre de reporte acordado (`reporteCobranzaMantenimientoTepic`) aunque
  éste no exista todavía; hasta que el desarrollador lo cree manualmente, el botón no funcionará en
  runtime -- se documenta como dependencia pendiente en `tasks.md`, no como bug de este change.
- **Cambio de nombre de SP respecto a lo sugerido en la tarea** (`PROC_LIST_COBROS_MANTENIMIENTO`
  vs. `CONS_COBRANZA_MANTENIMIENTO_X_FECHA`) → Mitigación: documentado arriba con la razón concreta
  (límite de 31 caracteres); si el desarrollador prefiere mantener el patrón legado `CONS_` por
  consistencia con los otros SPs Tepic-específicos, es un ajuste de nombre sin impacto en specs ni
  en tasks.

## Open Questions

(ninguna -- los 3 campos que estaban pendientes ya fueron resueltos por el cliente de Tepic, y la
creación manual del reporte/webservice ya está acordada con el desarrollador)
