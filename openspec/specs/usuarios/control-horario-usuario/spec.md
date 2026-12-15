# usuarios/control-horario-usuario Specification

## Purpose

Indicar, usuario por usuario, quiénes deben registrar entrada y salida desde el sistema, con el flag
`USUARIOS.REQUIERE_CONTROL_HORARIO` editable desde el ABM [JK3] Usuarios. Es la base de la
funcionalidad de control de horarios.

## Requirements

### Requirement: Flag de control de horario por usuario
La tabla `USUARIOS` SHALL tener la columna `REQUIERE_CONTROL_HORARIO` con dominio `T_BOOLEAN_NULL`.
El valor `1` SHALL significar que el usuario requiere control de horario; `NULL` y `0` SHALL
significar lo mismo: no lo requiere. Agregar la columna MUST NOT cambiar el valor de los usuarios
existentes ni ningún otro campo de `USUARIOS`.

#### Scenario: Usuarios existentes al crear la columna
- **WHEN** se agrega `USUARIOS.REQUIERE_CONTROL_HORARIO` en una base donde no existía
- **THEN** todos los usuarios existentes quedan con `REQUIERE_CONTROL_HORARIO` en `NULL`

#### Scenario: Base donde la columna ya existe
- **WHEN** se ejecuta el script de alta de la columna en una base donde `USUARIOS.REQUIERE_CONTROL_HORARIO` ya existe
- **THEN** el script termina sin error y no modifica la columna ni sus valores

### Requirement: Check "Requiere control de horario" en el ABM de Usuarios
El formulario [JK3] Usuarios (`abm/usuarios`, `COD_PROCESO_SISTEMA` 1111111512) SHALL mostrar, en la
solapa "Configuraciones" (`100203077`), dentro del DIV de checks `10084208` y después del último check
existente, un control `INPUT CHECK` titulado "Requiere control de horario" ligado al campo
`REQUIERE_CONTROL_HORARIO`, con el mismo `RESPONSIVE` que los demás checks de ese DIV.

#### Scenario: Usuario con el flag en NULL
- **WHEN** se abre en [JK3] Usuarios un usuario con `REQUIERE_CONTROL_HORARIO` en `NULL`
- **THEN** el check "Requiere control de horario" aparece destildado

#### Scenario: Tildar y guardar
- **WHEN** se tilda "Requiere control de horario" en un usuario existente y se guarda
- **THEN** `USUARIOS.REQUIERE_CONTROL_HORARIO` queda en `1` y al reabrir el usuario el check aparece tildado

#### Scenario: Destildar y guardar
- **WHEN** se destilda "Requiere control de horario" en un usuario que lo tenía en `1` y se guarda
- **THEN** `USUARIOS.REQUIERE_CONTROL_HORARIO` queda en `0` y al reabrir el usuario el check aparece destildado

#### Scenario: Alta de usuario
- **WHEN** se da de alta un usuario nuevo en [JK3] Usuarios, con el check tildado o sin tildar
- **THEN** el alta se guarda sin error y `REQUIERE_CONTROL_HORARIO` refleja el estado del check

#### Scenario: El resto del ABM guarda igual que antes
- **WHEN** se modifica en un usuario existente otro check del DIV `10084208` (por ejemplo `REQUIERE_ARQUEO`) sin tocar el check nuevo
- **THEN** el cambio de ese otro campo se guarda como antes y `REQUIERE_CONTROL_HORARIO` conserva su valor
