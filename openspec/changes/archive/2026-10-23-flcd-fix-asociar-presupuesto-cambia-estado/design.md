## Context

Ver proposal.md - Why. El fix vive enteramente en `PROC_ASOC_PRESUPUESTO_RECLAMO`. El formulario que lo
invoca ("Emisión de Comprobante V2", COD_PROCESO_SISTEMA=1126613961) no está montado en esta instancia
de desarrollo (checkout por desarrollador), así que no se puede leer ni editar su JS en este change.
`get_dependencies` confirma que el único consumidor del procedure es el webservice
COD_METODO_WEBSERVICE=1704217 (`SELECT * FROM PROC_ASOC_PRESUPUESTO_RECLAMO(@P_COD_RECLAMO,
@P_COD_TALONARIO, @P_NRO_COMPROBANTE)`), que llama con exactamente 3 parámetros posicionales.

Tres procedures hermanos del mismo dominio (hitos sobre presupuesto/mensajes de ticket) ya resuelven
este mismo tipo de transición y sirven de referencia directa de implementación:
`PROC_APR_PRES_TICKET_PORTAL` (macro `PRESAPROTI`), `PROC_RECH_PRES_TICKET_PORTAL` (macro
`PRESRECHTI`) y `PROC_INS_MEN_TICKET_PORTAL` (macro `COLENVPRES`, fix reciente ya archivado en
`flcd-fix-cotizacion-interna-cambia-resultado`).

## Goals / Non-Goals

**Goals:**
- Que asociar un presupuesto de tipo "Presupuesto" a un ticket resuelva su nuevo resultado y quede
  registrado como hito, igual que sus tres procedures hermanos.
- No romper al único consumidor existente (webservice 1704217) sin necesidad de tocar el formulario
  "Emisión de Comprobante V2".

**Non-Goals:**
- No se toca el JS del formulario "Emisión de Comprobante V2" en este change (no está disponible para
  editar en esta instancia) — sí se toca el webservice 1704217 (SSQL + parámetro nuevo), que es un
  objeto de base independiente del checkout del formulario.
- No se unifican las macros `PRESPENTI`/`ESTPENDCLI` ni se audita su uso en el resto del sistema — está
  fuera de alcance de este fix puntual.

## Decisions

**Macro a resolver: `PRESPENTI`, no `ESTPENDCLI`.** Ambas valen 8 hoy en `CONFIGURACION_GENERAL`, pero
`PRESPENTI` ("Presupuesto pendiente aprobacion") es la de naming consistente con `PRESAPROTI`/
`PRESRECHTI` — las tres describen el resultado de una acción puntual sobre el mismo presupuesto.
`ESTPENDCLI` ("Cola de trabajo: pend. confirmación cliente") es la etiqueta usada para agrupar el
contador del dashboard, no la acción. Alternativa descartada: resolver ambas y validar que coincidan —
agrega complejidad sin beneficio real, ya que hoy son el mismo valor y ninguno de los tres hermanos
hace ese doble chequeo.

**Nuevo parámetro `P_COD_USUARIO`, obligatorio (sin `DEFAULT`).** Los tres procedures hermanos reciben
el usuario que ejecuta la acción (para `MENSAJES_CLIENTES.COD_USUARIO`), pero `PROC_ASOC_PRESUPUESTO_RECLAMO`
hoy no lo recibe. Se evaluó hacerlo opcional con `DEFAULT NULL`, pero `MENSAJES_CLIENTES.COD_USUARIO`
es **NOT NULL** en la base (verificado con describe-table) — un valor `NULL` rompería el INSERT del
mensaje exactamente en el caso real (la llamada actual del webservice, que no pasa usuario). Sin una
columna nullable ni un "usuario de sistema" ya convencionado en `CONFIGURACION_GENERAL` para hitos
automáticos, la única opción viable es pedir el usuario real. Confirmado con el desarrollador: se
amplía el alcance para que el parámetro sea obligatorio, aceptando que el webservice 1704217 y el
formulario "Emisión de Comprobante V2" deben actualizarse juntos (ver Risks). Alternativa descartada:
no registrar `MENSAJES_CLIENTES` en absoluto para este hito — inviable porque `DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE`
es NOT NULL y referencia un mensaje real; los tres hermanos siempre arman ese mensaje.

**Orden de validaciones: macro antes que tipo de comprobante.** Se sigue el orden exacto de
`PROC_APR_PRES_TICKET_PORTAL`/`PROC_RECH_PRES_TICKET_PORTAL` (resolver `PRESPENTI`/`CATMENTICK` primero,
validar el comprobante después) para no introducir un orden de errores distinto al resto del dominio.

**Validación de tipo de comprobante antes del INSERT en `RECLAMOS_COMPROBANTES`.** Hoy el procedure
inserta el vínculo sin validar el tipo. Se mueve la validación de tipo "Presupuesto" para que corra
antes del INSERT (igual que los hermanos validan antes de tocar `RECLAMOS_COMPROBANTES`), de forma que
un comprobante de otro tipo ni siquiera quede vinculado al reclamo.

## Risks / Trade-offs

- **[Riesgo] El formulario "Emisión de Comprobante V2" podría depender de que `PROC_ASOC_PRESUPUESTO_RECLAMO`
  nunca falle con `ERROR_MSG`** (por ejemplo, si hoy ignora la columna `ERROR_MSG` de la respuesta) →
  **Mitigación**: el único caso nuevo de error (tipo de comprobante distinto a "Presupuesto") no debería
  ocurrir en el flujo real, porque el 100% de lo ya asociado en `RECLAMOS_COMPROBANTES` es tipo
  Presupuesto (verificado en DESARROLLO); si el formulario emite otros tipos de comprobante y los asocia
  con este mismo procedure, va a empezar a ver ese error recién en jkmate-apply, antes de llegar a
  clientes — se corrige ahí si aparece.
- **[Riesgo] `P_COD_USUARIO` es obligatorio pero el formulario "Emisión de Comprobante V2" no está
  montado en esta instancia** → aplicar solo el SP + webservice en DESARROLLO sin el cambio de JS
  correspondiente deja el botón de asociar presupuesto de ese formulario roto (falta un parámetro
  requerido) → **Mitigación**: tasks.md deja explícito que el SQL y el webservice se pueden aplicar en
  DESARROLLO, pero el change **no se da por completo/archivable** hasta que alguien con ese formulario
  disponible agregue el 4º parámetro a la llamada del webservice (pasar el usuario logueado) y lo
  verifique. Documentar esto es responsabilidad de quien ejecute `jkmate-apply`: avisar al desarrollador
  antes de aplicar si nadie tiene ese formulario tomado todavía.

## Migration Plan

Sin migración de datos: el `CREATE OR ALTER` reemplaza el procedure en el lugar. Los tickets que ya
quedaron colgados (como el 74825) no se corrigen retroactivamente por este change — si se requiere,
es un `UPDATE`/hito manual aparte, fuera de alcance.
