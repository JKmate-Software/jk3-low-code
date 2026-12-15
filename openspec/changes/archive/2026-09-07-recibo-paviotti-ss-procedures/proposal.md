**Tarea JKmate:** #5887 -- Ajustar procedures SQL para completar datos del reporte Recibo Cupon Paviotti (Servicios Sociales)

## Why

El reporte Delphi `ReporteReciboPaviottiSS.pas` arma el cupón de cobranza de Servicios Sociales
Paviotti con 6 queries SQL embebidas directamente en el código del reporte. Para poder migrar ese
reporte a JK3 hace falta primero exponer esos mismos datos vía stored procedures, ya que hoy los
6 procedures `CONS_RECIBO_MOVIMIENTO_*` existentes cubren el circuito de parcelas/cementerio
(`PROPUESTA`/`CREDITOS`) pero no el de Servicios Sociales (`CONFIG_CUOTAS_PERIODICAS`) que usa
Paviotti (610 de 89.576 filas de `CONFIG_CUOTAS_PERIODICAS` usan este circuito).

## What Changes

- Agregar el campo `COD_CONFIGURACION` a `CONS_RECIBO_MOVIMIENTO_ENCAB` (join a `CUOTAS_PERIODICAS`
  por `COD_MOVIMIENTO_FONDO`), para que sirva como "Contrato" y como parámetro de entrada de los 3
  procedures nuevos.
- Agregar el campo `DIRECCION_COBRO` a `CONS_RECIBO_MOVIMIENTO_ENCAB` (campo "Dir." del cupón):
  `LUGAR_COBRO_SEGUN_MEDIO(PC.COD_MEDIO_COBRO).DETALLE`, con fallback a `PC.DIRECCION` y luego al
  domicilio del cliente, concatenado con el nombre del nivel socioeconómico -- misma lógica que
  arma hoy `ReporteReciboPaviottiSS.pas`. Identificado al leer el `.pas`/`.dfm` real; no estaba en
  el alcance original porque no se había identificado su origen.
- Agregar los campos `DET_FECHA_PERIODO` y `DET_FECHA_PERIODO_FMT` (formato `MM/AAAA`) a
  `CONS_RECIBO_MOVIMIENTO_COBROS`, tomados de `CUOTAS_PERIODICAS.FECHA_CUOTA`.
- Crear `CONS_RECIBO_MOV_INTEGRANTES` (parámetro `COD_CONFIGURACION`): integrantes activos
  (`FECHA_SALIDA IS NULL`), ordenados por `ORDEN`.
- Crear `CONS_RECIBO_MOV_SERVICIOS` (parámetro `COD_CONFIGURACION`): servicios adicionales
  agrupados por grupo de plan (`GRUPO_PLANES_SERV_SOCIALES`), descripción
  `CODIGO_GRUPO_DESCRIPCION` (del grupo, no del plan).
- Crear `CONS_RECIBO_MOV_PLAN_COBRADOR` (parámetro `COD_CONFIGURACION`): una fila con Plan, y
  Cobrador/Zona como un único string formateado (`LPAD(legajo,3,'0')`), igual que el Delphi
  original.
- Los 3 procedures nuevos se nombran `CONS_RECIBO_MOV_*` en vez de `CONS_RECIBO_MOVIMIENTO_*_SS`
  por el límite de 31 caracteres de identificador en Firebird 3 (el nombre original lo excedía y
  falló al ejecutar).
- Fuera de alcance: el armado del reporte/formulario JK3 en sí (layout, webservices, browsers) --
  esta tarea es solo de los procedures SQL. `CONS_RECIBO_MOVIMIENTO_CONTR`, `DOC` y `GRAL` no se
  tocan. La lógica de fallback "sin integrantes -> mostrar Titular" queda para la capa de
  reporte/JS futura.

## Capabilities

### New Capabilities

- `recibo_cupon_paviotti_ss/datos-cupon-cobranza`: datos de cupón de cobranza de Servicios Sociales
  Paviotti (contrato, período de cuota, integrantes, servicios adicionales, plan/cobrador/zona)
  expuestos vía stored procedures, como paso previo a migrar el reporte Delphi
  `ReporteReciboPaviottiSS.pas` a JK3. No existe todavía un formulario/reporte JK3 para este cupón
  (la migración de UI queda fuera de esta tarea) -- por eso el capability-path usa el nombre del
  futuro reporte (`recibo_cupon_paviotti_ss`) en vez del de un formulario existente, siguiendo el
  mismo esquema `<contenedor_snake_case>/<capability-kebab-case>`. Esta capability agrupa las 5
  modificaciones/creaciones de procedures porque comparten el mismo parámetro de entrada
  (`COD_CONFIGURACION`) y alimentan un único cupón.

### Modified Capabilities

_(ninguna: `CONS_RECIBO_MOVIMIENTO_ENCAB` y `CONS_RECIBO_MOVIMIENTO_COBROS` ya existen en la base
pero no tienen spec previo en `openspec/specs/`, por lo que su comportamiento ampliado se documenta
como parte de la capability nueva de arriba, no como delta de un spec existente.)_

## Impact

- **Código/objetos afectados** (todos objetos de base de datos, sin formulario JK3 asociado
  todavía):
  - Modificar: SP `CONS_RECIBO_MOVIMIENTO_ENCAB` (agrega `COD_CONFIGURACION` y `DIRECCION_COBRO`),
    SP `CONS_RECIBO_MOVIMIENTO_COBROS`.
  - Crear: SP `CONS_RECIBO_MOV_INTEGRANTES`, SP `CONS_RECIBO_MOV_SERVICIOS`, SP
    `CONS_RECIBO_MOV_PLAN_COBRADOR`.
- **Tools MCP para el cambio estructural**: ninguna -- son procedures Firebird, no hay controles ni
  eventos JK3 involucrados en esta tarea.
- **Cambios de BD**: sí. Los 5 scripts (2 `ALTER PROCEDURE`, 3 `CREATE PROCEDURE`) se escriben en
  `db-scripts/` como pendientes de confirmación del desarrollador (ver tasks.md) -- ningún DDL se
  ejecuta directo contra la base. Como el change no está ligado a un formulario JK3 existente, la
  ubicación exacta dentro de `db-scripts/` queda pendiente de definir con el desarrollador (ver
  tasks.md).
- **Dependencias nuevas en `dependencias.json`**: ninguna -- no hay formulario JK3 en esta tarea
  que las declare.
- **Consumidores existentes** (`JKMT_DONDE_SE_USA`, riesgo BAJO en todos -- ambos cambios agregan
  un campo de salida nuevo, ninguno quita/renombra/cambia tipo de algo existente):
  - `CONS_RECIBO_MOVIMIENTO_ENCAB` (riesgo BAJO): usado por los reportes `reporteFacturaHonduras`,
    `reporteReciboCaja`, `reporteReciboCaja_SepeliosCielo` y `reporteReciboDeCobroTepic`.
  - `CONS_RECIBO_MOVIMIENTO_COBROS` (riesgo BAJO), vía webservice `wsConsReciboMovimientoCobros`:
    usado por `reporteFacturaHonduras`, `reporteReciboCaja`, `reporteReciboCajaChile`,
    `reporteReciboCajaParquesChile`, `reporteReciboCajaTalisman`, `reporteReciboCajaTicket`,
    `reporteReciboCaja_SepeliosCielo`, `reporteReciboCaja_mex` y `reporteReciboDeCobroTepic`.
    `reporteReciboCajaTicket` es el mismo reporte citado como diseño de referencia en la tarea
    original (`reporteReciboCajaTicket.json`).
