## Context

Ver `proposal.md` - Why. `CONS_RECIBO_MOVIMIENTO_ENCAB` y `CONS_RECIBO_MOVIMIENTO_COBROS` son
procedures compartidos por varios reportes de recibo/factura de distintos clientes (ver Impact en
`proposal.md`, relevado con `JKMT_DONDE_SE_USA`), no exclusivos de Paviotti. Los 3 procedures
nuevos (`_SS`) son específicos del circuito de Servicios Sociales y no tienen consumidores previos.
No existe todavía un formulario/reporte JK3 para el cupón Paviotti -- el reporte sigue siendo
Delphi (`ReporteReciboPaviottiSS.pas`) durante esta tarea.

## Goals / Non-Goals

**Goals:**
- Que los 2 procedures compartidos sigan devolviendo exactamente las mismas filas/columnas que
  hoy para sus consumidores actuales, sumando solo columnas nuevas.
- Que los 3 procedures nuevos devuelvan datos verificables 1:1 contra el cupón real de referencia
  (`X-0025-00001526`, contrato 91027) citado en los criterios de aceptación.

**Non-Goals:**
- No se diseña el formulario/reporte JK3 del cupón Paviotti (ver "Fuera de alcance" en
  `proposal.md`) -- este design.md cubre solo los 5 procedures.
- No se resuelve la lógica de fallback "sin integrantes -> mostrar Titular" -- queda para la capa
  de reporte/JS futura.

## Decisions

**Capability-path sin formulario (`recibo_cupon_paviotti_ss/...` en vez de
`<formulario>/...`).** La convención del repo anida el capability-path bajo el formulario
(`<formulario_snake_case>/<capability-kebab-case>`), pero esta tarea no crea ni toca ningún
formulario JK3 todavía -- es preparación de datos previa a una migración de reporte futura. Se usó
el nombre del futuro reporte (`recibo_cupon_paviotti_ss`) como contenedor, siguiendo la misma
forma de path. Alternativa descartada: capability-path plano sin contenedor (ej.
`datos-cupon-cobranza` a secas) -- se descartó porque rompe la convención de anidamiento del repo
sin necesidad, y un nombre de contenedor ligado al futuro reporte deja más rastro útil que uno
genérico.

**`CONS_RECIBO_MOVIMIENTO_ENCAB`/`COBROS` se extienden en vez de crear versiones `_SS`.** Se
evaluó crear versiones paralelas específicas de Servicios Sociales (como sí se hace con
`CONS_RECIBO_MOV_INTEGRANTES`/`SERVICIOS`/`PLAN_COBRADOR`, que no tienen equivalente previo) para
evitar tocar procedures con consumidores existentes. Se descartó: el dato agregado en ambos casos
(`COD_CONFIGURACION`, `DIRECCION_COBRO`, `DET_FECHA_PERIODO*`) es válido y útil para cualquier
consumidor futuro del circuito de parcelas también (no es exclusivo de Servicios Sociales), y
`JKMT_DONDE_SE_USA` mostró que el cambio es de riesgo BAJO (agrega columnas, no quita/renombra/
cambia tipo nada existente) en los 4 y 9 consumidores respectivamente -- crear un duplicado solo
agregaría procedures de más para mantener sin necesidad real.

**Formato de período como columna separada (`DET_FECHA_PERIODO_FMT`) en vez de formatear en el
reporte.** Se agrega ya formateado (`MM/AAAA`) además del valor crudo (`DET_FECHA_PERIODO`) porque
el reporte Delphi original arma ese formato en el `.pas`, y exponerlo ya resuelto en el procedure
evita reimplementar la misma lógica de formato en cada consumidor futuro (JS de reporte JK3 u
otro).

**`DIRECCION_COBRO` se agrega a `CONS_RECIBO_MOVIMIENTO_ENCAB`, no a un procedure nuevo.**
Leyendo `ReporteReciboPaviottiSS.pas` se identificó el origen exacto del campo "Dir." del cupón
(no estaba identificado cuando se escribió la primera versión de este change, que lo dejaba fuera
de alcance): `LUGAR_COBRO_SEGUN_MEDIO(PC.COD_MEDIO_COBRO).DETALLE`, con fallback a `PC.DIRECCION` y
luego al domicilio del cliente, concatenado con `NIVELES_SOCIOECONOMICOS.NOMBRE`. `PC` es la fila
de `COMPROBANTES` asociada al movimiento -- `COMPROBANTES` tiene `COD_MOVIMIENTO_FONDO` propio, así
que se resuelve con el mismo parámetro de entrada que ya recibe `ENCAB`
(`COD_MOVIMIENTO_FONDO`), sin necesitar `COD_CONFIGURACION` ni un procedure nuevo. Se usa
`SELECT FIRST 1` sobre `LUGAR_COBRO_SEGUN_MEDIO` porque su último bloque (rama "domicilio") no
tiene `EXIT` después del `SUSPEND` como sí tienen las ramas anteriores (banco/convenio/tarjeta) --
en teoría podría emitir más de una fila si `MEDIOS_COBROS_DOMICILIOS` tuviera más de un domicilio
para el mismo medio de cobro; `FIRST 1` evita que eso duplique la fila de `ENCAB` (que siempre
devuelve una sola fila).

**Los 3 procedures nuevos se renombran a `CONS_RECIBO_MOV_*`.** Firebird 3 limita los
identificadores a 31 caracteres; `CONS_RECIBO_MOVIMIENTO_INTEGRANTES_SS` (37) y
`CONS_RECIBO_MOVIMIENTO_PLAN_COBRADOR_SS` (40) lo excedían y fallaron al ejecutar el `CREATE
PROCEDURE`. Se acorta el segmento común `MOVIMIENTO` a `MOV` en los 3, manteniendo el prefijo de
familia (`CONS_RECIBO_MOV_`) para que sea reconocible como parte del mismo grupo que
`CONS_RECIBO_MOVIMIENTO_ENCAB`/`COBROS`/etc. `CONS_RECIBO_MOVIMIENTO_ENCAB` y
`CONS_RECIBO_MOVIMIENTO_COBROS` no se renombran -- son procedures existentes, solo se modifican.

## Risks / Trade-offs

- [Modificar `CONS_RECIBO_MOVIMIENTO_ENCAB`/`COBROS` podría romper alguno de sus 4/9 consumidores
  actuales si el join agregado (`CUOTAS_PERIODICAS`) duplica filas para movimientos que no son de
  cuota periódica] → El join a `CUOTAS_PERIODICAS` debe ser `LEFT JOIN` por
  `COD_MOVIMIENTO_FONDO`, nunca `INNER JOIN`, y el criterio de aceptación de "`COD_CONFIGURACION`
  NULL si no hay cuotas asociadas" (ver spec) es también una verificación de que no se duplican
  filas. Antes de dar la tarea por terminada, probar contra al menos un movimiento de cada uno de
  los 4 reportes que usan `ENCAB` (no solo Paviotti) para confirmar que no cambia la cantidad de
  filas devueltas.
- [No hay formulario JK3 asociado, por lo que no está definido en qué carpeta de `db-scripts/` va
  el script SQL] → Documentado como pendiente de definir con el desarrollador en `tasks.md`
  (mismo criterio que da `db-scripts/README.md` para el caso de un change sin formulario claro).

## Migration Plan

Los 5 procedures se escriben como scripts SQL en `db-scripts/` (ver tasks.md) y quedan pendientes
de confirmación explícita del desarrollador antes de ejecutarse -- no hay ejecución automática.
Orden sugerido de aplicación (no hay dependencias funcionales entre ellos, pero conviene probar de
a uno): primero los 2 `ALTER PROCEDURE` (`ENCAB`, `COBROS`) contra los 4/9 consumidores existentes,
después los 3 `CREATE PROCEDURE` nuevos (`INTEGRANTES_SS`, `SERVICIOS_SS`, `PLAN_COBRADOR_SS`),
validando cada uno contra el cupón de referencia (`COD_CONFIGURACION = 91027`) antes de pasar al
siguiente. No aplica rollback más allá de un `ALTER PROCEDURE`/`DROP PROCEDURE` manual, dado que
ningún procedure de este change es consumido todavía por un formulario JK3 en producción.

## Open Questions

- Ubicación exacta del script dentro de `db-scripts/` (no hay formulario asociado) -- a definir
  con el desarrollador antes de aplicar el change (ver tasks.md).
