# recotizacion-cobertura-a-fecha-comprobante Specification

## Purpose

Garantiza que, al facturar masivamente coberturas por convenio/entidad desde `abm/facturacion_masiva`,
el monto cubierto facturado refleje la cotización vigente a la fecha de factura elegida por el
usuario, y no la cotización desactualizada guardada en `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE`.

## Requirements

### Requirement: Recotización del monto cubierto antes de generar el comprobante masivo
`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (invocado por el webservice `generarFacturaSemiXEnt` desde el evento
`BTNGENERAR_CLICK` de `abm/facturacion_masiva`) SHALL, antes de armar el comprobante, recotizar cada
cobertura seleccionada (`SEMI_FACT_SERV_SEP_X_ENTIDADES` con `SELECCION = 1` para el `FILTRO` actual)
invocando `PROC_RECOTIZAR_ART_COBERTURA` con la fecha de factura elegida por el usuario (parámetro
`FECHA` del procedure, originado en el campo `#fecha` del formulario), y refrescar
`SEMI_FACT_SERV_SEP_X_ENTIDADES.MONTO_CUBRE` de cada fila con el valor actualizado de
`SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` antes de que el resto del procedure arme el comprobante.

#### Scenario: Cobertura en moneda extranjera cuya cotización cambió desde la carga
- **WHEN** se genera el comprobante masivo para una cobertura cuya `COBERTURA.COD_MONEDA` no es `NULL`,
  y la cotización vigente a la fecha de factura elegida difiere de la cotización con la que se cargó
  el monto cubierto
- **THEN** el comprobante se arma con el monto cubierto recotizado a la fecha de factura elegida, no
  con el monto desactualizado que tenía `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` antes de generar

#### Scenario: Cobertura en moneda local no cambia su comportamiento
- **WHEN** se genera el comprobante masivo para una cobertura cuya `COBERTURA.COD_MONEDA` es `NULL` (o
  ningún artículo asociado tiene `COD_MONEDA` configurado)
- **THEN** el monto cubierto facturado no cambia respecto al comportamiento anterior a este change

#### Scenario: La fecha de factura elegida es distinta a la fecha del día
- **WHEN** el usuario cambia el campo `#fecha` a una fecha distinta de hoy antes de generar el
  comprobante masivo
- **THEN** la recotización de las coberturas seleccionadas usa esa fecha elegida, no la fecha del día
  en que se ejecuta la generación

#### Scenario: La grilla de selección no refleja el monto recotizado hasta generar
- **WHEN** el usuario filtra coberturas pendientes de facturar (`BTNFILTRAR_CLICK`) y la cotización
  vigente difiere de la guardada
- **THEN** la grilla puede mostrar el monto sin recotizar; el monto recotizado solo se aplica al
  generar el comprobante (`BTNGENERAR_CLICK`), no se refleja en la grilla de selección previa
