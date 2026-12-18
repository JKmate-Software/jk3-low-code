## Purpose

Evitar que una misma factura de proveedor se cargue dos veces en instalaciones de Colombia,
controlando que el Nro. de timbrado (`NRO_CAI`, número de la factura del proveedor) no se repita
dentro del mismo proveedor.

## ADDED Requirements

### Requirement: Nro. de timbrado único por proveedor en Colombia

Con el precompilador `PRJ_COLOMBIA` activo, `PROC_CTRL_NRO_COMPPROV` (webservice `ValidarNroComp`)
SHALL devolver `RESULTADO = 0` cuando `PNRO_CAI` viene informado y existe en `COMPROBANTES_PROVEEDORES`
otro comprobante con:

- el mismo `COD_PROVEEDOR` que `PCOD_PROVEEDOR`,
- el mismo `NRO_CAI`, comparado sin espacios al principio ni al final y sin distinguir mayúsculas de
  minúsculas,
- un tipo de comprobante cuyo `TIPOS_COMPROBANTES.TIPO_COMPROBANTE` es `'Factura'` (cualquiera de sus
  códigos, por ejemplo 1144, 1145 y 1146),
- `COALESCE(ANULADO, 0) = 0`.

El control SHALL aplicar solo cuando el comprobante que se carga (`PCOD_TIPO_COMPROBANTE`) también es
de tipo `'Factura'`. En ese caso SHALL devolver en `COD_COMPROBANTE_PROVEEDOR` el comprobante encontrado
y en `MENSAJE` un texto (máx. 150 caracteres) que diga que el Nro. de timbrado ya fue usado en otra
factura del proveedor, con el número interno de esa factura.

Sin `PRJ_COLOMBIA`, o con `PNRO_CAI` vacío, el SP SHALL comportarse como hasta ahora. La firma
(parámetros y columnas de salida) SHALL quedar igual.

#### Scenario: Timbrado repetido en el mismo proveedor
- **WHEN** en Medellín el proveedor 169 ya tiene una factura tipo 1146 no anulada con `NRO_CAI = '84686349'` y se valida una factura tipo 1144 del mismo proveedor con `PNRO_CAI = ' 84686349 '`
- **THEN** `ValidarNroComp` devuelve `RESULTADO = 0`, el `COD_COMPROBANTE_PROVEEDOR` de la factura existente y un `MENSAJE` con su número interno

#### Scenario: Mismo timbrado en otro proveedor
- **WHEN** el proveedor 248 tiene una factura con `NRO_CAI = '160'` y se valida una factura del proveedor 946 con `PNRO_CAI = '160'`
- **THEN** la validación del timbrado no la rechaza y sigue el resto de los controles del SP

#### Scenario: Factura anterior anulada
- **WHEN** la única factura del proveedor con ese `NRO_CAI` tiene `ANULADO = 1`
- **THEN** la validación del timbrado no la rechaza

#### Scenario: Nota de crédito
- **WHEN** se valida un comprobante cuyo tipo es `'Nota de crédito'` con un `NRO_CAI` que ya tiene una factura del proveedor
- **THEN** la validación del timbrado no aplica y sigue el resto de los controles del SP

#### Scenario: Sin timbrado o fuera de Colombia (sin regresión)
- **WHEN** `PNRO_CAI` llega vacío o nulo, o la base no tiene `PRJ_COLOMBIA`
- **THEN** `PROC_CTRL_NRO_COMPPROV` devuelve lo mismo que antes del cambio para los mismos parámetros

### Requirement: El formulario envía el Nro. de timbrado al validar

En `abm/ordenescompra`, `validarNroComprobante()` SHALL enviar a `ValidarNroComp` el valor de `NRO_CAI`
como `PNRO_CAI` también en la rama general (la que no es Honduras, Paraguay ni Santa Rosa), y
`undefined` cuando el campo está vacío. Al recibir `RESULTADO = 0`, SHALL mostrar el `MENSAJE` con
`BSAlert` e impedir el grabado, tanto al grabar (`validarAntesDeGuardar`) como con `btnValidarNumero`.

#### Scenario: Grabar una factura con timbrado repetido
- **WHEN** en Factura proveedor de Medellín el usuario carga en "Nro. Timbrado" un número ya usado en otra factura del mismo proveedor y presiona grabar (`btnCerrar`)
- **THEN** se muestra "Error Nro. comprobante... " seguido del `MENSAJE` del SP y la factura no se graba

#### Scenario: Botón de validar número
- **WHEN** el usuario presiona `btnValidarNumero` con un timbrado repetido para ese proveedor
- **THEN** se muestra el mismo aviso y no aparece "El número está disponible"

#### Scenario: Timbrado nuevo
- **WHEN** el timbrado no se usó en otra factura del proveedor y el resto de los datos es válido
- **THEN** la factura se graba como hasta ahora
