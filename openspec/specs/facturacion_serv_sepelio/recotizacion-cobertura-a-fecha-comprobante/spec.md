# recotizacion-cobertura-a-fecha-comprobante Specification

## Purpose

Garantiza que, al facturar individualmente una cobertura por convenio/entidad desde
`abm/facturacion_serv_sepelio`, la recotización de su monto cubierto use la fecha del comprobante que
se está generando, en vez de usar siempre la fecha del día en que se ejecuta la facturación.

## Requirements

### Requirement: Recotización del monto cubierto a la fecha del comprobante
`PROC_CREAR_FACT_DE_COBERTURA` SHALL pasar su propio parámetro `FECHA` (la fecha del comprobante que
está generando) a `PROC_RECOTIZAR_ART_COBERTURA`, de forma que la recotización del monto cubierto de la
cobertura use esa fecha en vez de la fecha del día en que se ejecuta la facturación.

#### Scenario: El comprobante se genera con la fecha del día (comportamiento actual)
- **WHEN** se factura una cobertura desde `abm/facturacion_serv_sepelio` (webservices
  `crearFacturaCoberturaFormFactSepelio` o `crearFacturaCoberturaFormFactSepelioFuturo`, que siempre
  envían la fecha del día como `FECHA` porque ese formulario no tiene selector de fecha)
- **THEN** la recotización del monto cubierto usa esa misma fecha del día, sin ningún cambio de
  comportamiento observable respecto a antes de este change

#### Scenario: El comprobante se genera con una fecha distinta a la del día
- **WHEN** `PROC_CREAR_FACT_DE_COBERTURA` se invoca con un parámetro `FECHA` distinto a la fecha del
  día (desde cualquier consumidor presente o futuro)
- **THEN** la recotización del monto cubierto de la cobertura usa esa fecha, no la fecha del día en que
  se ejecuta la facturación
