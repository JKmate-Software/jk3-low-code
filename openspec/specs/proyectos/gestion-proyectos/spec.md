# gestion-proyectos Specification

## Purpose

Permite dar de alta, modificar y consultar un `PROYECTOS` completo (cabecera, módulos y
verticales) desde el formulario web `abm/proyectos`, para que el Administrador de Proyectos
(`1002011598`) deje de depender de cabeceras cargadas a mano o incompletas.

## Requirements

### Requirement: Alta de proyecto con cabecera completa
El sistema SHALL permitir crear un registro de `PROYECTOS` desde el formulario `abm/proyectos`
completando `NOMBRE_PROYECTO`, `COD_CLIENTE`, los 6 referentes (`COD_USUARIO_LIDER_JKMATE`,
`COD_USUARIO_FUNCIONAL_JKMATE`, `COD_USUARIO_TECNICO_JKMATE`, `COD_USUARIO_LIDER_CLIENTE`,
`COD_USUARIO_FUNCIONAL_CLIENTE`, `COD_USUARIO_TECNICO_CLIENTE`), `FECHA_INICIO_ESTIMADA`,
`FECHA_FIN_ESTIMADA`, `DURACION_ESTIMADA`, `ESTADO_PROYECTO` y `PORCENT_AVANCE`. `COD_PROYECTO` lo
asigna el trigger `CRE_PROYECTOS` vía `GEN_PROYECTOS` y no se ingresa a mano.

#### Scenario: Alta exitosa con todos los campos de cabecera completos
- **WHEN** el usuario completa nombre, cliente, los 6 referentes, fechas estimadas, estado y avance,
  y confirma el alta
- **THEN** se crea el registro en `PROYECTOS` con `COD_PROYECTO` generado por `GEN_PROYECTOS` y el
  formulario pasa a modo consulta/modificación sobre el proyecto recién creado

#### Scenario: Cliente o referente inexistente
- **WHEN** el usuario ingresa un `COD_CLIENTE` o un código de usuario referente que no existe (estas
  columnas no tienen FK física en `PROYECTOS`)
- **THEN** el formulario rechaza el alta con un mensaje de validación explícito antes de llamar al
  webservice de alta, sin dejar guardar un proyecto con referencias inválidas

### Requirement: Modificación de proyecto existente
El sistema SHALL permitir modificar cualquier campo de la cabecera de un proyecto ya existente,
incluyendo `ESTADO_PROYECTO` y `PORCENT_AVANCE`, sin alterar su `COD_PROYECTO`.

#### Scenario: Actualización de estado y avance
- **WHEN** el usuario cambia `ESTADO_PROYECTO` de "En progreso" a "Finalizado" y ajusta
  `PORCENT_AVANCE` a 100 sobre un proyecto existente
- **THEN** el registro de `PROYECTOS` se actualiza con los nuevos valores y conserva su
  `COD_PROYECTO` original

### Requirement: Consulta de proyecto
El sistema SHALL permitir buscar y visualizar en modo solo lectura la cabecera completa de un
proyecto existente, junto con sus módulos y verticales asociados.

#### Scenario: Consulta de un proyecto con módulos y verticales cargados
- **WHEN** el usuario busca un proyecto existente
- **THEN** el formulario muestra su cabecera completa y las grillas `PROYECTOS_MODULOS` y
  `PROYECTOS_VERTICALES` con el detalle ya cargado para ese `COD_PROYECTO`

### Requirement: Gestión de módulos del proyecto
El sistema SHALL permitir agregar y quitar filas de `PROYECTOS_MODULOS` para el proyecto en edición,
cada una con su módulo, `COD_USUARIO_RESP_JKMATE` y `COD_USUARIO_DUENO_CLIENTE`.

#### Scenario: Agregar un módulo al proyecto
- **WHEN** el usuario agrega una fila a la grilla de módulos indicando el módulo, el responsable
  JKmate y el dueño cliente, y guarda
- **THEN** se inserta el registro correspondiente en `PROYECTOS_MODULOS` asociado al `COD_PROYECTO`
  del proyecto en edición

#### Scenario: Quitar un módulo del proyecto
- **WHEN** el usuario quita una fila ya guardada de la grilla de módulos y confirma el guardado
- **THEN** el registro correspondiente deja de estar asociado al proyecto en `PROYECTOS_MODULOS`

### Requirement: Gestión de verticales del proyecto
El sistema SHALL permitir agregar y quitar filas de `PROYECTOS_VERTICALES` para el proyecto en
edición, seleccionando `COD_VERTICAL` desde `VERTICALES_JKMATE`.

#### Scenario: Agregar una vertical al proyecto
- **WHEN** el usuario agrega una fila a la grilla de verticales eligiendo una vertical de
  `VERTICALES_JKMATE` y guarda
- **THEN** se inserta el registro correspondiente en `PROYECTOS_VERTICALES` asociado al
  `COD_PROYECTO` del proyecto en edición

### Requirement: Proyecto visible en el Administrador de Proyectos
El sistema SHALL exponer todo proyecto creado desde `abm/proyectos` en el combo de selección de
proyectos del formulario `1002011598` (Administrador de Proyectos), sin pasos manuales adicionales.

#### Scenario: Proyecto recién creado aparece en el combo del 1002011598
- **WHEN** se crea un proyecto nuevo desde `abm/proyectos`
- **THEN** ese proyecto aparece disponible para selección en el combo de proyectos del formulario
  `1002011598` en la siguiente consulta de ese combo
