## Why

Al asociar un presupuesto a un ticket (`PROC_ASOC_PRESUPUESTO_RECLAMO`, invocado desde el formulario
"Emisión de Comprobante V2"), el ticket no avanza de bandeja: el procedure solo vincula el comprobante
en `RECLAMOS_COMPROBANTES` pero nunca resuelve el nuevo resultado ni inserta el hito correspondiente en
`DET_RECLAMOS_CLIENTES`. Verificado en DESARROLLO con el ticket COD_RECLAMO=74825: después de asociar
el comprobante P-0001-00000052 (talonario 108, tipo "Presupuesto") el ticket quedó en
COD_RESULTADO_RECLAMO=13 ("PARA ENVIAR PRESUPUESTO") en vez de pasar a 8 ("PRESUPUESTO PENDIENTE
APROBACIÓN"), dejando al cliente sin ver el presupuesto como pendiente de respuesta. Tres procedures
hermanos del mismo dominio (`PROC_APR_PRES_TICKET_PORTAL`, `PROC_RECH_PRES_TICKET_PORTAL`,
`PROC_INS_MEN_TICKET_PORTAL`) ya resuelven su transición de estado vía una macro de
`CONFIGURACION_GENERAL`; a `PROC_ASOC_PRESUPUESTO_RECLAMO` le falta ese mismo paso.

## What Changes

- `PROC_ASOC_PRESUPUESTO_RECLAMO` (CREATE OR ALTER) agrega, después de vincular el comprobante:
  - Validación de que el comprobante sea de tipo "Presupuesto" (join `COMPROBANTES`+`TIPOS_COMPROBANTES`),
    igual que `PROC_APR_PRES_TICKET_PORTAL`/`PROC_RECH_PRES_TICKET_PORTAL`.
  - Resolución del nuevo resultado vía la macro `PRESPENTI` de `CONFIGURACION_GENERAL`
    (`PROC_GET_CONFIG_GENERAL_X_MACRO`), con el mismo manejo de error ("No esta configurada la macro
    PRESPENTI.") que sus hermanos si la macro no existe.
  - Inserción del hito en `DET_RECLAMOS_CLIENTES` con el resultado resuelto, más el mensaje
    correspondiente en `MENSAJES_CLIENTES` (categoría `CATMENTICK`), manteniendo el
    `COD_USUARIO_DESTINO` vigente del ticket.
  - **BREAKING**: nuevo parámetro de entrada **obligatorio** `P_COD_USUARIO` (autor del hito) —
    `MENSAJES_CLIENTES.COD_USUARIO` es NOT NULL, así que no hay forma de insertar el mensaje del hito
    sin un usuario real; se descartó la alternativa de opcional/`DEFAULT NULL` por esa razón (ver
    design.md - Decisions). Confirmado con el desarrollador.
- Webservice `PROC_ASOC_PRESUPUESTO_RECLAMO` (COD_METODO_WEBSERVICE=1704217): se agrega `@P_COD_USUARIO`
  al SSQL y se registra el parámetro nuevo (`agregar_parametro_webservice`).
- **Pendiente fuera de este change**: el formulario "Emisión de Comprobante V2"
  (COD_PROCESO_SISTEMA=1126613961) tiene que empezar a pasar el usuario logueado como 4º parámetro al
  llamar este webservice. No está montado en esta instancia de desarrollo (checkout por desarrollador),
  así que su JS no se puede tocar acá. **El SP/webservice y ese cambio de JS deben desplegarse juntos**:
  aplicar solo esta parte en DESARROLLO deja roto el botón de asociar presupuesto de ese formulario
  hasta que alguien con ese formulario disponible sume el parámetro en la llamada (ver tasks.md).

## Capabilities

### New Capabilities
- `emision_de_comprobante_v2/asociar-presupuesto-actualiza-estado-ticket`: al asociar un comprobante de
  tipo Presupuesto a un ticket, el ticket debe transicionar su resultado a "presupuesto pendiente de
  aprobación" (vía macro) y quedar registrado como hito.

### Modified Capabilities
(ninguna — no hay spec previo de este formulario/acción puntual)

## Impact

- **Código/formulario afectado**: `PROC_ASOC_PRESUPUESTO_RECLAMO` (stored procedure en Firebird). No se
  toca ningún formulario Low-Code (ni `JK3-ADA/Forms/.../form.json`, ni eventos JS): el fix es 100% a
  nivel de base de datos.
- **Tools MCP**: ninguna (no hay cambio estructural de formulario). El SQL se aplica vía el flujo
  manual de `db-scripts/` (ver tasks.md).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_ASOC_PRESUPUESTO_RECLAMO` con un parámetro de
  entrada nuevo y obligatorio (`P_COD_USUARIO`). Sin cambios de esquema de tablas.
- **Dependencias**: `get_dependencies` confirma que `PROC_ASOC_PRESUPUESTO_RECLAMO` no tiene otros
  consumidores en la base (`usedBy: {}`) además del webservice 1704217 — no hace falta declarar nada en
  ningún `dependencias/dependencias.json` de formulario.
- **`JKMT_DONDE_SE_USA('PROC_ASOC_PRESUPUESTO_RECLAMO', ...)`**: un único consumidor, `abm/emisioncomprobantev2`
  (función `FORM_SCRIPTS`) — riesgo **ALTO** (se agrega un parámetro de entrada obligatorio nuevo,
  `P_COD_USUARIO`). Ese formulario no está montado en esta instancia; ver "Pendiente fuera de este
  change" más arriba.
