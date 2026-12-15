# datagrid-clientes-usuarios Specification

## Purpose

Permite ver y gestionar, desde el ABM de Usuarios, qué clientes (tabla `CLIENTES`) están
relacionados a cada usuario (tabla `CLIENTES_USUARIOS`), sin salir del formulario.

## Requirements

### Requirement: Datagrid de clientes relacionados en el ABM de Usuarios
El formulario `abm/usuarios` (`1111111512-usuarios`) SHALL mostrar, para el usuario que se está
editando, un datagrid con `TABLA_ASOCIADA = CLIENTES_USUARIOS`, filtrado por el `COD_USUARIO` del
registro en edición.

#### Scenario: Usuario con clientes relacionados
- **WHEN** se abre en modo edición un registro de `USUARIOS` que tiene filas asociadas en
  `CLIENTES_USUARIOS`
- **THEN** el datagrid muestra una fila por cada `COD_CLIENTE` relacionado a ese `COD_USUARIO`

#### Scenario: Usuario sin clientes relacionados
- **WHEN** se abre en modo edición un registro de `USUARIOS` sin filas en `CLIENTES_USUARIOS`
- **THEN** el datagrid se muestra vacío, sin error

### Requirement: Alta de una relación cliente-usuario desde el datagrid
El datagrid SHALL permitir agregar una nueva fila seleccionando un `COD_CLIENTE` de `CLIENTES`
(columna visible, basada en `NOMBRE`), manteniendo `COD_USUARIO` oculto y fijo al usuario en
edición — mismo patrón que los datagrids de relación ya existentes en este formulario (ej.
`USUARIOS_ZONAS_COBRANZA`, `USUARIOS_PERFILES_SEGURIDAD`).

#### Scenario: Alta de relación nueva
- **WHEN** el usuario agrega una fila en el datagrid y selecciona un cliente por nombre
- **THEN** al grabar el formulario se persiste una fila en `CLIENTES_USUARIOS` con el
  `COD_CLIENTE` elegido y el `COD_USUARIO` del registro en edición

#### Scenario: No permite relación duplicada
- **WHEN** el usuario intenta agregar un `COD_CLIENTE` ya relacionado al mismo `COD_USUARIO`
- **THEN** el formulario respeta la clave primaria compuesta `(COD_CLIENTE, COD_USUARIO)` de
  `CLIENTES_USUARIOS` y no permite grabar la fila duplicada
