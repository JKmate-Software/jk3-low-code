## Context

Ver `proposal.md` - Why. Datos relevados en el formulario real (VFS montado):

- El combo existente de "Tipo Sistema" se identifica en JS como `#select-tipo` (tipo de control
  `SELECT AJAX`), poblado en `FORM_ONLOAD` vía `JKSelectInstances['select-tipo'].selectItem(...)`
  y validado como obligatorio antes de guardar (`BTN_GUARDAR_INFO_CLICK` en
  `detalleTicketInterno`, con `BSNotify("Debe seleccionar un tipo de sistema", "warning")`).
- El valor de "Tipo Sistema" se muestra en el panel "Información" en un `<span id="tipo-ticket">`
  dentro de un control de tipo bloque HTML (TEXTO editado por `modificar_control`), seteado en
  `cargarInformacionTicket`/`FORM_SCRIPTS` con `$("#tipo-ticket").text(datos.TIPO_SISTEMA ?? "Sin
  tipo")`. Este `id="tipo-ticket"` es **engañoso**: hoy muestra el Tipo *Sistema*, no un tipo de
  ticket. Es importante no reutilizarlo para el nuevo campo.
- Ambos formularios (`170421168-detalleTicket`, `170421176-detalleTicketInterno`) repiten este
  patrón de forma prácticamente idéntica.
- `PROC_GET_INFO_TICKET_PORTAL` ya declara `TIPO_TICKET VARCHAR(100)` en su `RETURNS`, pero el
  cuerpo nunca lo completa.
- `RECLAMOS` no tiene hoy ninguna columna que referencie a `TIPOS_TICKET`.

## Goals / Non-Goals

**Goals:**
- Conectar el catálogo `TIPOS_TICKET` ya existente a `RECLAMOS`.
- Mostrar y permitir editar (obligatorio) el Tipo de Ticket únicamente en `detalleTicketInterno`,
  sin romper el Tipo Sistema existente.

**Non-Goals:**
- No se migra el histórico de tickets ya cerrados a un valor específico salvo el default que se
  decide abajo para no dejar el campo obligatorio vacío.
- No se toca el mecanismo de `TIPO_SISTEMA` (dominio `T_TIPO_SISTEMA`, texto libre) ni se unifica
  con `TIPOS_TICKET` -- son conceptos independientes, según lo pedido.
- **(Decisión revisada durante la implementación)** No se muestra el Tipo de Ticket en
  `detalleTicket` (vista cliente) de ninguna forma -- ni lectura ni edición. Es información
  interna. El alcance original de la tarea pedía mostrarlo de solo lectura ahí también; se
  implementó, el desarrollador lo revisó en vivo y pidió revertirlo (ver proposal.md, "Decisión
  revisada"). El control de visualización, el JS que lo poblaba y los tests de
  `detalleTicket.spec.js` se revirtieron/reemplazaron por un test que confirma la ausencia total
  del campo en ese formulario.

## Decisions

### Columna nueva en RECLAMOS
`RECLAMOS.COD_TIPO_TICKET SMALLINT`, FK a `TIPOS_TICKET.COD_TIPO_TICKET` (verificado con
`extract_ddl`: `TIPOS_TICKET.COD_TIPO_TICKET` es `SMALLINT`, no `INTEGER` -- se usa el mismo tipo
que la columna referenciada en vez del `INTEGER` por defecto de `firebird-conventions`, para que la
FK sea válida). Constraint `FK_RECLAMOS_TIPO_TICKET` (22 caracteres, bajo el límite de 31).

Alternativa descartada: replicar el patrón de `TIPO_SISTEMA` (texto libre + dominio `CHECK`) en
vez de FK a tabla catálogo -- se descarta porque `TIPOS_TICKET` ya existe como tabla real con PK,
y la tarea pide explícitamente usarla.

### Default para registros existentes y futuros
`RECLAMOS.COD_TIPO_TICKET` se crea con `DEFAULT 9` (OTRO / SIN DETERMINAR) a nivel de columna, y en
el mismo script de `ALTER TABLE` se completa `COD_TIPO_TICKET = 9` para las filas ya existentes
(`UPDATE ... WHERE COD_TIPO_TICKET IS NULL`). El `DEFAULT` a nivel de columna cubre además
cualquier `INSERT` futuro que no especifique el campo explícitamente (por ejemplo, si un ticket se
crea por un camino distinto al de `detalleTicketInterno`, donde el combo es obligatorio en la UI
pero no a nivel de base) -- así nunca queda un ticket nuevo con el campo en `NULL` aunque la UI que
lo crea no lo haya seteado. Alternativa descartada: dejar `NULL` en históricos y futuros y solo
validar obligatoriedad hacia adelante en la UI -- se descarta porque complica la UI (debe tolerar
un estado "vacío" que el combo nunca puede producir una vez guardado) y porque no cubre inserts que
no pasen por el combo obligatorio.

### PROC_GET_INFO_TICKET_PORTAL
Se completa el `SELECT`/`INTO` existente agregando un `JOIN` (o subselect) contra `TIPOS_TICKET`
por `RECLAMOS.COD_TIPO_TICKET` para poblar el parámetro `TIPO_TICKET` ya declarado. No se agrega
ni renombra ningún parámetro de entrada/salida -- cambio de **riesgo BAJO** según lo relevado con
`JKMT_DONDE_SE_USA` en `proposal.md` (Impact).

### Webservice de guardado
`detalleTicketInterno` ya tiene un webservice de guardado de información (`BTN_GUARDAR_INFO_CLICK`,
en el modal de edición, envía `P_NUEVO_TIPO_SISTEMA`, `P_NUEVA_PRIORIDAD`, etc.) -- se le agrega un
parámetro `P_NUEVO_COD_TIPO_TICKET` al mismo SP/webservice, siguiendo el mismo patrón que los
parámetros existentes.

`detalleTicket` (vista cliente) no recibe ningún cambio para este campo -- ni visualización ni
edición (ver "Decisión revisada" en Goals/Non-Goals).

### Nuevo control de edición
Solo en `detalleTicketInterno` (modal de edición): un combo `SELECT AJAX` nuevo (no reutilizar
`#tipo-ticket`, que es solo un `span` de solo lectura con nombre engañoso), id sugerido
`select-tipo-ticket`, cargado contra `TIPOS_TICKET` filtrando `ACTIVO = 1`. Se crea con la tool MCP
`crear_control` (no se edita el control HTML existente para no romper el id que ya usa
`TIPO_SISTEMA`).

**Nota de implementación (DATASET doble-codificado):** la tool `crear_control` ya codifica el
valor de `DATASET` a base64 internamente -- si se le pasa un valor ya codificado (como se hizo
inicialmente acá, reutilizando el patrón visto en controles existentes), queda codificado dos
veces y el combo no trae resultados. Pasar siempre el SQL en texto plano.

### Visualización
Se agrega una fila nueva al bloque HTML existente (el mismo control de tipo bloque que ya tiene
`#tipo-ticket`), con un `span` nuevo (`id="tipo-ticket-catalogo"`) -- se edita vía
`modificar_control` sobre la propiedad `TEXTO`. Solo en `detalleTicketInterno` (ver "Decisión
revisada" en Goals/Non-Goals: en `detalleTicket` esta fila se agregó y luego se revirtió).

### Webservice de guardado: sincronización de metadata tras ALTER PROCEDURE
Al agregar `P_NUEVO_COD_TIPO_TICKET` al medio de la lista de parámetros de
`PROC_INS_MEN_TICKET_PORTAL` (para mantener el mismo orden que ya traía el procedure), el
webservice JK3 que lo expone (mismo nombre, `COD_METODO_WEBSERVICE` existente) quedó con su `SSQL`
y su lista de parámetros desactualizados respecto de la nueva firma del procedure -- el guardado
fallaba con `Dynamic SQL Error: Input parameter mismatch`. Se corrigió con `modificar_webservice`
(agregar `@P_NUEVO_COD_TIPO_TICKET` al `SSQL` en la posición correcta) + `agregar_parametro_webservice`
(registrar el parámetro nuevo). `modificar_webservice`/`agregar_parametro_webservice` exigen que el
desarrollador tenga el webservice "tomado" (mismo esquema de checkout que formularios/reportes,
pero no hay tool MCP para tomarlo -- lo tomó el desarrollador manualmente en el IDE JK3).

## Risks / Trade-offs

- [El id `tipo-ticket` ya usado para `TIPO_SISTEMA` es confuso y puede llevar a reutilizarlo por
  error para el campo nuevo] → usar un id explícitamente distinto para el span nuevo, documentado
  en tasks.md, y no tocar el id existente.
- [Dos formularios casi idénticos implican duplicar el mismo cambio dos veces] → replicar
  exactamente el mismo patrón de visualización (fila/`span`) en ambos; el combo de edición y su
  validación/guardado se implementan una sola vez, solo en `detalleTicketInterno`.
- [Default `9-OTRO/SIN DETERMINAR` en histórico] → es una elección de negocio, no solo técnica;
  queda explícito en proposal.md/design.md para que el desarrollador la confirme antes de aplicar
  el script.

## Open Questions

(ninguna -- resuelto: "Tipo Ticket" es de solo lectura en `detalleTicket` y editable únicamente en
`detalleTicketInterno`, independientemente de cómo se persista hoy "Tipo Sistema" en la vista de
cliente.)
