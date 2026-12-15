# componente-avatar-circular-compartido Specification

## Purpose

Centralizar en `plantilla.js` (Plantilla "Portal de Tickets") el armado del HTML de un avatar
circular de usuario (iniciales+color o foto de perfil), para que cualquier formulario del portal lo
reutilice sin duplicar la lógica de render que hoy está copiada en varios formularios.

## Requirements

### Requirement: Función compartida de avatar circular
`plantilla.js` SHALL exponer una función `construirAvatarUsuario(tamano, fondo, nombreUsuario)` que
devuelve el HTML de un avatar circular, invocable desde el JS de eventos de cualquier formulario del
Portal de Tickets (la plantilla ya se carga en todos ellos). El parámetro `nombreUsuario` recibe el
**nombre completo** del usuario tal como lo devuelve el proc (ej. "Bautista Rodriguez"), no iniciales
ya calculadas -- `construirAvatarUsuario` las deriva internamente reutilizando
`toastNotifIniciales(nombre)`, ya existente en el mismo `plantilla.js`.

#### Scenario: Formulario del portal invoca la función compartida
- **WHEN** el JS de eventos de un formulario del Portal de Tickets llama a
  `construirAvatarUsuario(1, usuario.fondoIMG ? usuario.fondoIMG : usuario.fondoColor, usuario.nombreCompleto)`
- **THEN** la función devuelve el string HTML del avatar circular (con las iniciales ya derivadas del
  nombre completo), sin requerir que ese formulario implemente su propia lógica de armado de avatar
  ni de cálculo de iniciales

### Requirement: Detección automática de color vs. foto de perfil
`construirAvatarUsuario` SHALL decidir sola, según el valor recibido en `fondo`, si debe pintar un
círculo de color con iniciales o un círculo con una imagen de fondo: un valor que arranca con `#`
(color hexadecimal, válido o no) se trata como color; cualquier otro valor no vacío se trata como
URL/ruta de imagen.

#### Scenario: Fondo es un color hexadecimal válido
- **WHEN** se invoca `construirAvatarUsuario(tamano, "#3B82F6", "Juan Perez")`
- **THEN** el HTML devuelto pinta el círculo con `background-color: #3B82F6` y muestra las iniciales
  `JP` (derivadas de "Juan Perez" vía `toastNotifIniciales`) superpuestas, sin incluir ninguna imagen

#### Scenario: Fondo es un color hexadecimal con formato inválido
- **WHEN** se invoca `construirAvatarUsuario(tamano, "#asda", "Juan Perez")`
- **THEN** el HTML devuelto igual trata el valor como color de fondo (`background-color: #asda`) y
  muestra las iniciales `JP` superpuestas, en vez de fallar o caer al modo imagen

#### Scenario: Fondo es una URL de imagen
- **WHEN** se invoca `construirAvatarUsuario(tamano, "/uploads/perfiles/170421-foto.jpg", "Juan Perez")`
- **THEN** el HTML devuelto muestra esa imagen dentro del círculo (recorte `object-fit: cover`) y no
  muestra las iniciales

#### Scenario: Fondo viene vacío
- **WHEN** se invoca `construirAvatarUsuario(tamano, "", "Juan Perez")` o con `fondo` `null`/`undefined`
- **THEN** el HTML devuelto pinta el círculo con el color por defecto `#3B82F6` y muestra las
  iniciales `JP` superpuestas

### Requirement: Tamaños predefinidos pixel-a-pixel con los usos de referencia
`construirAvatarUsuario` SHALL soportar 3 valores de `tamano` (`1`, `2`, `3`), cada uno con un
diámetro de círculo y tamaño de fuente de iniciales fijos, que coinciden exactamente con los 3 usos
de referencia ya existentes en el sistema.

#### Scenario: Tamaño 1 — avatar chico de card kanban
- **WHEN** se invoca `construirAvatarUsuario(1, fondo, nombreUsuario)`
- **THEN** el círculo resultante mide 30px de diámetro con las iniciales en 12px de font-size

#### Scenario: Tamaño 2 — avatar de chat de detalleTicket/detalleTicketInterno
- **WHEN** se invoca `construirAvatarUsuario(2, fondo, nombreUsuario)`
- **THEN** el círculo resultante mide 38px de diámetro con las iniciales en 12px de font-size,
  igual que el avatar de chat en `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`

#### Scenario: Tamaño 3 — avatar grande de perfil (pruebaAdjuntos)
- **WHEN** se invoca `construirAvatarUsuario(3, fondo, nombreUsuario)`
- **THEN** el círculo resultante mide 64px de diámetro con las iniciales en 22px de font-size, igual
  que `#PERFIL_FOTO_AVATAR_WRAP` / `.perfil-foto-avatar-placeholder` en
  `170421180-pruebaAdjuntos/form.html`

### Requirement: No interferir con el resto de `plantilla.js`
Agregar `construirAvatarUsuario` a `plantilla.js` SHALL no alterar el comportamiento de ninguna otra
función ya cargada por la plantilla (campanita de notificaciones, sidebar, paleta de prioridades,
avatar del header existente, cache de color de perfil, etc.).

#### Scenario: Funcionalidad existente de la plantilla sigue intacta
- **WHEN** se compila y recarga cualquier formulario del Portal de Tickets tras agregar
  `construirAvatarUsuario` a `plantilla.js`
- **THEN** la campanita de notificaciones, el sidebar, la paleta de prioridades y el avatar del
  header existente (`portal_de_tickets/avatar-iniciales-header`) siguen funcionando exactamente igual
  que antes del cambio
