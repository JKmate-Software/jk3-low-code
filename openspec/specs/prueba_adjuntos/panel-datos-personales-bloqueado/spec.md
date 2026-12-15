# panel-datos-personales-bloqueado Specification

## Purpose

Panel de ejemplo "Datos personales" en `abm/pruebaAdjuntos`, con campos de solo lectura precargados
con valores ficticios, para seguir validando la UX del prototipo de perfil antes de llevarla a un
formulario real.

## Requirements

### Requirement: Panel "Datos personales" con campos bloqueados
El formulario `abm/pruebaAdjuntos` SHALL mostrar un panel con título "Datos personales" que
contiene 4 controles de tipo input -- Nombre, Alias, Email y Teléfono -- precargados con valores
ficticios y bloqueados para edición (solo lectura).

#### Scenario: Carga inicial del panel
- **WHEN** se abre `abm/pruebaAdjuntos`
- **THEN** se ve el panel "Datos personales" con los 4 campos (Nombre, Alias, Email, Teléfono)
  mostrando valores ficticios

#### Scenario: Los campos no son editables
- **WHEN** el usuario intenta editar cualquiera de los 4 campos del panel "Datos personales"
- **THEN** el control rechaza la edición (permanece en modo solo lectura)

### Requirement: Teléfono como control numérico
El control Teléfono del panel "Datos personales" SHALL ser de tipo numérico.

#### Scenario: Tipo de control del campo Teléfono
- **WHEN** se inspecciona el control Teléfono del panel "Datos personales"
- **THEN** su tipo es un control de entrada numérica, no texto libre

### Requirement: Panel a ancho completo
El panel "Datos personales" SHALL ocupar el ancho completo del formulario (`RESPONSIVE = col-12`).

#### Scenario: Ancho del panel
- **WHEN** se renderiza `abm/pruebaAdjuntos`
- **THEN** el panel "Datos personales" ocupa el 100% del ancho disponible (`col-12`)
