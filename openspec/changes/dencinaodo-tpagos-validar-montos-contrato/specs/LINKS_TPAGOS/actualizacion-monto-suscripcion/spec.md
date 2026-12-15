# Spec Delta

## Purpose

Permite corregir en Bancard, en lote, el monto que cobra cada suscripción TPago para que coincida con el importe del contrato, y deja registro auditable de cada intento.

## ADDED Requirements

### Requirement: Selección de filas a actualizar
En `GRILLA_DIF_MONTOS` solo SHALL poder seleccionarse filas con `PERMITE_ACTUALIZAR = 1`. `BTN_ACTUALIZAR_BANCARD` exige al menos una fila seleccionada y muestra, dentro de la misma solapa `TAB_DIF_MONTOS` y sin modal, la barra `PNL_CONFIRMAR_ACT` con la cantidad de suscripciones y la suma de las diferencias (`LBL_RESUMEN_ACT`). Nada se envía a Bancard sin pulsar `BTN_CONFIRMAR_ACT`.

#### Scenario: Sin selección
- **WHEN** el usuario pulsa `BTN_ACTUALIZAR_BANCARD` sin filas seleccionadas
- **THEN** se muestra con `BSAlert` que debe seleccionar al menos una suscripción, y no se muestra `PNL_CONFIRMAR_ACT`

#### Scenario: Fila bloqueada
- **WHEN** una fila tiene `PERMITE_ACTUALIZAR = 0`
- **THEN** no se puede seleccionar, y su `MOTIVO_BLOQUEO` queda visible

#### Scenario: Cancelar la confirmación
- **WHEN** `PNL_CONFIRMAR_ACT` está visible y el usuario pulsa `BTN_CANCELAR_ACT`
- **THEN** `PNL_CONFIRMAR_ACT` se oculta sin llamar a `LINKS_TPAGOS` y la selección se mantiene

### Requirement: Revalidación en el servidor antes de llamar a Bancard
Cada ítem SHALL validarse con `PROC_VAL_ACT_MONTO_TPAGO` al encolar y otra vez al procesarlo (`PROC_SET_ACT_MONTO_TPAGO_INI`). De ahí salen el alias, el monto anterior (el que Bancard debita, no `LINKS_TPAGOS.MONTO`) y el nuevo, sin tomar montos de la pantalla. `LINKS_TPAGOS` (`PROCESAR_PENDIENTES`) solo llama a Bancard si la revalidación da `RESULTADO = 1`.

#### Scenario: El caso dejó de ser unívoco
- **WHEN** entre el listado y la confirmación el cliente pasó a tener dos links vigentes
- **THEN** la revalidación da `RESULTADO = 0` con el motivo, no se llama a Bancard y el ítem termina `NO_VALIDO` con ese mensaje

#### Scenario: Los montos ya coinciden
- **WHEN** el `IMPORTE` del contrato ya es igual al monto que Bancard debita
- **THEN** `PROC_VAL_ACT_MONTO_TPAGO` devuelve `RESULTADO = 0` "El monto de Bancard ya coincide con el contrato" y no se llama a Bancard

#### Scenario: Importe inválido
- **WHEN** el `IMPORTE` del contrato es nulo o menor o igual a 0
- **THEN** `PROC_VAL_ACT_MONTO_TPAGO` devuelve `RESULTADO = 0` y no se llama a Bancard

### Requirement: Llamada a Bancard
Con la validación OK y `TPAGACTSIM` en 0, `LINKS_TPAGOS` SHALL enviar `PUT {URLBTPAGO}/external-commerce/api/0.1/commerces/{TPAGCOMER}/branches/{TPAGOSUCU}/links/update-subscription-link` con body `{"subscription_link_alias": LINK_ALIAS, "attrs": {"amount": MONTO_NUEVO}}`, con la misma autenticación que el resto de la función. Solo se envía `amount`.

#### Scenario: Bancard acepta
- **WHEN** Bancard responde `status = "success"`
- **THEN** el ítem queda en estado `ACTUALIZADO`

#### Scenario: Bancard rechaza
- **WHEN** Bancard responde `status = "error"` (por ejemplo `InvalidAmount`, o un alias inexistente)
- **THEN** el ítem queda en `ERROR_API`, con los mensajes de Bancard

#### Scenario: Falla de comunicación
- **WHEN** la llamada no obtiene respuesta (timeout, error de red, HTTP sin cuerpo interpretable)
- **THEN** el ítem queda en `ERROR_COMUNICACION`, y `LINKS_TPAGOS.MONTO` no cambia

### Requirement: Modo simulación
Con la macro `TPAGACTSIM` en 1, `LINKS_TPAGOS` SHALL hacer la revalidación sin llamar a Bancard. El ítem queda registrado como `SIMULADO` y `LINKS_TPAGOS.MONTO` no cambia.

#### Scenario: Simulación en DESARROLLO
- **WHEN** `TPAGACTSIM = 1` y se confirman dos filas válidas
- **THEN** los dos ítems del lote terminan `SIMULADO` en `ACT_MONTOS_TPAGOS`, no hay llamada HTTP en el log de la función y `LINKS_TPAGOS.MONTO` queda igual

### Requirement: Registro de cada intento
Todo ítem encolado SHALL quedar en `ACT_MONTOS_TPAGOS` desde que se encola (`PENDIENTE`) hasta su estado final, con el link y el contrato, los montos anterior y nuevo, el lote, el usuario, las fechas, el `ESTADO` y la respuesta de Bancard (`HTTP_STATUS`, `RESPUESTA`, `MENSAJE_ERROR`). El estado final lo registra `PROC_SET_ACT_MONTO_TPAGO_FIN`, o `PROC_SET_ACT_MONTO_TPAGO_INI` si la revalidación lo descarta como `NO_VALIDO`.

#### Scenario: Auditoría de un éxito
- **WHEN** Bancard acepta la actualización del link `PAPMF76014` de 105.000 a 115.000
- **THEN** queda una fila con `ESTADO = ACTUALIZADO`, `MONTO_ANTERIOR = 105000`, `MONTO_NUEVO = 115000`, el usuario que confirmó y la respuesta de Bancard

#### Scenario: Auditoría de un error
- **WHEN** Bancard rechaza la actualización
- **THEN** queda una fila con `ESTADO = ERROR_API` y el mensaje de Bancard

### Requirement: Monto local sincronizado tras el éxito
Solo con estado `ACTUALIZADO`, `PROC_SET_ACT_MONTO_TPAGO_FIN` SHALL actualizar `LINKS_TPAGOS.MONTO` y el monto guardado de Bancard (`BANCARD_MONTOS_TPAGOS`) al `MONTO_NUEVO`. Así el link deja de aparecer en el listado mientras el contrato no cambie.

#### Scenario: El link sale del listado
- **WHEN** la actualización del link termina `ACTUALIZADO` y el usuario vuelve a buscar
- **THEN** el contrato ya no aparece en `GRILLA_DIF_MONTOS`

#### Scenario: Error de Bancard
- **WHEN** la actualización termina en `ERROR_API`, `ERROR_COMUNICACION` o `SIMULADO`
- **THEN** `LINKS_TPAGOS.MONTO` no cambia y la fila sigue en el listado, con el último estado

### Requirement: Procesamiento en segundo plano desde una cola
Al confirmar, la solapa SHALL encolar las filas en una sola llamada a `PROC_INS_LOTE_ACT_MONTO_TPAGO`, como `PENDIENTE` bajo un `COD_LOTE` nuevo, e informar enseguida cuántas quedaron en cola y cuántas se rechazaron. Después dispara `LINKS_TPAGOS` con `ACCION = "PROCESAR_PENDIENTES"` sin bloquear la pantalla. El usuario puede seguir trabajando o cerrar el formulario: el servidor procesa cada ítem por separado, y el error de uno no impide procesar los demás.

#### Scenario: Lote mixto
- **WHEN** se confirman tres filas, y la segunda falla en Bancard
- **THEN** la primera y la tercera terminan `ACTUALIZADO`, la segunda `ERROR_API` con su mensaje, y la grilla lo muestra en `ULT_ESTADO_ACT`

#### Scenario: El usuario cierra el formulario
- **WHEN** el usuario confirma 20 filas y cierra el formulario antes de que terminen
- **THEN** el servidor termina de procesarlas, y al volver a buscar se ve el estado final de cada una

#### Scenario: Fila ya en curso
- **WHEN** se intenta encolar un link que tiene un ítem `PENDIENTE` o `EN_PROCESO`
- **THEN** `PROC_INS_LOTE_ACT_MONTO_TPAGO` lo rechaza con "La suscripcion ya tiene una actualizacion en curso", y en la grilla la fila aparece con `PERMITE_ACTUALIZAR = 0` y el motivo "Actualizacion en curso (lote N)"

#### Scenario: Proceso cortado
- **WHEN** quedan ítems `PENDIENTE`, o `EN_PROCESO` desde hace más de 10 minutos, porque el proceso se cortó
- **THEN** `BTN_REPROCESAR_PEND` los vuelve a procesar con `ACCION = "PROCESAR_PENDIENTES"` sin lote, y cada uno se toma una sola vez (`PROC_SET_ACT_MONTO_TPAGO_INI`)

### Requirement: Resultado visible al usuario
Al encolar, la solapa SHALL ocultar `PNL_CONFIRMAR_ACT`, mostrar con `BSAlert` el lote, las filas en cola y el detalle de las rechazadas, y recargar `GRILLA_DIF_MONTOS`, que muestra `PENDIENTE`. Si el usuario sigue en el formulario cuando el proceso termina, la grilla se recarga en silencio. El estado final de cada ítem queda siempre en `ULT_ESTADO_ACT`. Un error al encolar o al disparar el proceso se muestra con `BSAlert`.

#### Scenario: Error de invocación
- **WHEN** la llamada a `LINKS_TPAGOS` falla por completo (por ejemplo, la función no está publicada)
- **THEN** se muestra el error con `BSAlert`, aclarando que los ítems quedaron `PENDIENTE` y se pueden reprocesar con `BTN_REPROCESAR_PEND`

### Requirement: Acciones existentes de LINKS_TPAGOS sin cambios
Agregar `PROCESAR_PENDIENTES` SHALL dejar igual las respuestas de `LINKS_TPAGOS` sin `ACCION` (generación de links) y con `ACCION = "REVERSAR"`. Una acción desconocida se sigue rechazando.

#### Scenario: Generación de link
- **WHEN** el formulario `abm/LINKS_TPAGOS` genera un link de suscripción sin `ACCION`
- **THEN** la función se comporta igual que antes del change

#### Scenario: Acción desconocida
- **WHEN** se invoca `LINKS_TPAGOS` con `ACCION = "OTRA"`
- **THEN** la función la rechaza con un error que lista las acciones válidas, incluida `PROCESAR_PENDIENTES`

### Requirement: Monto de Bancard vigente al actualizar
`PROC_VAL_ACT_MONTO_TPAGO` SHALL rechazar la actualización si el monto de Bancard de la suscripción se consultó hace más de 2 horas, para no decidir con un valor viejo.

#### Scenario: Consulta vieja
- **WHEN** el monto de Bancard de una suscripción se consultó hace más de 2 horas y se intenta encolarla
- **THEN** `PROC_VAL_ACT_MONTO_TPAGO` devuelve `RESULTADO = 0` "El monto de Bancard se consulto hace mas de 2 horas: vuelva a buscar para refrescarlo"
