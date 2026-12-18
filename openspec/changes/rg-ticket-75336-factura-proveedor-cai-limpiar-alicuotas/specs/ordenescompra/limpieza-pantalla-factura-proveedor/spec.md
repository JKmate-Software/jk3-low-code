## Purpose

Dejar la pantalla de factura de proveedor lista para una carga nueva, sin datos del encabezado de la
factura anterior, al terminar de grabar, al reiniciar o al detectar una factura ya existente.

## ADDED Requirements

### Requirement: limpiar() deja el encabezado como al abrir el formulario

Además de lo que ya limpia, `limpiar()` en `FORM_SCRIPTS` de `abm/ordenescompra` SHALL:

- vaciar `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y `stNroDocumentoSoporte`;
- dejar `fecha`, `fecha_recep`, `fecha_documento`, `fecha_iva_fact` y `fecha_contable` con la fecha del
  día (`DD/MM/YYYY`).

Esto aplica a sus tres llamadas: el final del grabado (`seguirEjecutando`), el aviso de factura
existente en `btnCerrar` y `btnReiniciar`. Lo que `limpiar()` ya limpiaba SHALL seguir igual.

#### Scenario: Después de grabar una factura
- **WHEN** se graba una factura de proveedor con "Nro. Timbrado" 9903, vencimiento cargado, Nro. documento soporte y fechas de días anteriores, y aparece "Datos grabados correctamente"
- **THEN** `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y `stNroDocumentoSoporte` quedan vacíos y las cinco fechas quedan en la fecha de hoy

#### Scenario: Botón Reiniciar
- **WHEN** el usuario presiona `btnReiniciar` con una factura a medio cargar
- **THEN** el encabezado queda igual que después de grabar

#### Scenario: Factura existente
- **WHEN** `btnCerrar` detecta con `existeFacturaCompras()` que la factura ya existe
- **THEN** se muestra el aviso con el nro. interno y la pantalla queda igual que después de grabar

#### Scenario: Elegir proveedor después de limpiar (sin regresión)
- **WHEN** tras limpiar el usuario elige un proveedor con timbrado configurado
- **THEN** `NRO_CAI` y `FECHA_VENCIMIENTO_CAI` se completan con el timbrado del proveedor (`ObtenerNroTimbradoVenc`), como hasta ahora
