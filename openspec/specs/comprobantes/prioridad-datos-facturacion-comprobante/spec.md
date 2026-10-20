# prioridad-datos-facturacion-comprobante Specification

## Purpose

Define la regla de precedencia entre los datos de facturación propios de un comprobante
(`COMPROBANTES`) y los del cliente referenciado (`CLIENTES` vía `COD_CLIENTE`), para que
`PROC_DATOS_COMPROBANTE_JK3` nunca mezcle datos de ambas fuentes en el mismo comprobante.

## Requirements

### Requirement: Priorizar datos de facturación propios del comprobante
`PROC_DATOS_COMPROBANTE_JK3` SHALL devolver los datos de facturación (`CLIENTE`, `CUIT_CLIENTE`,
`NRO_DOCUMENTO`, `DIRECCION_CLIENTE`, `LOCALIDAD_CLIENTE`, `TELEFONO_CLIENTE`) tomados de la tabla
`COMPROBANTES` cuando el comprobante tiene esos datos propios cargados, en vez de los del cliente
referenciado por `COD_CLIENTE`.

#### Scenario: Comprobante con datos de facturación propios cargados
- **WHEN** se invoca `PROC_DATOS_COMPROBANTE_JK3` para un comprobante cuya fila en `COMPROBANTES`
  tiene cargado su propio nombre/razón social, CUIT/DNI, dirección, localidad y teléfono de
  facturación
- **THEN** el procedure devuelve `CLIENTE`, `CUIT_CLIENTE`, `NRO_DOCUMENTO`, `DIRECCION_CLIENTE`,
  `LOCALIDAD_CLIENTE` y `TELEFONO_CLIENTE` con los valores propios del comprobante, sin consultar
  los datos del cliente referenciado por `COD_CLIENTE`

### Requirement: Usar datos del cliente cuando el comprobante no tiene datos propios
`PROC_DATOS_COMPROBANTE_JK3` SHALL devolver los datos de facturación tomados del cliente
(`CLIENTES` vía `COD_CLIENTE`, más `DOMICILIO_COMPLETO_TODOS_PARAM` para dirección/localidad)
cuando el comprobante no tiene cargados sus propios datos de facturación — igual que el
comportamiento actual.

#### Scenario: Comprobante sin datos de facturación propios
- **WHEN** se invoca `PROC_DATOS_COMPROBANTE_JK3` para un comprobante cuya fila en `COMPROBANTES`
  no tiene cargados sus propios datos de facturación
- **THEN** el procedure devuelve `CLIENTE`, `CUIT_CLIENTE`, `NRO_DOCUMENTO`, `DIRECCION_CLIENTE`,
  `LOCALIDAD_CLIENTE` y `TELEFONO_CLIENTE` con los valores del cliente referenciado por
  `COD_CLIENTE`, igual que hoy

### Requirement: Nunca combinar datos de facturación de ambas fuentes
`PROC_DATOS_COMPROBANTE_JK3` SHALL elegir una única fuente completa (`COMPROBANTES` o `CLIENTES`)
para todo el bloque de datos de facturación de un mismo comprobante — nunca SHALL tomar un campo
de una fuente y otro campo de la otra fuente dentro del mismo comprobante.

#### Scenario: Comprobante con datos de facturación propios parcialmente cargados
- **WHEN** se invoca `PROC_DATOS_COMPROBANTE_JK3` para un comprobante cuya fila en `COMPROBANTES`
  tiene cargado el campo ancla que determina "datos propios cargados" pero no todos los demás
  campos de facturación
- **THEN** el procedure devuelve el bloque completo de datos de facturación desde la misma fuente
  elegida (`COMPROBANTES`), sin completar los campos faltantes con valores de `CLIENTES`

### Requirement: Completar dirección propia con datos estructurados cuando el campo directo está vacío
`PROC_DATOS_COMPROBANTE_JK3` SHALL completar `DIRECCION_CLIENTE`, cuando se usa la fuente
`COMPROBANTES`, componiéndolo desde `CALLE`, `COMP_PISO_DEPARTAMENTO`, `BARRIO`, `LOCALIDAD` y
`PROVINCIA` (mismo criterio de concatenación que el fallback existente del lado `CLIENTES`) en
vez de dejarlo vacío, cuando `COMPROBANTES.DIRECCION` no tiene valor propio cargado.

#### Scenario: Comprobante con datos propios pero DIRECCION vacío
- **WHEN** se invoca `PROC_DATOS_COMPROBANTE_JK3` para un comprobante cuya fila en `COMPROBANTES`
  tiene datos propios de facturación cargados (campo ancla `CLIENTE`) pero `DIRECCION` vacío,
  mientras `CALLE`, `BARRIO`, `LOCALIDAD` y/o `PROVINCIA` sí tienen valor
- **THEN** el procedure devuelve `DIRECCION_CLIENTE` compuesto a partir de `CALLE`,
  `COMP_PISO_DEPARTAMENTO`, `BARRIO`, `LOCALIDAD` y `PROVINCIA`, en vez de un valor vacío
