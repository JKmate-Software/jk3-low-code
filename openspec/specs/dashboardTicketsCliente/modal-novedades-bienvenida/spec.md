# modal-novedades-bienvenida Specification

## Purpose

Guía al cliente que ingresa al dashboard con una modal de bienvenida tipo onboarding, mostrada
automáticamente una única vez por login, para orientarlo sobre cómo usar el portal sin repetirse en
cada visita dentro de la misma sesión.

## Requirements

### Requirement: Apertura automática en el primer ingreso tras login
El formulario `dashboardTicketsCliente` SHALL abrir automáticamente, en su evento `onLoad`, la modal
"Novedades" la primera vez que el cliente entra al dashboard después de loguearse, y SHALL omitir esa
apertura automática en ingresos posteriores dentro del mismo login.

#### Scenario: Primer ingreso al dashboard tras loguearse
- **WHEN** el cliente se loguea y es redirigido a `dashboardTicketsCliente` por primera vez en ese
  login
- **THEN** la modal "Novedades" se abre automáticamente mostrando el slide 1

#### Scenario: Reingreso al dashboard sin volver a loguearse
- **WHEN** el cliente cierra la modal "Novedades" (con "Omitir" o "Finalizar") y vuelve a entrar a
  `dashboardTicketsCliente` sin haber cerrado sesión ni vuelto a loguearse
- **THEN** la modal "Novedades" no se abre automáticamente

#### Scenario: Nuevo login tras haber visto la modal
- **WHEN** el cliente cierra sesión, vuelve a loguearse y es redirigido a `dashboardTicketsCliente`
- **THEN** la modal "Novedades" se abre automáticamente de nuevo, mostrando el slide 1

### Requirement: Carrusel de 3 slides con contenido fijo
La modal "Novedades" SHALL mostrar un carrusel de 3 slides, cada uno con un video de YouTube embebido
(`HTMLBOX`, ancho 100% del contenedor y bordes redondeados), un título en negrita, una descripción y
un indicador de 3 dots donde el dot del slide actual se distingue visualmente de los otros dos.

#### Scenario: Contenido del slide 1
- **WHEN** se muestra el slide 1 del carrusel
- **THEN** el título es "Bienvenida a la nueva plataforma", la descripción es "Un recorrido por el
  ingreso al sistema, el panel de inicio y sus principales secciones.", el video embebido es
  `https://youtu.be/jER88ZDGqvw?si=fG9PBnQpki3DQRZb` y el primer dot aparece activo

#### Scenario: Contenido del slide 2
- **WHEN** se muestra el slide 2 del carrusel
- **THEN** el título es "Cómo cargar un ticket", la descripción es "Como registrar una nueva solicitud
  o reportar un problema desde la plataforma.", el video embebido es (por ahora, mismo link
  hardcodeado) `https://youtu.be/jER88ZDGqvw?si=fG9PBnQpki3DQRZb` y el segundo dot aparece activo

#### Scenario: Contenido del slide 3
- **WHEN** se muestra el slide 3 del carrusel
- **THEN** el título es "Cómo consultar tus tickets", la descripción es "Como hacer seguimiento del
  estado de las solicitudes ya registradas.", el video embebido es (por ahora, mismo link
  hardcodeado) `https://youtu.be/jER88ZDGqvw?si=fG9PBnQpki3DQRZb` y el tercer dot aparece activo

### Requirement: Navegación entre slides y cierre de la modal
La modal "Novedades" SHALL mostrar un botón primario que dice "Siguiente" en los slides 1 y 2 (avanza
al slide siguiente actualizando título, descripción, video y dots) y "Finalizar" en el slide 3 (cierra
la modal); y SHALL mostrar en todo momento un botón secundario "Omitir" que cierra la modal desde
cualquier slide.

#### Scenario: Avanzar de slide con "Siguiente"
- **WHEN** el cliente hace click en "Siguiente" estando en el slide 1 o en el slide 2
- **THEN** el carrusel avanza al slide siguiente, actualizando título, descripción, video y el dot
  activo

#### Scenario: Cerrar la modal con "Finalizar" en el último slide
- **WHEN** el cliente hace click en "Finalizar" estando en el slide 3
- **THEN** la modal "Novedades" se cierra y queda marcada como vista para el login actual

#### Scenario: Cerrar la modal con "Omitir" en cualquier slide
- **WHEN** el cliente hace click en "Omitir", estando en el slide 1, 2 o 3
- **THEN** la modal "Novedades" se cierra y queda marcada como vista para el login actual
