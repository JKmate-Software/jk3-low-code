**Tarea JKmate:** #6568 -- Redondear montos pesificados (ROUND) para PRJ_VALLE_UNIDOS y PRJ_IVAN_MARTINEZ

## Why

El change `fl-pesificar-articulos-sepelio-uf` (archivado) agregó pesificación de artículos de
servicios de sepelio por cotización de moneda (UF), pero ninguno de los 9 puntos que calculan un monto
cotizado redondea el resultado según ningún criterio de negocio: el único redondeo que termina
aplicándose hoy es el del tipo de columna destino (`NUMERIC(18,3)` fijo), no uno pensado para la moneda
o el proyecto. Para los clientes `PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ` el monto pesificado necesita
redondearse (`ROUND`) antes de guardarse.

Se evaluó centralizar el `ROUND` en `PROC_COTIZAR_MONEDA` (procedure compartido que resuelve 6 de esos
9 puntos), pero se descartó: `PROC_COTIZAR_MONEDA` también lo invocan `PROC_BAJA_CONTRATOS_JK3`,
`PROC_SET_SEMI_NC_FACTURA_JK3` y `PROC_UPD_SEMI_NC_FACTURA_JK3` -ninguno relacionado con la
pesificación de artículos de sepelio (baja de contratos, notas de crédito)-, y agregar el `ROUND` ahí
afectaría esos 3 flujos sin relevamiento ni necesidad. `PROC_BAJA_CONTRATOS_JK3` además ya tiene su
propia lógica puntual de redondeo condicionada por `TABLA_PRECOMPILADORES` (`PRJ_VALLE_UNIDOS`, sin
`PRJ_IVAN_MARTINEZ`) para su propio caso de uso -confirma el nombre real del precompilador y el patrón
ya usado en el código existente. Este change replica ese mismo patrón puntual (no centralizado) en los
9 procedures de la pesificación de artículos de sepelio, sin tocar `PROC_COTIZAR_MONEDA` ni ningún otro
consumidor existente.

## What Changes

- Los 9 procedures tocados por `fl-pesificar-articulos-sepelio-uf` agregan, inmediatamente después de
  resolver el monto pesificado/recotizado, un `IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES WHERE
  PRECOMPILADOR IN ('PRJ_VALLE_UNIDOS', 'PRJ_IVAN_MARTINEZ'))) THEN <monto> = ROUND(<monto>);` (mismo
  patrón ya usado en `PROC_BAJA_CONTRATOS_JK3`, sin relación con este change):
  `PROC_SET_ART_LLAMADA`, `PROC_INSERT_CALL_CEN_ART`, `PROC_REEMPLAZAR_ART_CALL_CEN`,
  `PROC_INGRESO_ARTS_SERVICIO_SEP`, `PROC_INSERT_ART_SSEP_X_PLA_MOD2`, `PROC_REEMPLAZAR_ART_SERV_SEP`,
  `PROC_TRASL_VALOR_ART_LLAMADA`, `PROC_TRASL_VALOR_ART_SEP`, `PROC_RECOTIZAR_ART_COBERTURA`.
- `PROC_COTIZAR_MONEDA` **no se modifica**: se descartó centralizar ahí para no afectar a
  `PROC_BAJA_CONTRATOS_JK3`, `PROC_SET_SEMI_NC_FACTURA_JK3` y `PROC_UPD_SEMI_NC_FACTURA_JK3`, que
  también lo invocan para casos no relacionados con la pesificación de artículos (ver Why).
- `PROC_TRASL_VALOR_ART_LLAMADA`, `PROC_TRASL_VALOR_ART_SEP` y `PROC_RECOTIZAR_ART_COBERTURA`
  mantienen su cálculo manual actual (`DATOS_MONEDA` + multiplicación inline, sin invocar
  `PROC_COTIZAR_MONEDA`); solo se les agrega el `ROUND` condicionado.
- Sin cambios de firma en ninguno de los 9 procedures, sin parámetros nuevos, sin tocar JS de ningún
  formulario.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `llamada_art/pesificacion-moneda-articulo-llamada`: el monto pesificado al cargar/ajustar/trasladar
  un artículo de llamada queda redondeado para `PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ`.
- `funeraria_art/pesificacion-moneda-articulo-servicio-sepelio`: mismo comportamiento para artículos
  de servicio de sepelio confirmado (alta y traslado).
- `facturacion_serv_sepelio/recotizacion-moneda-al-facturar`: la recotización al facturar también
  queda redondeada para esos dos proyectos.

## Impact

**Código/formularios afectados** (rutas completas, checkout por desarrollador — confirmar si ya están
tomados en esta instancia antes de editar):
- `JK3-ADA/Forms/100384996-llamada_art/` — `PROC_SET_ART_LLAMADA`, `PROC_INSERT_CALL_CEN_ART`,
  `PROC_REEMPLAZAR_ART_CALL_CEN`, `PROC_TRASL_VALOR_ART_LLAMADA` (sin cambios de JS).
- `JK3-ADA/Forms/100384964-funeraria_art/` — `PROC_INGRESO_ARTS_SERVICIO_SEP`,
  `PROC_INSERT_ART_SSEP_X_PLA_MOD2`, `PROC_REEMPLAZAR_ART_SERV_SEP`, `PROC_TRASL_VALOR_ART_SEP` (sin
  cambios de JS).
- `JK3-ADA/Forms/1000110353-facturacion_serv_sepelio/` — `PROC_RECOTIZAR_ART_COBERTURA` (sin cambios
  de JS).
- `PROC_COTIZAR_MONEDA` **no se toca** (ver Why) — no pertenece a un formulario puntual, es
  infraestructura de BD compartida.

**Tools MCP para el cambio estructural**: ninguna — solo procedures de BD, sin controles ni eventos de
formulario nuevos o modificados.

**Cambios de BD** (vía script en `db-scripts/`, requieren confirmación explícita del desarrollador
antes de aplicarse):
- Modificación puntual (agrega el `IF EXISTS (TABLA_PRECOMPILADORES...) THEN ROUND(...)`, sin tocar el
  resto de la lógica) de los 9 procedures listados en Código/formularios afectados.
- Script(s) en `db-scripts/llamada_art/pendientes/`, `db-scripts/funeraria_art/pendientes/` y
  `db-scripts/facturacion_serv_sepelio/pendientes/` según el objeto que toquen (ver `tasks.md`).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna.

**Impacto de modificar procedures existentes** (relevado con `JKMT_DONDE_SE_USA`, riesgo clasificado
según el tipo de cambio — en todos los casos se modifica solo lógica interna, sin tocar parámetros de
entrada ni campos de salida, por lo que el riesgo es MEDIO):
- `PROC_SET_ART_LLAMADA`, `PROC_INSERT_CALL_CEN_ART`, `PROC_REEMPLAZAR_ART_CALL_CEN`,
  `PROC_INGRESO_ARTS_SERVICIO_SEP`, `PROC_INSERT_ART_SSEP_X_PLA_MOD2`, `PROC_REEMPLAZAR_ART_SERV_SEP`:
  mismos consumidores ya relevados en `fl-pesificar-articulos-sepelio-uf` (ver ese `proposal.md`
  archivado) — no vuelven a relevarse acá porque el cambio de este change es menor (una condición y un
  `ROUND`) sobre el mismo cuerpo ya modificado por ese change. Riesgo MEDIO.
- `PROC_TRASL_VALOR_ART_LLAMADA`: 3 consumidores vía el webservice `PROC_TRASLADAR_VALOR_ART_LLAMADA`
  (con "ADAR" de más respecto al nombre real del procedure, mismo hallazgo de nombre no coincidente ya
  documentado en el change anterior) — `abm/consulta_llamadas_cc` y `abm/llamada_art` (dos puntos de
  llamada en este último). Riesgo MEDIO.
- `PROC_TRASL_VALOR_ART_SEP`: 2 consumidores vía el webservice del mismo nombre — `abm/funeraria_art`
  y `abm/llamada_art`. Riesgo MEDIO.
- `PROC_RECOTIZAR_ART_COBERTURA`: `JKMT_DONDE_SE_USA` no encontró consumidores (0 filas) — es invocado
  directamente desde `PROC_CREAR_FACT_DE_COBERTURA` (SP a SP, sin webservice intermedio, mismo tipo de
  falso negativo documentado para `PROC_COTIZAR_MONEDA` en la investigación de este change). Riesgo
  MEDIO.

**Otros consumidores de `PROC_COTIZAR_MONEDA` identificados durante la investigación (tasks.md 1.1),
no tocados por este change** (confirmado con el desarrollador: el `ROUND` debe quedar acotado a estos
9 procedures, no afectar a estos otros):
- `PROC_BAJA_CONTRATOS_JK3`: ya tiene su propia condición de redondeo por `PRJ_VALLE_UNIDOS` (sin
  `PRJ_IVAN_MARTINEZ`) para saldos a favor al dar de baja un contrato — queda tal cual, fuera de
  alcance.
- `PROC_SET_SEMI_NC_FACTURA_JK3` y `PROC_UPD_SEMI_NC_FACTURA_JK3`: notas de crédito por anulación de
  factura — sin ninguna condición de redondeo hoy; quedan sin cambios por este change.
