# observaciones-comprobante-desde-talonario Specification

## Purpose

Que el texto que queda registrado en `COMPROBANTES.OBSERVACIONES` al facturar masivamente servicios
de sepelio por entidad se origine en la configuración del talonario usado combinada con una
observación puntual que el usuario puede cargar al momento de facturar, en vez de un texto legal fijo
hardcodeado en el procedimiento condicionado al tipo de comprobante.

## Requirements

### Requirement: Las observaciones del comprobante combinan el talonario y la observación cargada por el usuario
Al generar un comprobante mediante `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`, el sistema SHALL establecer
`COMPROBANTES.OBSERVACIONES` concatenando `TALONARIOS.OBSERVACIONES` del talonario (`COD_TALONARIO`)
usado para facturar con la observación opcional cargada por el usuario en el control `observaciones`
(`TEXTAREA` "Observaciones") del formulario `1002011664-facturacion_masiva`, separados por un doble
salto de línea (una línea en blanco entre ambos), para cualquier tipo de comprobante — sin
condicionarlo a que `NRO_COMPROBANTE` arranque con una letra en particular.

#### Scenario: El talonario tiene observaciones configuradas y el usuario carga una observación
- **WHEN** se genera un comprobante con `COD_TALONARIO` cuyo `TALONARIOS.OBSERVACIONES` tiene texto
  cargado, y el usuario completó el control `observaciones` del formulario con un texto
- **THEN** `COMPROBANTES.OBSERVACIONES` del comprobante generado queda con `TALONARIOS.OBSERVACIONES`
  seguido de una línea en blanco (doble salto de línea) y el texto cargado por el usuario,
  independientemente de si `NRO_COMPROBANTE` arranca con "B" o con cualquier otra letra

#### Scenario: El talonario tiene observaciones configuradas y el usuario no carga ninguna
- **WHEN** se genera un comprobante con `COD_TALONARIO` cuyo `TALONARIOS.OBSERVACIONES` tiene texto
  cargado, y el usuario deja vacío el control `observaciones` del formulario
- **THEN** `COMPROBANTES.OBSERVACIONES` del comprobante generado queda igual a
  `TALONARIOS.OBSERVACIONES`, sin salto de línea colgando ni texto adicional

#### Scenario: El talonario no tiene observaciones configuradas y el usuario carga una observación
- **WHEN** se genera un comprobante con `COD_TALONARIO` cuyo `TALONARIOS.OBSERVACIONES` es nulo o
  vacío, y el usuario completó el control `observaciones` del formulario con un texto
- **THEN** `COMPROBANTES.OBSERVACIONES` del comprobante generado queda igual al texto cargado por el
  usuario, sin salto de línea inicial

#### Scenario: Ni el talonario ni el usuario tienen observaciones
- **WHEN** se genera un comprobante con `COD_TALONARIO` cuyo `TALONARIOS.OBSERVACIONES` es nulo o
  vacío, y el usuario deja vacío el control `observaciones` del formulario
- **THEN** `COMPROBANTES.OBSERVACIONES` del comprobante generado queda vacío

### Requirement: Ya no se genera el texto legal fijo de IVA por tipo de comprobante
El sistema SHALL dejar de generar automáticamente, dentro de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`, el
texto fijo de IVA (leyenda "A los efectos de lo dispuesto en el ART.23 inc.B)R.G.830 AFIP...") para
comprobantes cuyo `NRO_COMPROBANTE` arranca con "B". Un cliente que necesite esa leyenda SHALL
configurarla como parte de `TALONARIOS.OBSERVACIONES` del talonario correspondiente, o el usuario
SHALL cargarla puntualmente en el control `observaciones` del formulario al facturar.

#### Scenario: Comprobante tipo B sin la leyenda configurada en el talonario ni cargada por el usuario
- **WHEN** se genera un comprobante cuyo `NRO_COMPROBANTE` arranca con "B", el talonario usado no
  tiene cargada la leyenda de IVA en `TALONARIOS.OBSERVACIONES`, y el usuario no cargó ninguna
  observación en el control `observaciones` del formulario
- **THEN** `COMPROBANTES.OBSERVACIONES` no contiene ningún texto de IVA generado automáticamente por
  el procedure
