# nombre-desagregado-paciente Specification

## Purpose

Define cómo `abm/actualizardatos`, en la rama sin `PRJ_PROMED`, muestra, valida, precarga y envía el
nombre del paciente en cuatro partes separadas: primer nombre, segundo nombre, apellido paterno y
apellido materno.

## Requirements

### Requirement: El nombre se edita en cuatro campos
Sin el precompilador `PRJ_PROMED`, `abm/actualizardatos` DEBE mostrar al inicio del panel
`CONTROL_FORM_10001708` cuatro campos de texto editables, en dos filas de `col-md-6`:

| Control | Título | Largo máximo | Obligatorio |
|---|---|---|---|
| `NOMBRE_SOLO` | Primer Nombre | 60 | Sí |
| `NOMBRE_SOLO_DOS` | Segundo Nombre | 60 | No |
| `APELLIDO_SOLO` | Apellido Paterno | 40 | Sí |
| `APELLIDO_MATERNO_SOLO` | Apellido Materno | 35 | No |

El control `NOMBRE_` NO DEBE verse en esa rama. Con `PRJ_PROMED`, el formulario DEBE comportarse como
antes de este cambio.

#### Scenario: Disposición de los campos
- **WHEN** se abre `abm/actualizardatos` sin `PRJ_PROMED`
- **THEN** la primera fila del panel muestra `NOMBRE_SOLO` y `NOMBRE_SOLO_DOS`, la segunda `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`, y `NOMBRE_` no se ve

#### Scenario: Largo máximo
- **WHEN** el usuario escribe en `APELLIDO_MATERNO_SOLO` más de 35 caracteres
- **THEN** el campo no admite caracteres por encima de 35

#### Scenario: Rama PROMED sin cambios
- **WHEN** se abre `abm/actualizardatos` con `PRJ_PROMED` y se guarda
- **THEN** el formulario manda a `actClienteTelmed` los mismos parámetros que antes del cambio, sin `NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO` ni `ACTUALIZA_NOMBRES`

### Requirement: Caracteres admitidos y mayúsculas
Los cuatro campos DEBEN admitir letras A-Z, espacio, ñ/Ñ y vocales acentuadas (á é í ó ú, también ü),
y NO DEBEN admitir dígitos ni otros símbolos, tampoco al pegar. El texto DEBE quedar en mayúsculas
mientras se escribe.

#### Scenario: Nombre compuesto con ñ y acento
- **WHEN** el usuario escribe `maría josé` en `NOMBRE_SOLO` y `de la peña` en `APELLIDO_SOLO`
- **THEN** los campos muestran `MARÍA JOSÉ` y `DE LA PEÑA`

#### Scenario: Dígitos bloqueados
- **WHEN** el usuario presiona `5` en `APELLIDO_SOLO`
- **THEN** el carácter no se agrega al campo

### Requirement: Precarga de las partes del nombre
Al abrir el formulario, cada campo DEBE precargarse con la columna homónima que devuelve el webservice
`getDatosClienteXDoc` (`PROC_GET_DATOS_CLIENTE_TELEMED`). Una parte nula DEBE quedar vacía, nunca con
el texto `null`.

#### Scenario: Cliente con las cuatro partes
- **WHEN** `getDatosClienteXDoc` devuelve `NOMBRE_SOLO = 'ELEANOR'`, `NOMBRE_SOLO_DOS = 'KAYLA'`, `APELLIDO_SOLO = 'BANNER'` y `APELLIDO_MATERNO_SOLO = 'BAKER'`
- **THEN** los cuatro campos muestran esos valores

#### Scenario: Cliente sin apellido cargado
- **WHEN** `getDatosClienteXDoc` devuelve `NOMBRE_SOLO = 'JUAN CARLOS PEREZ GOMEZ'` y `APELLIDO_SOLO = NULL`
- **THEN** `NOMBRE_SOLO` muestra el nombre completo y `APELLIDO_SOLO` queda vacío

### Requirement: Validación del nombre al guardar
Al presionar `btnguardar` sin `PRJ_PROMED`, el formulario DEBE impedir el guardado y mostrar un
`BSAlert` cuando falte el primer nombre ("Debe indicar su primer nombre") o el apellido paterno ("Debe
indicar su apellido paterno"). Un valor con solo espacios DEBE contar como vacío. Esta validación DEBE
correr también con el precompilador `PRJ_TRELEW`, aunque el resto de las validaciones siga sin
correr para ese precompilador.

#### Scenario: Falta el apellido paterno
- **WHEN** `NOMBRE_SOLO` tiene valor, `APELLIDO_SOLO` está vacío y el usuario presiona `btnguardar`
- **THEN** se muestra "Debe indicar su apellido paterno" y no se invoca `actClienteTelmed`

#### Scenario: Falta el primer nombre con PRJ_TRELEW
- **WHEN** con `PRJ_TRELEW`, `NOMBRE_SOLO` está vacío y el usuario presiona `btnguardar`
- **THEN** se muestra "Debe indicar su primer nombre" y no se invoca `actClienteTelmed`

#### Scenario: Solo con los obligatorios
- **WHEN** `NOMBRE_SOLO` y `APELLIDO_SOLO` tienen valor, `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` están vacíos, y el resto de las validaciones pasa
- **THEN** se invoca `actClienteTelmed`

### Requirement: Las cuatro partes se graban separadas
Sin `PRJ_PROMED`, al guardar, el formulario DEBE invocar `actClienteTelmed` con `NOMBRE_SOLO`,
`NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO` tomados de los cuatro campos, sin espacios
al inicio ni al final, y con `ACTUALIZA_NOMBRES = 1`. NO DEBE mandar el `NOMBRE` completo como
`NOMBRE_SOLO`. Una parte opcional vacía DEBE quedar `NULL` en `CLIENTES`.

#### Scenario: Grabación de las cuatro partes
- **WHEN** el usuario carga `JUAN` / `CARLOS` / `PEREZ` / `GOMEZ` y guarda
- **THEN** `CLIENTES` queda con `NOMBRE_SOLO = 'JUAN'`, `NOMBRE_SOLO_DOS = 'CARLOS'`, `APELLIDO_SOLO = 'PEREZ'`, `APELLIDO_MATERNO_SOLO = 'GOMEZ'` y `NOMBRE = 'PEREZ GOMEZ JUAN CARLOS'`

#### Scenario: Guardar sin tocar el nombre no lo altera
- **WHEN** un cliente con `BANNER` / `BAKER` / `ELEANOR` / `KAYLA` solo cambia su teléfono y guarda
- **THEN** las cuatro partes no cambian y `NOMBRE` sigue siendo `BANNER BAKER ELEANOR KAYLA`, sin partes repetidas

#### Scenario: Vaciar el segundo nombre
- **WHEN** un cliente con `NOMBRE_SOLO_DOS = 'CARLOS'` vacía `NOMBRE_SOLO_DOS` y guarda
- **THEN** `CLIENTES.NOMBRE_SOLO_DOS` queda `NULL` y `NOMBRE` ya no incluye `CARLOS` ni termina en espacio
