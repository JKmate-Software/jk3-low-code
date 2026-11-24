# Spec Delta

## Purpose

Permite corregir en Bancard, en lote, el monto que cobra cada suscripción TPago para que coincida con el importe del contrato, y deja registro auditable de cada intento.

## ADDED Requirements

### Requirement: Selección de filas a actualizar
En `GRILLA_DIF_MONTOS` solo SHALL poder seleccionarse filas con `PERMITE_ACTUALIZAR = 1`. `BTN_ACTUALIZAR_BANCARD` exige al menos una fila seleccionada y abre `MODAL_CONFIRMAR_ACT`, que muestra la cantidad de suscripciones y la suma de las diferencias. Nada se envía a Bancard sin pulsar `BTN_CONFIRMAR_ACT`.

#### Scenario: Sin selección
- **WHEN** el usuario pulsa `BTN_ACTUALIZAR_BANCARD` sin filas seleccionadas
- **THEN** se muestra con `BSAlert` que debe seleccionar al menos una suscripción, y no se abre el modal

#### Scenario: Fila bloqueada
- **WHEN** una fila tiene `PERMITE_ACTUALIZAR = 0`
- **THEN** no se puede seleccionar, y su `MOTIVO_BLOQUEO` queda visible

#### Scenario: Cancelar la confirmación
- **WHEN** el usuario abre `MODAL_CONFIRMAR_ACT` y pulsa `BTN_CANCELAR_ACT`
- **THEN** el modal se cierra sin llamar a `LINKS_TPAGOS` y la selección se mantiene

### Requirement: Revalidación en el servidor antes de llamar a Bancard
Para cada ítem, la función externa `LINKS_TPAGOS` con `ACCION = "ACTUALIZAR_MONTO"` SHALL obtener de `PROC_VAL_ACT_MONTO_TPAGO(P_COD_LINK_TPAGO, P_COD_CONFIGURACION)` el alias, el monto anterior y el monto nuevo, sin tomar montos de la pantalla. Solo llama a Bancard con `RESULTADO = 1`.

#### Scenario: El caso dejó de ser unívoco
- **WHEN** entre el listado y la confirmación el cliente pasó a tener dos links vigentes
- **THEN** `PROC_VAL_ACT_MONTO_TPAGO` devuelve `RESULTADO = 0` con el motivo, no se llama a Bancard y el ítem vuelve como no actualizado con ese mensaje

#### Scenario: Los montos ya coinciden
- **WHEN** el `IMPORTE` del contrato ya es igual al `MONTO` del link
- **THEN** `PROC_VAL_ACT_MONTO_TPAGO` devuelve `RESULTADO = 0` "El monto de la suscripción ya coincide con el contrato" y no se llama a Bancard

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
- **THEN** `ACT_MONTOS_TPAGOS` registra dos intentos `SIMULADO`, no hay llamada HTTP en el log de la función y `LINKS_TPAGOS.MONTO` queda igual

### Requirement: Registro de cada intento
Todo intento que pase la revalidación SHALL registrarse en `ACT_MONTOS_TPAGOS` mediante `PROC_INS_ACT_MONTO_TPAGO`, con su resultado. Se guardan:
- link y contrato: `COD_LINK_TPAGO`, `LINK_ALIAS`, `COD_CONFIGURACION`, `COD_CLIENTE`;
- montos: `MONTO_ANTERIOR`, `MONTO_NUEVO`;
- resultado: `ESTADO` (`ACTUALIZADO`, `SIMULADO`, `ERROR_API` o `ERROR_COMUNICACION`), `HTTP_STATUS`, `RESPUESTA` (respuesta cruda de Bancard) y `MENSAJE_ERROR`;
- autoría: `COD_USUARIO`, `FECHA_HORA`.

#### Scenario: Auditoría de un éxito
- **WHEN** Bancard acepta la actualización del link `PAPMF76014` de 105.000 a 115.000
- **THEN** queda una fila con `ESTADO = ACTUALIZADO`, `MONTO_ANTERIOR = 105000`, `MONTO_NUEVO = 115000`, el usuario que confirmó y la respuesta de Bancard

#### Scenario: Auditoría de un error
- **WHEN** Bancard rechaza la actualización
- **THEN** queda una fila con `ESTADO = ERROR_API` y el mensaje de Bancard

### Requirement: Monto local sincronizado tras el éxito
Solo con estado `ACTUALIZADO`, `PROC_INS_ACT_MONTO_TPAGO` SHALL actualizar `LINKS_TPAGOS.MONTO` al `MONTO_NUEVO`. Así el link deja de aparecer en el listado mientras el contrato no cambie.

#### Scenario: El link sale del listado
- **WHEN** la actualización del link termina `ACTUALIZADO` y el usuario vuelve a buscar
- **THEN** el contrato ya no aparece en `GRILLA_DIF_MONTOS`

#### Scenario: Error de Bancard
- **WHEN** la actualización termina en `ERROR_API`, `ERROR_COMUNICACION` o `SIMULADO`
- **THEN** `LINKS_TPAGOS.MONTO` no cambia y la fila sigue en el listado, con el último estado

### Requirement: Procesamiento por lote e independencia de ítems
`LINKS_TPAGOS` SHALL recibir los ítems seleccionados en una sola llamada por tanda, de hasta 50 ítems. Cada ítem se procesa por separado: el error de uno no impide procesar los demás. La respuesta trae un resultado por ítem (`codLinkTpago`, `codConfiguracion`, `estado`, `mensaje`) y los totales por estado.

#### Scenario: Lote mixto
- **WHEN** se confirman tres filas, y la segunda falla en Bancard
- **THEN** la primera y la tercera se procesan igual, y la respuesta informa dos `ACTUALIZADO` y un `ERROR_API` con su mensaje

#### Scenario: Más de 50 seleccionadas
- **WHEN** el usuario confirma 120 filas
- **THEN** el formulario las envía en tres tandas (50, 50 y 20), una después de otra, y al terminar muestra el resumen total

### Requirement: Resultado visible al usuario
Al terminar todas las tandas, el formulario SHALL mostrar con `BSAlert` cuántas suscripciones quedaron actualizadas, simuladas, con error y no válidas, con el mensaje de cada una que no se actualizó. Después recarga `GRILLA_DIF_MONTOS`. Un error de la llamada a `LINKS_TPAGOS` se muestra también con `BSAlert`; nunca queda en silencio.

#### Scenario: Error de invocación
- **WHEN** la llamada a `LINKS_TPAGOS` falla por completo (por ejemplo, la función no está publicada)
- **THEN** se muestra el error con `BSAlert`, se informa cuántas tandas se habían procesado y la grilla se recarga

### Requirement: Acciones existentes de LINKS_TPAGOS sin cambios
Agregar `ACTUALIZAR_MONTO` SHALL dejar igual las respuestas de `LINKS_TPAGOS` sin `ACCION` (generación de links) y con `ACCION = "REVERSAR"`. Una acción desconocida se sigue rechazando.

#### Scenario: Generación de link
- **WHEN** el formulario `abm/LINKS_TPAGOS` genera un link de suscripción sin `ACCION`
- **THEN** la función se comporta igual que antes del change

#### Scenario: Acción desconocida
- **WHEN** se invoca `LINKS_TPAGOS` con `ACCION = "OTRA"`
- **THEN** la función la rechaza con un error que lista las acciones válidas, incluida `ACTUALIZAR_MONTO`
