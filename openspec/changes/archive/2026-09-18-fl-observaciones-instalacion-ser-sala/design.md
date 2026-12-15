## Context

Ver `proposal.md` - Why / Impact para la motivación y el detalle de impacto por consumidor.

Estado actual relevante:
- `SERVICIO_SEPELIO.OBSERVA_INST_SERV` (BLOB SUB_TYPE TEXT) ya existe y ya es persistido por
  `PROC_INGRESO_DATOS_SERVIC_SALA` (webservice `Insertar_Datos_Ser_Sala`, ya linkeado a Ser Sala) --
  confirmado leyendo el DDL del procedure, no hace falta tocarlo.
- El webservice de lectura real para reabrir un servicio es `Get_Detalle_Ser_Sep`, que envuelve
  `PROC_GET_DETALLE_SERV_SEPELIO`. Este procedure no selecciona hoy `OBSERVA_INST_SERV` -- es el
  único gap de lectura a cerrar.
- `OBSERVA_INST_SERV` también es escrito por `PROC_GRABAR_ORDEN_SERVICIO` (solo en el alta) y por
  `PROC_INGRESO_DATOS_SERVIC_SALA` es el mismo procedure que ya persiste el campo para este
  formulario. `PROC_INGRESO_DATOS_SERVIC_CAPIL` (formulario Ser Capilla) también escribe la misma
  columna -- esto ya es así hoy, previo a este change; no se modifica ni se resuelve ese solapamiento
  acá, solo se deja documentado (ver Risks).

## Goals / Non-Goals

**Goals:**
- Exponer un control editable para `OBSERVA_INST_SERV` en la solapa Instalación de Ser Sala.
- Que el valor ya guardado se vea al reabrir un servicio (cerrar el gap de lectura en
  `PROC_GET_DETALLE_SERV_SEPELIO`).

**Non-Goals:**
- No se resuelve ni se modifica el comportamiento de escritura compartida de `OBSERVA_INST_SERV`
  entre Orden de Servicio / Ser Capilla / Ser Sala -- queda fuera de alcance (ver proposal.md -
  Impact).
- No se modifica `PROC_INGRESO_DATOS_SERVIC_SALA` ni `Insertar_Datos_Ser_Sala` -- ya soportan el
  campo.
- No se toca el formulario Ser Capilla ni Orden de Servicio, aunque comparten la columna.

## Decisions

- **Ubicación y binding del control**: control de texto (`INPUT`/`TEXTAREA` según convención de
  `jk3-javascript-conventions`/esquema de controles del formulario) dentro de
  `CONTROL_FORM_11185492`, antes de `CONTROL_FORM_11185538`, con `DATASET`/nombre de campo
  `OBSERVA_INST_SERV` para que el binding por convención de nombre lo incluya automáticamente en el
  payload que arma `Insertar_Datos_Ser_Sala` y en el dataset que devuelve `Get_Detalle_Ser_Sep` --
  sin necesitar un evento nuevo. Alternativa descartada: mapear el valor a mano en un evento
  `onBeforeUpdate`/`onLoad` -- más código y más superficie de error para un caso que el binding
  estándar ya cubre.
- **Alcance del cambio de BD**: ampliar `PROC_GET_DETALLE_SERV_SEPELIO` agregando
  `OBSERVA_INST_SERV BLOB SUB_TYPE TEXT` al final del `SELECT`/`RETURNS` (mismo nombre y tipo que la
  columna de origen, consistente con cómo ya lo usan `PROC_GRABAR_ORDEN_SERVICIO`,
  `PROC_GET_ORDEN_SERVICIO`, `PROC_INGRESO_DATOS_SERVIC_SALA` y `PROC_INGRESO_DATOS_SERVIC_CAPIL`).
  Se agrega al final de `RETURNS` (no en el medio) para minimizar el riesgo sobre cualquier
  consumidor que pudiera depender de posición de columnas en vez de nombre. Alternativa descartada:
  crear un webservice/procedure nuevo solo para este campo -- innecesario, `Get_Detalle_Ser_Sep` ya
  es el webservice de lectura que usan tanto Ser Sala como Ser Capilla para cargar el detalle del
  servicio.

## Risks / Trade-offs

- [`OBSERVA_INST_SERV` es escrito por tres procedures distintos (Orden de Servicio al alta, Ser
  Capilla, Ser Sala) sobre la misma fila de `SERVICIO_SEPELIO`] → Preexistente a este change, no
  introducido por él. Mitigación: ninguna en este change; queda documentado en proposal.md - Impact
  como antecedente para una eventual revisión de UX si en el futuro se edita el mismo servicio desde
  más de una de estas pantallas.
- [Ampliar `RETURNS` de `PROC_GET_DETALLE_SERV_SEPELIO`, consumido también por `abm/ser_capilla`,
  `abm/funeraria_egr_sto` y `abm/pedido_placas`] → Riesgo BAJO (solo se agrega un campo, no se quita
  ni renombra ninguno existente). Mitigación: agregarlo al final del `RETURNS` y verificar tras
  aplicar el script que los otros tres formularios siguen compilando/funcionando sin cambios (no
  referencian el campo nuevo, así que no deberían verse afectados).
