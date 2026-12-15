## Purpose

Define cómo debe comportarse el ingreso del número de documento de cada
integrante/beneficiario en `abm/crm_paso3`, asegurando que un valor compuesto solo por
espacios en blanco nunca se acepte como número de documento válido.

## ADDED Requirements

### Requirement: El input de número de documento descarta espacios en blanco
El input `NRO_DOCUMENTO${i}` de `abm/crm_paso3` (evento `FORM_SCRIPTS`, función que arma el
formulario de cada integrante) SHALL eliminar cualquier carácter de espacio en blanco a
medida que el usuario lo ingresa, de modo que nunca quede almacenado en el campo un valor
compuesto exclusivamente por espacios ni con espacios sueltos.

#### Scenario: Usuario intenta tipear solo espacios
- **WHEN** el usuario, con el foco en `NRO_DOCUMENTO${i}`, presiona la barra espaciadora
  (sin haber tipeado ningún otro carácter)
- **THEN** el input permanece vacío (no se inserta el espacio)

#### Scenario: Usuario pega un valor con espacios
- **WHEN** el usuario pega en `NRO_DOCUMENTO${i}` un texto como `" 123 456 "`
- **THEN** el input queda con el valor `"123456"` (espacios eliminados)

### Requirement: La validación de obligatoriedad usa el valor recortado
La función `guardarPersona()` (`eventos/1002011661-FORM_SCRIPTS.js`) SHALL evaluar la
obligatoriedad del campo `NRO_DOCUMENTO${i}` sobre el valor con `trim()` aplicado, no sobre
el valor crudo del input, de forma que un valor de solo espacios se trate como campo vacío.

#### Scenario: Campo con solo espacios se trata como vacío
- **WHEN** `NRO_DOCUMENTO${i}` es obligatorio (`esCampoObligatorio` devuelve verdadero) y su
  valor, luego de `trim()`, es `""`
- **THEN** `guardarPersona()` muestra el mensaje "Debe ingresar nro de documento para cada
  persona.", enfoca el input y no continúa el guardado

### Requirement: La detección de documento duplicado entre integrantes usa el valor recortado
La comparación de `NRO_DOCUMENTO${i}` contra los documentos ya cargados de otros
integrantes, dentro de `guardarPersona()`, SHALL realizarse sobre valores recortados
(`trim()`) de ambos lados de la comparación.

#### Scenario: Documentos con espacios perimetrales se detectan como duplicados
- **WHEN** el integrante `0` tiene cargado `NRO_DOCUMENTO0 = "30123456"` y el usuario ingresa
  en `NRO_DOCUMENTO1` un valor que recortado es igual a `"30123456"`
- **THEN** `guardarPersona()` muestra el mensaje "El nro de documento del cliente ya fue
  cargado para otro beneficiario dentro de esta solicitud." y no continúa el guardado

### Requirement: El valor enviado a guardar llega recortado
Al armar los `parametros` que se envían al webservice `ws_crm_agregar_beneficiario`
(ejecuta `PROC_INSERT_PRE_CONFIG_CLI_JK3`), `parametros.NRO_DOCUMENTO` SHALL contener el
valor de `NRO_DOCUMENTO${i}` con `trim()` aplicado.

#### Scenario: Guardado de un integrante con documento válido
- **WHEN** se ejecuta el guardado de un integrante cuyo `NRO_DOCUMENTO${i}` es
  `"30123456"` (sin espacios, tras el filtro de ingreso)
- **THEN** `parametros.NRO_DOCUMENTO` enviado a `ws_crm_agregar_beneficiario` es
  `"30123456"`
