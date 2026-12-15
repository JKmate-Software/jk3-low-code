# lista-precio-obligatoria-parcela Specification

## Purpose

Define cuándo la lista de precios (`select_lista` / `COD_LISTA_PRECIO`) es obligatoria en la ficha
`planes_mov`, en función de la categoría del tipo de contrato elegido en `select_contrato`.

## Requirements

### Requirement: Lista de precios obligatoria para tipo de contrato de categoría Parcela
El sistema DEBE impedir el guardado (alta o edición) de un registro en la ficha `planes_mov` cuando
el tipo de contrato seleccionado en `select_contrato` (`COD_TIPO_CONTRATO`) tiene `CATEGORIA =
'Parcela'` en `TIPOS_CONTRATOS` y el campo lista de precios (`select_lista` / `COD_LISTA_PRECIO`)
está vacío. En ese caso, el sistema DEBE mostrar un mensaje indicando que falta completar la lista
de precios y DEBE cancelar el guardado.

#### Scenario: Alta con tipo de contrato Parcela sin lista de precios
- **WHEN** el usuario da de alta un plan de movimiento, selecciona en `select_contrato` un tipo de
  contrato cuya `CATEGORIA` es `'Parcela'`, y deja `select_lista` vacío, e intenta guardar
- **THEN** `FORM_ONBEFOREINSERTRECORD` cancela el guardado y se muestra un mensaje indicando que
  falta completar la lista de precios

#### Scenario: Edición con tipo de contrato Parcela sin lista de precios
- **WHEN** el usuario edita un plan de movimiento existente cuyo tipo de contrato (`select_contrato`)
  es de `CATEGORIA = 'Parcela'`, deja o deja quedar `select_lista` vacío (sin necesidad de haber
  vuelto a tocar `select_contrato` en esta edición), e intenta guardar
- **THEN** `FORM_ONBEFOREUPDATERECORD` cancela el guardado y se muestra un mensaje indicando que
  falta completar la lista de precios

#### Scenario: Tipo de contrato Parcela con lista de precios completa
- **WHEN** el usuario selecciona un tipo de contrato de `CATEGORIA = 'Parcela'` y completa
  `select_lista` con una lista de precios válida, y guarda (alta o edición)
- **THEN** el guardado se completa normalmente, sin bloqueo

### Requirement: Sin restricción para tipos de contrato que no son Parcela
El sistema NO DEBE exigir la lista de precios cuando el tipo de contrato seleccionado en
`select_contrato` tiene una `CATEGORIA` distinta de `'Parcela'` (por ejemplo, `'Básico'`).

#### Scenario: Tipo de contrato no Parcela sin lista de precios
- **WHEN** el usuario selecciona un tipo de contrato cuya `CATEGORIA` no es `'Parcela'` y deja
  `select_lista` vacío, y guarda (alta o edición)
- **THEN** el guardado se completa normalmente, sin bloqueo relacionado a la lista de precios
