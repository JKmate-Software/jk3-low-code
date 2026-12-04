# confirmacion-integrantes-clientes Specification

## Purpose

Define cómo `PROC_ACT_CLIENTES_PRE_CONFIG` graba en `CLIENTES` y `DOMICILIOS` a los integrantes de una solicitud (`PRE_CONFIG_CLIENTE`) al confirmarla: nombre completo en sus cuatro partes, domicilio principal con campos de calle y domicilio laboral solo cuando se cargaron datos laborales.

## Requirements

### Requirement: Alta de cliente con las cuatro partes del nombre
Cuando `PROC_ACT_CLIENTES_PRE_CONFIG` da de alta un cliente (fila de `PRE_CONFIG_CLIENTE` con `COD_CLIENTE_EXISTENTE = 0`), el sistema SHALL grabar en `CLIENTES` `NOMBRE_SOLO` (desde `PRE_CONFIG_CLIENTE.NOMBRE`), `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` (desde `PRE_CONFIG_CLIENTE.APELLIDO`, hasta 40 caracteres) y `APELLIDO_MATERNO_SOLO`, de modo que `TR_CLIENTES_NOMBRES` arme `CLIENTES.NOMBRE` con las cuatro partes.

#### Scenario: Alta con segundo nombre y apellido materno
- **WHEN** `PROC_ACT_CLIENTES_PRE_CONFIG` procesa una fila con `COD_CLIENTE_EXISTENTE = 0`, `NOMBRE = 'JUAN'`, `NOMBRE_SOLO_DOS = 'CARLOS'`, `APELLIDO = 'PEREZ'`, `APELLIDO_MATERNO_SOLO = 'LOPEZ'`
- **THEN** el registro nuevo de `CLIENTES` queda con `NOMBRE_SOLO = 'JUAN'`, `NOMBRE_SOLO_DOS = 'CARLOS'`, `APELLIDO_SOLO = 'PEREZ'`, `APELLIDO_MATERNO_SOLO = 'LOPEZ'` y `NOMBRE = 'PEREZ LOPEZ JUAN CARLOS'`

#### Scenario: Alta sin segundo nombre ni apellido materno
- **WHEN** la fila tiene `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` en NULL
- **THEN** `CLIENTES.NOMBRE` queda como `APELLIDO NOMBRE`, sin espacios sobrantes

#### Scenario: Apellido de más de 20 caracteres
- **WHEN** la fila trae un `APELLIDO` de 30 caracteres
- **THEN** `CLIENTES.APELLIDO_SOLO` guarda los 30 caracteres completos (se recorta recién a partir de 40)

### Requirement: Campos de calle en el domicilio principal
Al dar de alta o actualizar un cliente, el sistema SHALL copiar `TIPO_CALLE`, `CALLE_1`, `CALLE_2`, `LETRA_CALLE_1`, `LETRA_CALLE_2`, `COMPLEMENTO_CALLE_1` y `COMPLEMENTO_CALLE_2` de `PRE_CONFIG_CLIENTE` al registro de `DOMICILIOS` que se crea como domicilio principal (`CLIENTES.COD_DOMICILIO`), salvo en el domicilio de extranjero (`COD_LOCALIDAD = -1`).

#### Scenario: Alta con campos de calle cargados
- **WHEN** una fila de alta trae `TIPO_CALLE = 'CARRERA'`, `CALLE_1 = '45'`, `LETRA_CALLE_1 = 'B'`
- **THEN** el `DOMICILIOS` principal del cliente nuevo tiene esos mismos valores en `TIPO_CALLE`, `CALLE_1` y `LETRA_CALLE_1`

#### Scenario: Actualización de cliente existente con campos de calle
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` trae campos de calle cargados
- **THEN** el nuevo `DOMICILIOS` principal asignado al cliente tiene esos valores

### Requirement: Domicilio principal con o sin barrio
El sistema SHALL grabar el domicilio principal con `COD_BARRIO` cuando la fila trae barrio, y con `COD_LOCALIDAD` cuando no lo trae. En ambos casos `DOMICILIOS.DIRECCION` SHALL armarse con el formato vigente (alta: `CALLE, DOMICILIO, ALTURA - BARRIO - LOCALIDAD`; actualización: `CALLE, <texto del domicilio>, ALT ALTURA - BARRIO - LOCALIDAD`), recortado a 100 caracteres, y la localidad SHALL tomarse del barrio si existe o de `COD_LOCALIDAD` si no. En la actualización, el texto del domicilio (que también va a `DOMICILIOS.OBSERVACIONES`) SHALL ser `PRE_CONFIG_CLIENTE.DOMICILIO`, o `PRE_CONFIG_CLIENTE.OBSERVACIONES` si `DOMICILIO` viene NULL o vacío.

#### Scenario: Cliente existente con DOMICILIO y sin OBSERVACIONES
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` trae `DOMICILIO = 'COLOMBIA 401 CASI JAMAICA'` y `OBSERVACIONES` NULL
- **THEN** el nuevo `DOMICILIOS` principal tiene `OBSERVACIONES = 'COLOMBIA 401 CASI JAMAICA'` y `DIRECCION` contiene ese texto

#### Scenario: Cliente existente con DOMICILIO vacío
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` trae `DOMICILIO = ''` y `OBSERVACIONES = 'CASA ESQUINA'`
- **THEN** el nuevo `DOMICILIOS` principal usa `'CASA ESQUINA'` como texto del domicilio

#### Scenario: Cliente existente sin barrio
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` trae `COD_BARRIO` en 0 o NULL y `COD_LOCALIDAD` cargado
- **THEN** el nuevo `DOMICILIOS` principal tiene `COD_LOCALIDAD` cargado, `COD_BARRIO` en NULL y `DIRECCION` no nula, con el nombre de esa localidad

#### Scenario: Alta con barrio
- **WHEN** una fila de alta trae `COD_BARRIO` cargado
- **THEN** el `DOMICILIOS` principal tiene `COD_BARRIO` cargado y `DIRECCION` termina en `- <barrio> - <localidad del barrio>`

#### Scenario: Integrantes sucesivos no heredan datos de calle
- **WHEN** en la misma solicitud un integrante trae calle y barrio y el siguiente no trae ninguno de los dos
- **THEN** la `DIRECCION` del segundo no contiene la calle ni el barrio del primero

### Requirement: Domicilio laboral solo con datos laborales
El sistema SHALL crear el domicilio laboral (`CLIENTES.COD_DOMICILIO_LABORAL`) solo si la fila de `PRE_CONFIG_CLIENTE` trae al menos uno de estos datos: `COD_BARRIO_LABORAL`, `COD_CALLE_LABORAL` o `ALTURA_LABORAL` distintos de NULL y de 0, o `DOMICILIO_LABORAL` o `DEPARTAMENTO_LABORAL` distintos de NULL y no vacíos después de `TRIM`. Sin esos datos, el alta SHALL dejar `COD_DOMICILIO_LABORAL` en NULL y la actualización SHALL conservar el `COD_DOMICILIO_LABORAL` que ya tenía el cliente.

#### Scenario: Alta sin datos laborales (macro CRMPIDELAB apagada)
- **WHEN** una fila de alta tiene `COD_BARRIO_LABORAL = 0`, `COD_CALLE_LABORAL = 0`, `ALTURA_LABORAL` NULL, `DOMICILIO_LABORAL = ''` y `DEPARTAMENTO_LABORAL` NULL
- **THEN** no se inserta ningún `DOMICILIOS` laboral y `CLIENTES.COD_DOMICILIO_LABORAL` queda en NULL

#### Scenario: Valores solo con espacios
- **WHEN** `DOMICILIO_LABORAL = '   '` y el resto de los datos laborales está vacío o en 0
- **THEN** no se crea el domicilio laboral

#### Scenario: Alta con datos laborales
- **WHEN** una fila de alta trae `COD_CALLE_LABORAL` y `ALTURA_LABORAL` cargados
- **THEN** se inserta un `DOMICILIOS` laboral con esos datos y `CLIENTES.COD_DOMICILIO_LABORAL` apunta a él

#### Scenario: Actualización sin datos laborales conserva el existente
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` no trae datos laborales y el cliente ya tiene `COD_DOMICILIO_LABORAL = 500`
- **THEN** `CLIENTES.COD_DOMICILIO_LABORAL` sigue en 500 y no se inserta un domicilio laboral nuevo

#### Scenario: Actualización con datos laborales
- **WHEN** una fila con `COD_CLIENTE_EXISTENTE <> 0` trae `DOMICILIO_LABORAL = 'OFICINA CENTRAL'`
- **THEN** se inserta un `DOMICILIOS` laboral nuevo con esos datos y `CLIENTES.COD_DOMICILIO_LABORAL` apunta a él

### Requirement: Comportamiento existente preservado
El sistema SHALL mantener sin cambios: el filtro de integrantes por `ES_AGREGADO_CRM`, el traspaso de persona y teléfono de referencia, la sincronización de datos de mascota, el historial `HIST_CONFIG_CLI_CAMBIO` con PRJ_COL_JDPAZ, el domicilio de extranjero (`COD_LOCALIDAD = -1`), la asignación del titular en `CONFIG_CUOTAS_PER_TEMP`, `CONFIG_CUOTA_PER_CLI_TEMP` y `CONFIG_CLIENTE_SERV_ADIC_TEMP`, y el registro de `MENSAJE` de agregados con `PROC_GUARDAR_MENSCLI_AGREGADO`. La firma SHALL seguir siendo un único parámetro de entrada `COD_CONFIGURACION INTEGER`, sin salidas, y el SP no SHALL insertar alertas de baja en `MENSAJES_CLIENTES`.

#### Scenario: Agregado con mensaje
- **WHEN** se confirma una solicitud cuyo integrante tiene `PRE_CONFIG_CLIENTE.MENSAJE` cargado
- **THEN** se registra el mensaje al titular mediante `PROC_GUARDAR_MENSCLI_AGREGADO`, igual que antes del cambio

#### Scenario: Integrante dado de baja
- **WHEN** se confirma una solicitud con un integrante con `BAJA = 1` y `FECHA_SALIDA` futura
- **THEN** no se inserta ninguna fila de categoría `ALERTA VIGENCIA EXEPAZ` en `MENSAJES_CLIENTES`
