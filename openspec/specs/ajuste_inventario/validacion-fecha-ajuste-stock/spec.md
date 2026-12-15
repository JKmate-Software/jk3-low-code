# validacion-fecha-ajuste-stock Specification

## Purpose

Evita que el formulario AjusteInventario envíe una fecha inválida al webservice AjusteInventario al
generar un comprobante de ajuste de stock, exigiendo que el usuario complete la fecha antes de
confirmar la operación.

## Requirements

### Requirement: Fecha de stock obligatoria antes de generar el ajuste
El formulario AjusteInventario SHALL validar que el control `txtFechaStock` tenga un valor antes de
invocar el webservice AjusteInventario (`PROC_GEN_COMP_AJUSTE_STOCK`) desde `GuardarAjusteStock()`.
Si `txtFechaStock` está vacío, el sistema SHALL mostrar un aviso mediante `BSAlert()` y SHALL no
ejecutar el webservice.

#### Scenario: Usuario confirma el ajuste sin completar la fecha
- **WHEN** el usuario selecciona un tipo de comprobante, selecciona al menos una fila en
  `GRID_ARTICULOS`, confirma "¿ESTA SEGURO QUE DESEA ACTUALIZAR EL STOCK?" y `txtFechaStock` está
  vacío
- **THEN** el sistema muestra un `BSAlert()` indicando que la fecha es obligatoria y no invoca el
  webservice AjusteInventario (`PROC_GEN_COMP_AJUSTE_STOCK`)

#### Scenario: Usuario confirma el ajuste con la fecha completa
- **WHEN** el usuario selecciona un tipo de comprobante, selecciona al menos una fila en
  `GRID_ARTICULOS`, completa `txtFechaStock` con una fecha válida en formato `DD/MM/YYYY` y confirma
  "¿ESTA SEGURO QUE DESEA ACTUALIZAR EL STOCK?"
- **THEN** el sistema invoca el webservice AjusteInventario (`PROC_GEN_COMP_AJUSTE_STOCK`) con
  `Param.FECHA` en formato `YYYY-MM-DD` derivado de `txtFechaStock`, sin el valor literal
  `"Invalid date"`
