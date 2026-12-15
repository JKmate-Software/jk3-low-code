# foto-perfil-solo-admin Specification

## Purpose

Evitar que usuarios sin rol admin vean/editen la foto de perfil del usuario, ya que esa sección
expone una funcionalidad que solo debería gestionar un administrador. Todo usuario (admin o no)
puede entrar a `abm/perfil_usuario_tickets` igual — no se restringe el acceso al formulario ni la
opción "Perfil" del menú, solo se oculta la sección "Foto de perfil" dentro del formulario.

## Requirements

### Requirement: Sección "Foto de perfil" visible solo para admin
La sección "Foto de perfil" (control `PERFIL_FOTO` y su modal de carga/recorte) SHALL ser visible
únicamente cuando el usuario logueado tiene `_usuario.ES_ADMIN === 1` (mismo criterio que usa
`misTareas/icono-perfil-condicional-admin`). El título "Perfil" y el panel "Datos del usuario"
siguen visibles para cualquier usuario, sea o no admin.

#### Scenario: Usuario admin ve la sección Foto de perfil
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre `abm/perfil_usuario_tickets`
- **THEN** ve la sección "Foto de perfil" con su avatar y la opción de editarla

#### Scenario: Usuario no admin no ve la sección Foto de perfil
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` abre `abm/perfil_usuario_tickets`
- **THEN** no ve la sección "Foto de perfil", pero sí ve el título "Perfil" y el panel "Datos del
  usuario" con sus datos reales

### Requirement: Opción "Perfil" del menú visible para todos
La opción "Perfil" del menú (sidebar del Portal de Tickets) SHALL permanecer visible para
cualquier usuario logueado, sin condicionarla por `ES_ADMIN` — cualquier usuario puede entrar al
formulario para ver/editar sus propios datos.

#### Scenario: Usuario no admin ve igual la opción Perfil en el menú
- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` ve el menú
- **THEN** la opción "Perfil" aparece igual que para un usuario admin
