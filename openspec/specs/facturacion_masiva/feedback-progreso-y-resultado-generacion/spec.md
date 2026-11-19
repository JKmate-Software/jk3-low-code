# feedback-progreso-y-resultado-generacion Specification

## Purpose

Darle al usuario del formulario de facturación masiva (`1002011664-facturacion_masiva`) una
indicación visual de que el proceso de generación de factura está en curso, y un mensaje claro de
éxito o error en cada paso del circuito de generación e impresión del comprobante.

## Requirements

### Requirement: Indicador de procesamiento durante la generación
Mientras el evento `BTNGENERAR_CLICK` esté ejecutando el circuito de generación e impresión de la
factura masiva, el sistema SHALL mostrar un indicador visual de procesamiento (spinner, vía
`showLoading()`/`hideLoading()`), y SHALL ocultarlo al finalizar el circuito, tanto si termina en
éxito como si termina en cualquier punto de error.

#### Scenario: El spinner aparece al iniciar la generación
- **WHEN** el usuario hace clic en `BTNGENERAR` con al menos un registro seleccionado en
  `GRILLA_FACT` y los campos obligatorios completos (`perfil`, `tipo_comp`, `talonario`,
  `condicion_venta`, `sucursal`)
- **THEN** el sistema muestra el indicador de procesamiento antes de invocar
  `generarFacturaSemiXEnt` (`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`)

#### Scenario: El spinner se oculta cuando el proceso termina con éxito
- **WHEN** el circuito de `BTNGENERAR_CLICK` genera el comprobante y dispara la impresión del
  reporte (`ReporteJKMT.stimulsoft`) sin errores
- **THEN** el sistema oculta el indicador de procesamiento

#### Scenario: El spinner se oculta cuando el proceso termina con error
- **WHEN** cualquier paso del circuito de `BTNGENERAR_CLICK` (validación de campos, `seleccionarSemiFac`,
  `generarFacturaSemiXEnt`, `getRepFacturacion`, `getCodFormatoImpWEB3Xtalonario`,
  `getFormatoImpresion`) termina en error o en una condición que impide continuar
- **THEN** el sistema oculta el indicador de procesamiento antes de mostrar el mensaje de error

### Requirement: Mensajes de error visibles en todo el circuito de generación e impresión
El sistema SHALL mostrar al usuario un mensaje de error en cualquier punto del circuito de
`BTNGENERAR_CLICK` donde hoy el proceso se detiene sin avisar, incluyendo los casos en que no se
pueden obtener los datos necesarios para imprimir el reporte de la factura. El frontend SHALL
mostrar el mensaje de error tal como lo devuelve el `PROCEDURE` u origen de datos, sin reinterpretarlo
ni reemplazarlo por un texto propio.

#### Scenario: El procedure de generación devuelve un error de negocio
- **WHEN** `generarFacturaSemiXEnt` (`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`) devuelve `MENSAJE_ERROR` no
  vacío (ej. "Falta definir el articulo en la cobertura")
- **THEN** el sistema muestra ese `MENSAJE_ERROR` al usuario tal cual, y no continúa con la
  impresión del reporte

#### Scenario: No se encuentran los datos del comprobante para imprimir
- **WHEN** `getRepFacturacion` no devuelve ningún registro para el `COD_TALONARIO`/`NRO_COMPROBANTE`
  generado
- **THEN** el sistema muestra un mensaje de error indicando que no se pudieron obtener los datos del
  comprobante para imprimir, y no invoca `ReporteJKMT.stimulsoft`

#### Scenario: Falta configuración de formato de impresión del talonario
- **WHEN** `getCodFormatoImpWEB3Xtalonario` no devuelve un `COD_FORMATO_IMPRESION_WEB3` configurado,
  o `getFormatoImpresion` no devuelve un `REPORTE_JK3` asociado
- **THEN** el sistema muestra un mensaje de error indicando que falta esa configuración, y no invoca
  `ReporteJKMT.stimulsoft`

### Requirement: Confirmación de éxito al finalizar la generación
El sistema SHALL mostrar al usuario una confirmación clara cuando la factura se generó
correctamente y se disparó la impresión del reporte.

#### Scenario: Factura generada e impresión disparada sin errores
- **WHEN** el circuito de `BTNGENERAR_CLICK` completa la generación del comprobante
  (`NRO_COMPROBANTE` obtenido) y dispara `ReporteJKMT.stimulsoft` sin que ningún paso previo haya
  devuelto error
- **THEN** el sistema muestra un mensaje de éxito confirmando que la factura se generó correctamente
