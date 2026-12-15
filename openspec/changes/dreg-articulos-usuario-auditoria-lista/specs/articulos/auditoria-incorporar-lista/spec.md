## ADDED Requirements

### Requirement: Auditoría con usuario al incorporar un artículo a una lista
Al guardar desde "Incorporar Lista" el sistema SHALL registrar en `AUDITORIA_DET_LISTA_PRECIO`, por cada lista tildada, una fila con acción de inserción o modificación que incluya el código del usuario logueado.

#### Scenario: Incorporar el artículo a una lista nueva
- **WHEN** el usuario tilda una lista a la que el artículo no pertenece y guarda
- **THEN** se agrega el artículo a la lista
- **AND** la fila de auditoría de INSERCION tiene `COD_USUARIO` igual al usuario logueado

#### Scenario: Guardar una lista a la que el artículo ya pertenece
- **WHEN** el usuario deja tildada una lista que el artículo ya tenía y guarda
- **THEN** la fila de auditoría de MODIFICACION tiene `COD_USUARIO` igual al usuario logueado

### Requirement: Auditoría con usuario al quitar un artículo de una lista
Al destildar una lista y guardar, el sistema SHALL registrar la baja del artículo en esa lista con el código del usuario logueado.

#### Scenario: Quitar el artículo de una lista
- **WHEN** el usuario destilda una lista a la que el artículo pertenecía y guarda
- **THEN** el artículo deja de figurar en la lista
- **AND** la auditoría de la baja tiene `COD_USUARIO` igual al usuario logueado
