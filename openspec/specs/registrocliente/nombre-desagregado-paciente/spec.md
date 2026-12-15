# registrocliente/nombre-desagregado-paciente Specification

## Purpose

Define cómo el registro de paciente de telemedicina (`abm/registrocliente`) carga, valida, precarga y
persiste el nombre del paciente en cuatro partes separadas: primer nombre, segundo nombre, apellido
paterno y apellido materno.

## Requirements

### Requirement: El nombre se carga en cuatro campos
El formulario `abm/registrocliente` DEBE mostrar, al inicio y en lugar del control `NOMBRE`, cuatro
campos de texto en dos filas de `col-md-6`:

| Control | Título | Largo máximo | Obligatorio |
|---|---|---|---|
| `NOMBRE_SOLO` | Primer Nombre: | 60 | Sí |
| `NOMBRE_SOLO_DOS` | Segundo Nombre: | 60 | No |
| `APELLIDO_SOLO` | Apellido Paterno: | 40 | Sí |
| `APELLIDO_MATERNO_SOLO` | Apellido Materno: | 35 | No |

El control `NOMBRE` NO DEBE seguir apareciendo en el formulario.

#### Scenario: Disposición de los campos
- **WHEN** se abre `abm/registrocliente`
- **THEN** la primera fila muestra `NOMBRE_SOLO` y `NOMBRE_SOLO_DOS`, la segunda `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`, y `NRO_DOCUMENTO` aparece después de ellos

#### Scenario: Largo máximo
- **WHEN** el usuario escribe en `APELLIDO_MATERNO_SOLO` más de 35 caracteres
- **THEN** el campo no admite caracteres por encima de 35

### Requirement: Caracteres admitidos y mayúsculas
Los cuatro campos DEBEN admitir letras A-Z, espacio, ñ/Ñ, vocales acentuadas (á é í ó ú, también ü)
y retroceso, y NO DEBEN admitir dígitos ni otros símbolos. El texto DEBE quedar en mayúsculas
mientras se escribe.

#### Scenario: Nombre compuesto con ñ y acento
- **WHEN** el usuario escribe `maría josé` en `NOMBRE_SOLO` y `de la peña` en `APELLIDO_SOLO`
- **THEN** los campos muestran `MARÍA JOSÉ` y `DE LA PEÑA`

#### Scenario: Dígitos bloqueados
- **WHEN** el usuario presiona `5` en `APELLIDO_SOLO`
- **THEN** el carácter no se agrega al campo

### Requirement: Validación al continuar
Al presionar `bSiguiente`, el formulario DEBE impedir continuar y mostrar un `BSAlert` cuando falte
el primer nombre ("Debe indicar su primer nombre") o el apellido paterno ("Debe indicar su apellido
paterno"). El segundo nombre y el apellido materno son opcionales.

#### Scenario: Falta el apellido paterno
- **WHEN** `NOMBRE_SOLO` tiene valor, `APELLIDO_SOLO` está vacío y el usuario presiona `bSiguiente`
- **THEN** se muestra "Debe indicar su apellido paterno" y no se invoca `registroContinuar`

#### Scenario: Solo con los obligatorios
- **WHEN** se cargan `NOMBRE_SOLO` y `APELLIDO_SOLO`, quedan vacíos `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO`, y el resto de los obligatorios está completo
- **THEN** el formulario invoca `registroContinuar` y navega a `/abm/condicionesservicio`

### Requirement: Las cuatro partes viajan separadas al backend
El JSON `CLIENTE` que `bSiguiente` envía a `WebserviceJKMT.FuncionExterna('registroContinuar', ...)`
DEBE incluir `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO` con los
valores de los controles, y NO DEBE incluir `NOMBRE`.

#### Scenario: JSON enviado
- **WHEN** el usuario completa `JUAN` / `CARLOS` / `PEREZ` / `GOMEZ` y continúa
- **THEN** `CLIENTE` contiene `"NOMBRE_SOLO":"JUAN","NOMBRE_SOLO_DOS":"CARLOS","APELLIDO_SOLO":"PEREZ","APELLIDO_MATERNO_SOLO":"GOMEZ"` y no contiene la clave `NOMBRE`

### Requirement: Precarga de las partes del nombre
Al abrir el formulario, cada campo DEBE precargarse con la clave homónima de la sesión
`registro.CLIENTE`. Una parte nula o ausente DEBE quedar vacía, nunca con el texto `null`.
`PROC_GET_DATOS_CLIENTE_TELEMED` DEBE devolver `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y
`APELLIDO_MATERNO_SOLO` de `CLIENTES` además de las columnas que ya devuelve, que no cambian ni de
nombre ni de orden.

#### Scenario: Cliente con partes cargadas
- **WHEN** la sesión trae `NOMBRE_SOLO = 'JUAN'`, `APELLIDO_SOLO = 'PEREZ'` y `NOMBRE_SOLO_DOS = NULL`
- **THEN** `NOMBRE_SOLO` muestra `JUAN`, `APELLIDO_SOLO` muestra `PEREZ` y `NOMBRE_SOLO_DOS` queda vacío

#### Scenario: Cliente registrado antes del cambio
- **WHEN** la sesión trae `NOMBRE_SOLO = 'JUAN CARLOS PEREZ GOMEZ'` y `APELLIDO_SOLO = ''`
- **THEN** `NOMBRE_SOLO` muestra el nombre completo, `APELLIDO_SOLO` queda vacío y el usuario no puede continuar sin completarlo

### Requirement: Persistencia de las cuatro partes
`PROC_ACT_CLIENTE_TELEMED` DEBE aceptar, al final de su firma y con valor por defecto `NULL`, los
parámetros `NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO` y `ACTUALIZA_NOMBRES`. Cuando
`ACTUALIZA_NOMBRES = 1` DEBE grabar `CLIENTES.NOMBRE_SOLO_DOS` y `CLIENTES.APELLIDO_MATERNO_SOLO` con
los valores recibidos, guardando `NULL` cuando llegan vacíos o solo con espacios. Con cualquier otro valor DEBE dejarlos sin cambios. No DEBE
asignar `CLIENTES.NOMBRE`, que arma `TR_CLIENTES_NOMBRES`. El webservice `actClienteTelmed` DEBE
exponer los tres parámetros nuevos.

#### Scenario: Registro con bandera
- **WHEN** se invoca `actClienteTelmed` con `NOMBRE_SOLO='JUAN'`, `NOMBRE_SOLO_DOS='CARLOS'`, `APELLIDO_SOLO='PEREZ'`, `APELLIDO_MATERNO_SOLO='GOMEZ'` y `ACTUALIZA_NOMBRES=1`
- **THEN** `CLIENTES` queda con esas cuatro partes y `NOMBRE = 'PEREZ GOMEZ JUAN CARLOS'`

#### Scenario: Vaciar el segundo nombre
- **WHEN** un cliente con `NOMBRE_SOLO_DOS='CARLOS'` se graba con `ACTUALIZA_NOMBRES=1` y `NOMBRE_SOLO_DOS` vacío
- **THEN** `CLIENTES.NOMBRE_SOLO_DOS` queda `NULL` y `NOMBRE` ya no incluye `CARLOS` ni termina en espacio

#### Scenario: Consumidor existente sin bandera
- **WHEN** `abm/actualizardatos` invoca `actClienteTelmed` sin los parámetros nuevos, o `actualizar_cliente_loteria` llama al SP con sus 13 argumentos
- **THEN** la llamada funciona como antes y `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` del cliente no cambian

### Requirement: NOMBRE calculado con tope de 100 caracteres
`TR_CLIENTES_NOMBRES` (BEFORE INSERT OR UPDATE de `CLIENTES`) DEBE seguir armando `NOMBRE` como
apellido paterno, apellido materno, primer nombre y segundo nombre, separados por un solo espacio. Una parte
`NULL`, vacía o solo con espacios DEBE omitirse, sin dejar espacios dobles ni al principio o al
final. El resultado DEBE recortarse a los primeros 100 caracteres en lugar de fallar
por truncamiento.

#### Scenario: Nombre largo
- **WHEN** la suma de las cuatro partes con sus espacios supera 100 caracteres
- **THEN** la grabación no falla y `CLIENTES.NOMBRE` contiene los primeros 100 caracteres de la concatenación

#### Scenario: Nombre corto sin cambios
- **WHEN** las partes son `PEREZ` / `NULL` / `JUAN` / `NULL`
- **THEN** `CLIENTES.NOMBRE = 'PEREZ JUAN'`, igual que antes del cambio

#### Scenario: Partes vacías en lugar de NULL
- **WHEN** las partes son `PEREZ` / `''` / `JUAN` / `''`
- **THEN** `CLIENTES.NOMBRE = 'PEREZ JUAN'`, sin espacios dobles ni al final
