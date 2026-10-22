# modcliente-solo-lectura Specification

## Purpose

Evita que la modal `modCliente` de `abm/consulta_serv_sepelio` permita editar en línea los datos
de cliente y solicitante, mostrándolos en tarjetas de solo lectura con las acciones de
reemplazo/edición agrupadas por persona, y derivando cualquier modificación de datos puntuales al
ABM de clientes resumido.

## Requirements

### Requirement: Cliente y solicitante en tarjetas de solo lectura
La modal `modCliente` SHALL mostrar los datos de cliente y solicitante del servicio de sepelio
actual en tarjetas de solo lectura (`.tarjeta-persona-modcliente`, texto plano generado por
`renderTarjetasModCliente()`, sin ningún control editable), agrupadas por persona: una sola
tarjeta "Cliente y solicitante" cuando `COD_CLIENTE` y `COD_SOLICITANTE` coinciden, o dos tarjetas
separadas con badge "CLIENTE"/"SOLICITANTE" cuando son personas distintas.

#### Scenario: Abrir la modal con cliente y solicitante distintos
- **WHEN** el usuario abre la modal `modCliente` para un servicio de sepelio cuyo cliente y
  solicitante son personas distintas
- **THEN** se muestran dos tarjetas separadas, cada una con su badge de rol ("CLIENTE"/
  "SOLICITANTE"), nombre completo, documento, NIT (si tiene), celular, teléfono fijo y email (se
  omite cualquier dato vacío), sin ningún campo editable

#### Scenario: Abrir la modal con cliente y solicitante iguales
- **WHEN** el usuario abre la modal `modCliente` para un servicio de sepelio cuyo cliente y
  solicitante son la misma persona
- **THEN** se muestra una única tarjeta con ambos badges de rol ("CLIENTE" y "SOLICITANTE"
  juntos) y un aviso de que el solicitante es la misma persona que el cliente

#### Scenario: El botón "Actualizar" ya no existe
- **WHEN** el usuario tiene abierta la modal `modCliente`
- **THEN** no existe ningún control que grabe directo los campos editados vía
  `Actualizar_Cliente_Solicitante`

### Requirement: Reemplazar la persona de un rol mediante un criterio de búsqueda
Cada tarjeta SHALL ofrecer una acción "Limpiar" (`cambiarPersonaModCliente(rol)`) que abra la
modal `MODAL_BUSCAR_PERSONA` pidiendo un criterio de búsqueda (`txtBuscarPersonaNombre`,
`txtBuscarPersonaApePat`, `txtBuscarPersonaApeMat`, `txtBuscarPersonaDoc`) antes de abrir el
buscador `buscarClienteBrow`, dado el volumen de registros de la base de clientes.

#### Scenario: Confirmar sin ingresar ningún criterio
- **WHEN** el usuario abre "Limpiar" en una tarjeta y hace click en "Buscar"
  (`confirmarBusquedaPersona()`) sin completar ningún campo
- **THEN** el sistema pide que ingrese al menos un criterio de búsqueda y no abre
  `buscarClienteBrow`

#### Scenario: Reemplazar el cliente con un criterio válido
- **WHEN** el usuario abre "Limpiar" en la tarjeta de cliente, completa al menos un criterio y
  selecciona una persona en el buscador
- **THEN** el sistema llama a `Actualizar_Cliente_SS` con `PCOD_CLIENTE` igual al código de la
  persona seleccionada y refresca la tarjeta de cliente con sus datos actuales

#### Scenario: Reemplazar el solicitante con un criterio válido
- **WHEN** el usuario abre "Limpiar" en la tarjeta de solicitante (o "+ Asignar otro solicitante"
  en la tarjeta unificada), completa al menos un criterio y selecciona una persona en el buscador
- **THEN** el sistema llama a `Actualizar_Solicitante_SS` con `PCOD_SOLICITANTE` igual al código
  de la persona seleccionada y refresca la tarjeta de solicitante con sus datos actuales

### Requirement: Derivar la edición de datos al ABM de clientes resumido
Cada tarjeta SHALL ofrecer una acción "Editar datos" (`editarPersonaModCliente(rol)`) que abra
`/abm/clientes_resumido` en el iframe `#iframe_modcliente_resumido` dentro de la modal
`MODAL_MODCLIENTERES`, siguiendo el mismo patrón que `btnModDifunto` de `abm/llamada_dat_per`
(`modoabm=1` y la clave de la persona de esa tarjeta), para quien necesite modificar un dato
puntual (teléfono, email, etc.) que ya no se edita en línea. El refresco al cerrar el iframe se
resuelve vía el contrato global `clienteResumidoEditar()` que la plataforma invoca sobre la
ventana padre al guardar.

#### Scenario: Editar los datos del cliente actual
- **WHEN** el usuario hace click en "Editar datos" en la tarjeta de cliente
- **THEN** se abre una modal con un iframe apuntando a `/abm/clientes_resumido` con `modoabm=1` y
  la clave del cliente actual, y al guardar y cerrar el iframe la tarjeta de cliente se refresca
  sin cerrar `modCliente`

#### Scenario: Editar los datos del solicitante actual
- **WHEN** el usuario hace click en "Editar datos" en la tarjeta de solicitante
- **THEN** se abre la misma modal con el iframe apuntando a la clave del solicitante actual, y al
  guardar y cerrar el iframe la tarjeta de solicitante se refresca sin cerrar `modCliente`

### Requirement: Crear una persona nueva desde la modal
La modal `modCliente` SHALL ofrecer un control nativo `btnCrearNuevaPersonaModCliente`
("+ Crear nueva persona", `crearNuevaPersonaModCliente()`) que abra `/abm/clientes` en una
ventana aparte (mismo comportamiento que el botón "Nuevo Cliente" preexistente,
`window.open('/abm/clientes', 'Nuevo Cliente')`), sin asignarla automáticamente al servicio de
sepelio actual.

#### Scenario: Crear una persona nueva
- **WHEN** el usuario hace click en "Crear nueva persona"
- **THEN** se abre `/abm/clientes` en una ventana nueva; la persona creada no queda asignada al
  servicio hasta que el usuario la seleccione explícitamente mediante "Limpiar"
