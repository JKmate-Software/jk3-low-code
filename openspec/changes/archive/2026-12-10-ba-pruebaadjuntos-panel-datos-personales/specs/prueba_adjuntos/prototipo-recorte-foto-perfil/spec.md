## ADDED Requirements

### Requirement: Panel de foto de perfil visible solo para administradores
El panel que contiene `#PERFIL_FOTO` en `abm/pruebaAdjuntos` SHALL mostrarse únicamente cuando
`_usuario.ES_ADMIN = 1`, y permanecer oculto para el resto de los usuarios.

#### Scenario: Usuario administrador ve el panel
- **WHEN** `_usuario.ES_ADMIN = 1` y se abre `abm/pruebaAdjuntos`
- **THEN** el panel que contiene `#PERFIL_FOTO` (opción "Foto de perfil") se muestra

#### Scenario: Usuario no administrador no ve el panel
- **WHEN** `_usuario.ES_ADMIN` es distinto de `1` y se abre `abm/pruebaAdjuntos`
- **THEN** el panel que contiene `#PERFIL_FOTO` permanece oculto

### Requirement: Panel de foto de perfil a ancho completo
El panel que contiene `#PERFIL_FOTO` SHALL ocupar el ancho completo del formulario
(`RESPONSIVE = col-12`).

#### Scenario: Ancho del panel de foto de perfil
- **WHEN** se renderiza `abm/pruebaAdjuntos` y el panel de `#PERFIL_FOTO` está visible
- **THEN** ese panel ocupa el 100% del ancho disponible (`col-12`)
