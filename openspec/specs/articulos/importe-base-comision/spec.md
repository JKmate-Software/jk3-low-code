# articulos/importe-base-comision Specification

## Purpose

Definir el valor inicial de "Importe Base Comisión" (`IMPORTE_BASE_COMISION`) al dar de alta un artículo en el
ABM Artículos (`abm/articulos`), para que no sea obligatorio cargarlo a mano.

## Requirements

### Requirement: Importe Base Comisión inicia en cero en el alta
Al iniciar el alta de un artículo nuevo (`FORM_ONAFTERNEWRECORD`), el sistema SHALL mostrar el control
`IMPORTE_BASE_COMISION` con valor `0`. Ese valor MUST persistirse en `ARTICULOS.IMPORTE_BASE_COMISION` si el
usuario no lo modifica, sin que la validación de campo vacío ("Debe ingresar un importe base comisión.")
bloquee el guardado.

#### Scenario: Alta sin tocar Importe Base Comisión
- **WHEN** el usuario crea un artículo nuevo de agrupación `Bienes de cambio` o `Servicios`, completa los demás
  campos obligatorios y no modifica `IMPORTE_BASE_COMISION`
- **THEN** el control muestra `0`, el guardado (`FORM_ONBEFOREINSERTRECORD`) se completa sin el `BSAlert`
  "Debe ingresar un importe base comisión." y el registro queda con `ARTICULOS.IMPORTE_BASE_COMISION = 0`

#### Scenario: Alta con importe cargado por el usuario
- **WHEN** en el alta el usuario reemplaza el `0` de `IMPORTE_BASE_COMISION` por otro importe y guarda
- **THEN** se persiste el importe ingresado por el usuario

### Requirement: Importe Base Comisión vacío se guarda como cero
Al guardar un artículo, tanto en alta (`FORM_ONBEFOREINSERTRECORD`) como en modificación
(`FORM_ONBEFOREUPDATERECORD`), si `IMPORTE_BASE_COMISION` está vacío el sistema SHALL completarlo con `0` y
continuar el guardado, en todas las agrupaciones y precompiladores. El sistema MUST NOT mostrar el `BSAlert`
"Debe ingresar un importe base comisión." ni enviar `NULL` a `ARTICULOS.IMPORTE_BASE_COMISION`. En la
modificación de un artículo existente, el control MUST mostrar el valor persistido, sin ser reemplazado por `0`.

#### Scenario: Usuario borra el valor por defecto
- **WHEN** en el alta el usuario borra el `0` de `IMPORTE_BASE_COMISION`, dejándolo vacío, y guarda un artículo
  de cualquier agrupación (por ejemplo `Bienes de cambio` o `PARCELAS`)
- **THEN** el guardado se completa sin `BSAlert` ni error de validación de BD y el registro queda con
  `ARTICULOS.IMPORTE_BASE_COMISION = 0`

#### Scenario: Usuario borra el valor en una modificación
- **WHEN** el usuario modifica un artículo existente, deja `IMPORTE_BASE_COMISION` vacío y guarda
- **THEN** el guardado se completa y el registro queda con `ARTICULOS.IMPORTE_BASE_COMISION = 0`

#### Scenario: Modificación de artículo existente
- **WHEN** el usuario abre en modificación un artículo existente con `IMPORTE_BASE_COMISION` distinto de 0
- **THEN** el control muestra el valor persistido y, al guardar sin tocarlo (`FORM_ONBEFOREUPDATERECORD`), ese
  valor se conserva
