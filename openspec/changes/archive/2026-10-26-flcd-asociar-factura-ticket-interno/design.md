## Context

Ver `proposal.md` - Why. Formulario: `JK3-ADA/Forms/170421176-detalleTicketInterno/`. Patrón hermano
ya existente en el mismo formulario (botón "Asociar presupuesto" / `card-presupuesto`): el `onLoad`
en `eventos/170421176-FORM_SCRIPTS.js` ejecuta una sola vez `PROC_GET_USUARIOS_PRESUPUESTAN`, guarda
`estadoActual.puedePresupuestar` filtrando client-side por `_usuario.COD_USUARIO`, y
`actualizarEstadoPanelPresupuesto()` decide visibilidad en base a ese flag + `estadoActual.ticketFinalizado`.
El modelo de resultados de ticket ya contempla el caso de negocio completo: `RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO
= 15` ("PARA FACTURAR", no finalizado) es el resultado intermedio que deja `PRV_CERRAR_RECLAMO`
cuando el ticket se cierra con un presupuesto aprobado sin factura vinculada; `COD_RESULTADO_RECLAMO
= 16` ("FACTURADO") ya está mapeado a `ESTADOS_RECLAMOS.COD_ESTADO_RECLAMO = 3` con `FINALIZADO = 1`.
La tabla `RECLAMOS_COMPROBANTES` (PK `COD_TALONARIO, NRO_COMPROBANTE, COD_RECLAMO`) ya vincula
comprobantes a reclamos, usada hoy para presupuestos vía su columna `APROBADO`.

## Goals / Non-Goals

**Goals:**
- Permitir asociar una Factura ya emitida a un ticket y cerrarlo como facturado, en un solo paso,
  reutilizando el modelo de datos y de permisos ya existente.
- No agregar una segunda llamada a webservice solo para el chequeo de permiso.

**Non-Goals:**
- Emitir el comprobante desde `detalleTicketInterno` (fuera de alcance, ver proposal.md).
- Restringir el botón a que el ticket esté puntualmente en el resultado 15 ("PARA FACTURAR"): el
  criterio de visibilidad es el mismo que ya usa el panel de presupuesto (no finalizado), sin
  agregar una regla de estado más estricta que no pidió la tarea.
- Tocar `PRV_CERRAR_RECLAMO` o el cierre automático a "PARA FACTURAR": este change solo agrega el
  paso posterior manual de asociar la Factura real.

## Decisions

### 1. Chequeo de permiso: extender `PROC_GET_USUARIOS_PRESUPUESTAN` en vez de crear un webservice nuevo

El SP pasa a devolver también `PERMITE_FACTURAR` (o directamente una fila por cada usuario que
cumple `PUEDE_PRESUPUESTAR = 1 OR PERMITE_FACTURAR = 1`, con ambos flags en el `SELECT`) en lugar de
solo `COD_USUARIO, ALIAS`. El cliente ya tiene el patrón de filtrar la respuesta por
`_usuario.COD_USUARIO`; solo cambia qué columnas lee de la fila encontrada.

- **Alternativa descartada**: un `PROC_GET_USUARIOS_FACTURAN` nuevo, análogo al de presupuestar.
  Cumple la separación de responsabilidades por SP, pero el objetivo explícito de la tarea es evitar
  una segunda llamada al webservice solo para este chequeo — con dos usuarios-objetivo pequeños y un
  único `onLoad` que ya dispara la llamada existente, el costo de mantenimiento de ensanchar el
  SELECT es menor que el de una segunda ida y vuelta de red en cada carga del formulario.
- **Riesgo**: el nombre del SP (`..._PRESUPUESTAN`) deja de describir el 100% de lo que devuelve.
  Se documenta en el comentario de encabezado del procedure; no se renombra el SP ni el webservice
  ya linkeado para no romper otros consumidores que ya lo invocan (ver Impact en proposal.md para el
  paso de `extract_ddl`/`get_dependencies` antes de tocarlo, por si algún otro formulario también lo
  usa).

### 2. Tabla de vínculo: reutilizar `RECLAMOS_COMPROBANTES`, no crear una nueva

Ya modela exactamente "este comprobante corresponde a este reclamo", con FK a `COMPROBANTES` y a
`RECLAMOS`. Se inserta una fila nueva (`APROBADO` queda `NULL`/sin usar para este flujo, ya que ese
campo es específico del circuito de aprobación de presupuestos - no aplica a una Factura ya emitida).

### 3. Resultado de ticket: reutilizar `COD_RESULTADO_RECLAMO = 16` vía un macro nuevo, no crear un resultado/estado nuevo

Confirmado por consulta directa a `RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`: el resultado "FACTURADO"
ya existe y ya es un estado `FINALIZADO = 1` — no hace falta crear ningún resultado ni estado nuevo.
Pero el sistema ya tiene un patrón establecido para referenciar estos códigos desde lógica de
negocio: todo código de `RESULTADOS_RECLAMOS` usado por un SP pasa por un macro de
`CONFIGURACION_GENERAL` (`TICKINICI = 11`, `PRESPENTI = 8`, `PRESRECHTI = 7`, `PRESAPROTI = 12`,
`TICKAGEND = 14`, `TICKCIERRE = 5`, `TICKFACT = 15`, entre otros) — no existía ninguno para el 16, así
que este change agrega `TICKFACTDO` (`ETIQUETA` "Resultado ticket portal facturado",
`VALOR_ENTERO = 16`, mismo `TABLA_REFERENCIA`/`CAMPO_REFERENCIA`/`CAMPO_MUESTRA` que `TICKFACT`) en
vez de hardcodear el literal en el SP nuevo. El SP lo resuelve con
`PROC_GET_CONFIG_GENERAL_X_MACRO('TICKFACTDO')`, el mismo mecanismo que ya usa `PRV_CERRAR_RECLAMO`
para `TICKFACT`/`TICKCIERRE`, siguiendo además el mismo patrón de "último resultado por
FECHA_ORDEN/COD_MENSAJE_CLIENTE" que ya usan `PRV_CERRAR_RECLAMO`/`PROC_CERRAR_TICKET_PORTAL`.

### 4. SP nuevo: `PROC_ASOCIAR_FACTURA_TICKET`, público, contrato `RESULTADO`/`MENSAJE_ERROR`

Se invoca directamente desde el webservice (sin intermediario `PRV_`), por eso usa el contrato
estándar de SP público (`firebird-conventions`) en vez del `OK`/`ERROR_MSG` que usa el SP hermano
`PROC_CERRAR_TICKET_PORTAL` (inconsistencia de naming ya existente en el formulario, que este change
no corrige retroactivamente). 27 caracteres, dentro del límite de 31. Hace, en una sola transacción:
1. Valida `PERMITE_FACTURAR` del usuario (defensa en profundidad, además del gate client-side).
2. Valida que el ticket exista y no esté ya finalizado.
3. Valida que el comprobante exista y sea de tipo "Factura".
4. `INSERT INTO RECLAMOS_COMPROBANTES`.
5. Arma el mensaje interno y lo inserta en `MENSAJES_CLIENTES` (mismo patrón de `GEN_ID` que
   `PRV_CERRAR_RECLAMO`), resolviendo `COD_USUARIO_DESTINO` igual que ahí (último destinatario del
   hilo de mensajes del reclamo).
6. `INSERT INTO DET_RECLAMOS_CLIENTES` con `COD_RESULTADO_RECLAMO` resuelto vía
   `PROC_GET_CONFIG_GENERAL_X_MACRO('TICKFACTDO')` (Decisión 3) — si el macro no está configurado en
   el entorno destino, el SP corta con `MENSAJE_ERROR` en vez de insertar un valor `NULL`.

No se extrae un `PRV_*` separado para este trabajo: a diferencia de
`PROC_CERRAR_TICKET_PORTAL`/`PRV_CERRAR_RECLAMO` (que separa validación pública de un cierre que
también puede dispararse con otro motivo), acá no hay un segundo llamador interno previsto para la
lógica de asociación — se evalúa extraer un privado más adelante solo si aparece esa necesidad real.

**Texto del mensaje interno** (a criterio del desarrollador, propuesto en `tasks.md`): "Se asoció la
Factura Nro. <NRO_COMPROBANTE> (Talonario <COD_TALONARIO>). Usuario: <ALIAS>. Fecha: <FECHA_HORA>."

### 5. Modal de búsqueda: `BrowsersJKMT.Iniciar('BrowserComprobantesXNro', ...)`, no un iframe

El flujo hermano de presupuesto (`abrirFormPresupuesto`) usa un iframe a un ABM completo porque
*emite* un comprobante nuevo. Acá solo hace falta *elegir* uno existente por número — el mecanismo
estándar de JK3 para eso es un Browser modal vía `BrowsersJKMT.Iniciar`, no un iframe a otro
formulario (`jk3-javascript-conventions`).

**Hallazgo de verificación manual**: `BrowserComprobantesXNro` no pide el número por su cuenta — su
procedure (`PROC_GET_BROW_COMPR_X_NRO`) filtra con `WHERE C.NRO_COMPROBANTE=:NRO_COMPROBANTE_ENTRA`
(match exacto, sin wildcard ni fecha), y ese parámetro solo se puede fijar vía el objeto `filtros`
de `Iniciar()` al momento de abrirlo, no tipeándolo dentro del modal. Se agrega un modal previo
(`modal-buscar-factura`, mismo patrón que `modal-finalizar`) con un `INPUT TEXT` para que el
usuario ingrese el número antes de abrir el Browser con `{ NRO_COMPROBANTE_ENTRA: valor }`. Búsqueda
por fecha queda fuera de alcance (requeriría otro procedure).

## Risks / Trade-offs

- [El macro `TICKFACTDO` no llega a existir en algún entorno destino antes que `PROC_ASOCIAR_FACTURA_TICKET`] →
  Mitigado: el SP valida `NULL` tras resolverlo y corta con `MENSAJE_ERROR` sin insertar nada, en vez
  de grabar un `COD_RESULTADO_RECLAMO` inválido. El script del INSERT del macro debe aplicarse antes
  que el del SP (ver tasks.md).
- [Ensanchar `PROC_GET_USUARIOS_PRESUPUESTAN` para un chequeo de facturación] → Documentado en la
  Decisión 1; si en el futuro aparece un tercer permiso de este estilo, reconsiderar separar en SPs
  dedicados en vez de seguir agregando columnas a este SELECT.
- [`BrowserComprobantesXNro` busca por número exacto, no filtra por tipo "Factura" ni por cliente del
  ticket] → Mitigado validando el tipo de comprobante server-side en `PROC_ASOCIAR_FACTURA_TICKET`
  (Decisión 4, paso 3); el usuario puede elegir un comprobante de otro cliente por error, pero eso
  excede lo que pidió la tarea — no se agrega ese filtro extra sin pedido explícito.
- [Concurrencia: dos usuarios asociando dos Facturas distintas al mismo ticket a la vez] → La PK
  compuesta de `RECLAMOS_COMPROBANTES` (`COD_TALONARIO, NRO_COMPROBANTE, COD_RECLAMO`) rechaza un
  duplicado exacto, pero no impide asociar dos Facturas distintas al mismo ticket. No se agrega un
  lock explícito: el mismo riesgo ya existe hoy en el circuito de presupuestos y no lo pidió la
  tarea resolver acá.
