# titulo-perfil Specification

## Purpose

Darle a `abm/perfil_usuario_tickets` el mismo título/encabezado y breadcrumb de página que ya
tiene `abm/pruebaAdjuntos`, para que el usuario sepa en qué pantalla está al entrar.

## Requirements

### Requirement: Título "Perfil" visible al abrir el formulario
El formulario `abm/perfil_usuario_tickets` SHALL mostrar un control de título con el texto
"Perfil" arriba de todo, replicando el control `TITULO_PERFIL` (COD_TIPO_CONTROL=39) de
`abm/pruebaAdjuntos`.

#### Scenario: Usuario abre perfil_usuario_tickets
- **WHEN** un usuario abre `abm/perfil_usuario_tickets`
- **THEN** ve, antes del panel de foto de perfil, un título con el texto "Perfil"

### Requirement: Breadcrumb "Inicio > Perfil" visible al abrir el formulario
El formulario `abm/perfil_usuario_tickets` SHALL mostrar el breadcrumb "Inicio > Perfil" (vía
`setBreadcrumb()`, la misma función compartida de `plantilla.js` que ya usa `abm/pruebaAdjuntos`),
con "Inicio" como link a `/` y "Perfil" como ítem activo (sin link).

#### Scenario: Usuario abre perfil_usuario_tickets
- **WHEN** un usuario abre `abm/perfil_usuario_tickets`
- **THEN** ve el breadcrumb "Inicio > Perfil" arriba del formulario, con "Inicio" como link a `/`
