## Context

Ver proposal.md - Why para el caso concreto (reclamo 74824). Resumen técnico de la causa raíz:

- `PROC_INS_MEN_TICKET_PORTAL` ya genera hitos sintéticos propios (su propia fila en
  `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`) para cambio de prioridad y cambio de tipo de sistema,
  distinguibles hoy solo por un prefijo fijo de texto en `MENSAJE` (`'Prioridad cambiada a '`, `'Tipo
  de sistema cambiado a '`), que `PROC_GET_HITOS_TICKET_PORTAL` vuelve a parsear con `STARTING WITH`
  para decidir `TIPO_HITO`. La reasignación de responsable es peor aún: ni siquiera tiene hito propio,
  se arrastra como valor de `COD_USUARIO_DESTINO` en la fila que sea (la de prioridad, la de tipo de
  sistema, la del mensaje real, o la de pedido normalizado), según qué combinación de parámetros llegó
  en esa llamada, y el GET la infiere comparando ese campo contra el de la fila anterior del cursor.
- Las dos heurísticas comparten el mismo defecto de fondo: clasifican una fila usando datos que no le
  pertenecen únicamente a ella de forma inequívoca — el texto de `MENSAJE` (pensado para mostrarse al
  usuario, no para parsearse) o el valor de `COD_USUARIO_DESTINO` de otra fila. Cuando varias filas de
  una misma acción comparten el mismo destino nuevo, "primera fila con destino distinto" termina
  recayendo en un detalle de implementación (el orden de los `IF` en el INS), no en el evento real.
- Revisando el consumidor real (`FORM_SCRIPTS` de `abm/detalleTicket` y `abm/detalleTicketInterno`,
  mismo código en ambos checkouts) apareció un segundo problema, independiente del anterior: la
  función `construirElementosHito` (hilo principal de mensajes) reconoce a mano
  `TIPO_HITO === 'ASIGNACION' || TIPO_HITO === 'CAMBIO_ESTADO'` y descarta (`return []`) cualquier
  otro valor — incluidos `CAMBIO_PRIORIDAD`/`CAMBIO_TIPO_SISTEMA`, que el backend ya devuelve hoy sin
  colisión. El panel lateral "Historial" (`cargarHistorial`) no tiene este problema: filtra por
  `ES_HITO_SISTEMA === 1`, un flag que el backend ya calcula bien para los 4 tipos. Es la misma clase
  de defecto que el de las heurísticas del backend (una lista de casos a mano en vez de un dato ya
  correcto), solo que en el frontend.

## Goals / Non-Goals

**Goals:**
- Que cada hito del timeline refleje el evento de negocio que realmente lo originó, sin importar qué
  otros cambios viajaron en la misma acción.
- Eliminar toda clasificación basada en texto libre o en comparar una fila contra otra: quien genera
  el hito declara su tipo de forma explícita e inequívoca; quien arma el timeline lo lee directo.
- Que el hilo principal de mensajes muestre todos los hitos de sistema (no solo 2 de 4), con el mismo
  criterio data-driven que ya usa el panel "Historial" — sin otra lista de valores a mano en el JS.
- No cambiar la firma de ningún procedure (parámetros de entrada, columnas de salida).

**Non-Goals:**
- No se migra el historial existente (reclamos con el bug ya aplicado, como el 74824, no se
  reclasifican retroactivamente).
- No se revisa acá el resto de los hitos (`CAMBIO_ESTADO`, cotización interna en Markdown, etc.): se
  dejan como están porque ya se basan en datos de negocio propios de la fila (transición real de
  `ESTADO_RECLAMO`, columna `ES_COTIZACION_INTERNA`), no en heurísticas de texto u orden entre filas.
- No se agregan nuevos parámetros a `PROC_INS_MEN_TICKET_PORTAL` para pedir una reasignación "pura"
  (sin mensaje/prioridad/tipo/estado): la validación existente que exige al menos uno de esos campos
  no se modifica.

## Decisions

**Persistir el tipo de hito en una columna nueva, no inferirlo.** Se agrega
`DET_RECLAMOS_CLIENTES.TIPO_HITO VARCHAR(30)` (nullable). `PROC_INS_MEN_TICKET_PORTAL` la graba
explícitamente (`'CAMBIO_PRIORIDAD'`, `'CAMBIO_TIPO_SISTEMA'`, `'ASIGNACION'`) en el mismo `INSERT`
que ya hace para cada hito sintético; la deja `NULL` en el resto (resultado, pedido normalizado,
mensaje real, cotización interna). `PROC_GET_HITOS_TICKET_PORTAL` la lee directo: si no es nula, es
el `TIPO_HITO` de salida. Se descarta mantener el enfoque por texto/orden (lo que el desarrollador
señaló como el problema de fondo, no solo el de `ASIGNACION`): un string decidido para mostrarse al
usuario no es un buen contrato de clasificación, y agregar un tercer `STARTING WITH` solo hubiera
sumado más de lo mismo. `DET_RECLAMOS_CLIENTES` (y no `MENSAJES_CLIENTES`) es el lugar correcto
porque es la tabla acotada a tickets/reclamos — a diferencia de `MENSAJES_CLIENTES`, que comparten
ventas, prospectos, sepelios y otros módulos sin relación con este timeline.

**Por qué es seguro agregar la columna pese al uso masivo de la tabla.** `DET_RECLAMOS_CLIENTES` la
usan cerca de 90 procedures (ver `get_dependencies`), pero todas declaran su propio `RETURNS`/lista de
columnas de `INSERT` explícita — ninguna hace `SELECT *` contra la tabla. Una columna nueva nullable
no cambia el comportamiento de ninguna de ellas; es un `ALTER TABLE ADD` puramente aditivo.

**Dónde capturar el destino anterior real (para decidir si hay `ASIGNACION`).**
`PROC_INS_MEN_TICKET_PORTAL` ya hace, antes de aplicar `P_COD_USUARIO_DESTINO`, un
`SELECT FIRST 1 ... INTO :COD_RESULTADO_RECLAMO, :V_COD_USUARIO_DESTINO` contra la última fila de
`DET_RECLAMOS_CLIENTES`, que trae el destino vigente. Se agrega una variable nueva
`V_COD_USUARIO_DESTINO_ANTERIOR` que guarda ese valor antes de que la línea
`IF (:P_COD_USUARIO_DESTINO IS NOT NULL) THEN V_COD_USUARIO_DESTINO = :P_COD_USUARIO_DESTINO;` lo
pise. Comparar contra esta variable (no solo `P_COD_USUARIO_DESTINO IS NOT NULL`) evita generar el
hito cuando el llamador reenvía el mismo destino ya vigente.

**Dónde insertar el bloque del nuevo hito dentro de `PROC_INS_MEN_TICKET_PORTAL`.** Se ubica
inmediatamente después del bloque de cambio de tipo de sistema y antes del de cambio de resultado /
pedido normalizado / mensaje. Con esto, cuando varios cambios viajan juntos, el orden de lectura del
timeline queda: cambio de estado (si lo hay) → prioridad → tipo de sistema → asignación →
resultado/pedido normalizado → mensaje del usuario. Alternativa descartada: insertarlo al final (junto
al mensaje real) — se descarta porque mezclaría el hito de asignación con el posible hito de
cotización interna que arma ese mismo bloque final (`V_TEXTO_HITO_COTIZACION`), complicando esa rama
ya con lógica propia. Este orden es cosmético (afecta solo el orden de lectura dentro del mismo
`FECHA_ORDEN`/`FECHA_HORA`), no la clasificación: con la columna, el orden entre filas ya no puede
cambiar qué hito es cuál.

**Condición de exclusión para cotización interna.** Igual que el resto del procedure (ver comentario
`ba-fix-detalleticketinterno-guardado-efectos-colaterales` ya existente), el nuevo bloque solo corre
cuando `COALESCE(:P_ES_COTIZACION_INTERNA, 0) = 0`. Cuando es cotización interna, `COD_USUARIO_DESTINO`
identifica al destinatario de la cotización, no un cambio de responsable del ticket.

**En el GET, una sola rama data-driven reemplaza tres ramas de texto.** El bloque
`ELSE IF (:MENSAJE STARTING WITH 'Prioridad cambiada a') ... ELSE IF (:MENSAJE STARTING WITH 'Tipo de
sistema cambiado a') ...` (y el que comparaba `COD_USUARIO_DESTINO` para `ASIGNACION`) se reemplazan
por una única rama `ELSE IF (:D.TIPO_HITO IS NOT NULL) THEN TIPO_HITO = :D.TIPO_HITO;
ES_HITO_SISTEMA = 1;`. `CAMBIO_ESTADO` se evalúa antes y sigue igual (transición real de
`ESTADO_RECLAMO`, no texto). Se elimina la variable `V_COD_USUARIO_DEST_ANT` (ya no se usa).

**En el frontend, usar `ES_HITO_SISTEMA` en vez de una lista de `TIPO_HITO`.** En
`construirElementosHito` (ambos formularios), el `else if` que hoy lista
`hito.TIPO_HITO === 'ASIGNACION' || hito.TIPO_HITO === 'CAMBIO_ESTADO'` pasa a ser
`hito.ES_HITO_SISTEMA === 1`. Mismo criterio que ya usa `cargarHistorial` para el panel lateral, así
las dos funciones quedan consistentes entre sí y con cualquier `TIPO_HITO` que exista hoy o se agregue
a futuro — no hace falta tocar el JS de nuevo cada vez que el backend declara un tipo de hito de
sistema nuevo. Alternativa descartada: agregar `'CAMBIO_PRIORIDAD'` y `'CAMBIO_TIPO_SISTEMA'` a la
lista existente — funcionaría para los 4 tipos actuales, pero es la misma clase de parche frágil que
ya se sacó del backend (una lista de casos a mano que se puede volver a desincronizar).

## Risks / Trade-offs

- [Riesgo] Reclamos históricos con este bug ya aplicado (como el 74824) no se corrigen
  retroactivamente — el fix solo aplica a acciones nuevas → Mitigación: ninguna en este change (fuera
  de alcance); si hace falta corregir el historial, es un script de datos aparte a pedido del
  desarrollador (podría backfillear `TIPO_HITO` con la misma heurística de texto, una sola vez, para
  las filas viejas).
- [Trade-off] La columna queda `NULL` para la mayoría de las filas históricas y para los hitos que no
  se tocan en este change (resultado, pedido normalizado, mensaje, cotización interna) → aceptado: no
  hace falta un valor para todos los tipos de fila, solo para los tres que antes se inferían mal.
- [Riesgo] El cambio de frontend se edita igual en dos checkouts separados (`abm/detalleTicket` y
  `abm/detalleTicketInterno`) con el mismo código fuente duplicado → Mitigación: ninguna estructural
  en este change (no se unifica el código entre formularios, fuera de alcance); se verifica
  manualmente que el cambio quede idéntico en los dos `FORM_SCRIPTS.js`.

## Migration Plan

- `ALTER TABLE DET_RECLAMOS_CLIENTES ADD TIPO_HITO VARCHAR(30)` en
  `db-scripts/detalleTicketInterno/pendientes/`. Aditivo, sin rollback aparte (el `DROP` inverso va en
  el encabezado del propio script, como indica `db-scripts/README.md` para un `CREATE`/adición nueva).
- Scripts `CREATE OR ALTER PROCEDURE` para ambos procedures en
  `db-scripts/detalleTicketInterno/pendientes/`, con su extracción de estado actual en
  `db-scripts/detalleTicketInterno/rollback/` (ya tomada del `extract_ddl` de esta conversación).
  `CREATE OR ALTER` es idempotente: no requiere ventana de mantenimiento ni coordinación con otros
  formularios.
- Orden de aplicación: primero el `ALTER TABLE` (columna nueva), después los dos procedures (que ya
  la usan). Los tres consumidores (`abm/detalleTicket`, `abm/detalleTicketInterno`,
  `abm/pruebaAdjuntos`) ven el cambio apenas se aplica en DESARROLLO.
- Edición directa de `construirElementosHito` en los dos `FORM_SCRIPTS.js` (eventos ya existentes, no
  requiere tool MCP de creación), seguida de `compilar_y_previsualizar` en cada formulario y relectura
  en frío de `form.json`/`form.html` antes de dar la tanda por terminada.
