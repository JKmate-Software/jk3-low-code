# crm_cotizacion_productos/validaciones-previas-cotizar Specification

## Purpose

Define las validaciones que `abm/crm_cotizacion_productos` hace al presionar Cotizar antes de invocar los
webservices de cotización: edad mínima del titular configurable y sucursal obligatoria con `PRJ_ROVIEDO`.

## Requirements

### Requirement: Edad mínima del titular configurable
Al presionar `btn_cotizar` en `abm/crm_cotizacion_productos`, si la macro `CRMEDADTIT` (requisito del proceso,
`VALOR_ENTERO`) tiene un valor N mayor que 0 y la edad cargada en el primer integrante de `#divIntegrantes` es menor
que N, el sistema SHALL mostrar `BSAlert` con el texto "El titular no puede ser menor de N años." (con N
reemplazado por el valor de la macro) y MUST NOT invocar `ws_crm_listar_planes` ni `ws_crm_cotizar`. La validación
aplica para cualquier precompilador y solo sobre el primer integrante.

#### Scenario: Titular menor que la edad configurada
- **WHEN** `CRMEDADTIT` vale 18, el primer integrante tiene edad 17 y el usuario presiona `btn_cotizar`
- **THEN** se muestra `BSAlert` "El titular no puede ser menor de 18 años." y no se ejecuta `ws_crm_listar_planes`
  ni `ws_crm_cotizar`

#### Scenario: Titular con la edad mínima exacta
- **WHEN** `CRMEDADTIT` vale 18, el primer integrante tiene edad 18 y el resto de los datos es válido
- **THEN** la cotización se ejecuta como antes del cambio

#### Scenario: Edad sin cargar
- **WHEN** `CRMEDADTIT` vale 18 y el primer integrante conserva la edad inicial 0
- **THEN** se muestra `BSAlert` "El titular no puede ser menor de 18 años." y no se cotiza

#### Scenario: Otro integrante menor de edad
- **WHEN** `CRMEDADTIT` vale 18, el primer integrante tiene 40 años y el segundo tiene 10
- **THEN** la validación de edad del titular no bloquea la cotización

#### Scenario: Edad mínima configurable
- **WHEN** `CRMEDADTIT` vale 21 y el primer integrante tiene 19 años
- **THEN** se muestra `BSAlert` "El titular no puede ser menor de 21 años." y no se cotiza

#### Scenario: Macro sin valor o no declarada
- **WHEN** `CRMEDADTIT` está en 0 o NULL, o no está declarada como requisito del proceso en la base
- **THEN** no se valida la edad del titular y el formulario abre y cotiza sin errores, como antes del cambio

### Requirement: Sucursal obligatoria con PRJ_ROVIEDO
Con el precompilador `PRJ_ROVIEDO` activo, al presionar `btn_cotizar` sin sucursal seleccionada en `selSucursal`
(valor vacío o nulo), el sistema SHALL mostrar `BSAlert` "Seleccione una sucursal." y MUST NOT invocar
`ws_crm_listar_planes` ni `ws_crm_cotizar`. Con otro precompilador, donde `selSucursal` está oculto, la sucursal
MUST NOT exigirse.

#### Scenario: ROVIEDO sin sucursal
- **WHEN** `PRJ_ROVIEDO` está activo, `selSucursal` no tiene sucursal elegida y el usuario presiona `btn_cotizar`
- **THEN** se muestra `BSAlert` "Seleccione una sucursal." y no aparece el error "Input string was not in a correct
  format"

#### Scenario: Otro precompilador sin sucursal
- **WHEN** el precompilador activo no es `PRJ_ROVIEDO` y el usuario cotiza con plantilla y modalidad cargadas
- **THEN** la cotización se ejecuta sin pedir sucursal

### Requirement: Sucursal vacía enviada como parámetro omitido
Cuando `cotizar()` invoca `ws_crm_listar_planes` o `ws_crm_cotizar` sin sucursal seleccionada en `selSucursal`
(valor vacío o nulo), el parámetro `COD_SUCURSAL` SHALL enviarse como omitido (`undefined`), nunca como `null`.

#### Scenario: Cotizar sin sucursal en un cliente sin PRJ_ROVIEDO
- **WHEN** el precompilador activo no es `PRJ_ROVIEDO` y se cotiza
- **THEN** `ws_crm_listar_planes` y `ws_crm_cotizar` reciben `COD_SUCURSAL` omitido y la cotización termina sin error
