## Purpose

Registrar las visaciones autorizadas con la orden incompleta (excepciones) y mostrarle al visador, al
momento de visar, cuántas excepciones ya recibió el beneficiario y cuáles fueron.

## ADDED Requirements

### Requirement: Marcar la visación como excepción por orden incompleta
La Ficha de Visaciones SHALL ofrecer el check `chkExcepcionOrdenIncompleta` ("Excepción por orden
incompleta") debajo de `txtObsInterna`, que marca la visación completa y no un artículo puntual.
Cualquier usuario que pueda visar SHALL poder tildarlo.

#### Scenario: El visador tilda el check y guarda
- **WHEN** el visador tilda `chkExcepcionOrdenIncompleta`, completa `txtObsInterna` y guarda la visación
- **THEN** la visación queda registrada como excepción (`VISACIONES.ES_EXCEPCION = 1`)

#### Scenario: Visación sin excepción
- **WHEN** el visador guarda una visación con el check sin tildar
- **THEN** la visación queda registrada con `ES_EXCEPCION = 0`

#### Scenario: Usuario sin permisos especiales
- **WHEN** un usuario cualquiera que visa abre la ficha
- **THEN** el check está disponible para él sin ninguna condición adicional

### Requirement: Observación interna obligatoria en una excepción
Cuando el check de excepción está tildado, la observación interna (`txtObsInterna`) SHALL ser
obligatoria y ser el lugar donde se indica el motivo, sin campo aparte. La regla MUST validarse en el
formulario y también al insertar la visación en la base.

#### Scenario: Excepción sin observación interna en el formulario
- **WHEN** el visador tilda el check, deja `txtObsInterna` vacía (o solo con espacios) y guarda
- **THEN** el formulario muestra un aviso y no guarda la visación

#### Scenario: Excepción sin observación interna que llega a la base
- **WHEN** la inserción de la visación se invoca con `ES_EXCEPCION = 1` y `OBS_INTERNA` nula o vacía
- **THEN** la base devuelve `RESULTADO = -1` con un mensaje claro y no se crea ni la visación ni su comprobante

#### Scenario: Visación sin excepción y sin observación interna
- **WHEN** el visador guarda con el check sin tildar y `txtObsInterna` vacía
- **THEN** la visación se guarda como siempre

### Requirement: Compatibilidad con quienes no envían la excepción
Los consumidores existentes de los SP de inserción de visaciones que no envían `ES_EXCEPCION` SHALL
seguir funcionando sin cambios y sus visaciones SHALL quedar con `ES_EXCEPCION = 0`.

#### Scenario: Inserción sin el parámetro de excepción
- **WHEN** otro formulario inserta una visación sin enviar `ES_EXCEPCION` (ausente o nulo)
- **THEN** la visación se guarda con `ES_EXCEPCION = 0` y no se exige observación interna

### Requirement: Resumen de excepciones del beneficiario
La Ficha de Visaciones SHALL mostrar una sección informativa "Excepciones", en una sola línea, debajo
de Observaciones y Observaciones Interna, junto al check, sin desplazar hacia abajo la sección Datos de
Artículo. Para el beneficiario que se está visando SHALL mostrar la cantidad total de excepciones y la
fecha de la última excepción otorgada.

#### Scenario: Beneficiario con excepciones previas
- **WHEN** se carga un beneficiario con 3 visaciones marcadas como excepción
- **THEN** la sección muestra cantidad 3 y la fecha (DD/MM/AAAA) de la más reciente de ellas

#### Scenario: Beneficiario sin excepciones
- **WHEN** se carga un beneficiario sin visaciones marcadas como excepción
- **THEN** la sección muestra cantidad 0 y la fecha vacía

#### Scenario: Se limpia o cambia el beneficiario
- **WHEN** el visador limpia el formulario o carga otro beneficiario
- **THEN** el check queda destildado y el resumen refleja al nuevo beneficiario (o queda en 0 y vacío si no hay ninguno)

### Requirement: Criterio de conteo de excepciones
El conteo y la última fecha SHALL calcularse por código de cliente de la visación (`COD_CLIENTE`), no
por carnet ni por plan, y SHALL excluir las visaciones anuladas, es decir aquellas cuyo comprobante
tiene `ANULADO = 1`.

#### Scenario: Visación anulada
- **WHEN** una visación marcada como excepción tiene su comprobante anulado
- **THEN** no se cuenta ni cuenta para la fecha de la última excepción ni aparece en el detalle

#### Scenario: Mismo cliente con distintos carnets o planes
- **WHEN** el mismo código de cliente tiene excepciones bajo distintos carnets o planes
- **THEN** todas se suman en la misma cantidad

### Requirement: Detalle de excepciones del beneficiario
La sección Excepciones SHALL incluir un botón que despliegue el detalle de las excepciones del
beneficiario con, para cada una, el código de visación, la fecha de visación, el prestador, el artículo
y la observación interna.

#### Scenario: Ver el detalle
- **WHEN** el visador pulsa el botón de detalle de un beneficiario con excepciones
- **THEN** se muestra una fila por excepción no anulada con código de visación, fecha, prestador, artículo y observación interna

#### Scenario: Detalle sin excepciones
- **WHEN** el visador pulsa el botón de detalle de un beneficiario sin excepciones
- **THEN** el detalle se muestra vacío, sin error

#### Scenario: Falla la consulta del resumen o del detalle
- **WHEN** la consulta de excepciones falla
- **THEN** el formulario le muestra al usuario un aviso de error y no deja el resumen mostrando datos de otro beneficiario
