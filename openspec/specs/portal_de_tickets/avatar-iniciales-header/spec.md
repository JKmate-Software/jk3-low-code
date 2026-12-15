# portal_de_tickets / avatar-iniciales-header Specification

## Purpose

Define que el ícono de usuario del header de la Plantilla `Portal de Tickets` muestre las
iniciales del usuario logueado con el mismo estilo de avatar que ya usa el chat, en vez de un
ícono genérico.

## Requirements

### Requirement: El header muestra las iniciales del usuario logueado
El bloque `.contenedor-perfil` del header de la Plantilla `Portal de Tickets` (`plantilla.html`)
SHALL mostrar un círculo con las iniciales del usuario logueado y un fondo de color, calculadas con
la misma lógica que ya usa el chat de mensajes (`obtenerIniciales(alias)` sobre el nombre del
usuario, con el color de `COLOR_PERFIL_JK` del usuario), en reemplazo del ícono genérico
`<div class="icon-user">` actual.

#### Scenario: Usuario con nombre y color de perfil cargados
- **WHEN** se carga cualquier formulario que usa la Plantilla `Portal de Tickets` con un usuario
  logueado que tiene nombre y `COLOR_PERFIL_JK` asignados
- **THEN** el header muestra, en el lugar del ícono genérico actual, un círculo con las iniciales
  del usuario sobre un fondo del color de `COLOR_PERFIL_JK`, con el mismo estilo visual (tamaño,
  tipografía, forma) que el avatar usado en los mensajes del chat

### Requirement: Degradación sin datos de perfil
Si el usuario logueado no tiene `COLOR_PERFIL_JK` asignado, el círculo de iniciales del header
SHALL usar el mismo color de fondo por defecto que ya usa `construirMensaje` para ese caso
(`#3B82F6`), en vez de quedar sin fondo o con un color indefinido.

#### Scenario: Usuario sin color de perfil asignado
- **WHEN** el usuario logueado no tiene `COLOR_PERFIL_JK`
- **THEN** el círculo de iniciales del header se muestra con fondo `#3B82F6`
