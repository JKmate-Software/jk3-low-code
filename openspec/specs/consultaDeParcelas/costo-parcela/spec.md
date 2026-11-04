# consultaDeParcelas/costo-parcela Specification

## Purpose

Permite ver, desde la consulta de parcelas, el costo variable vigente de cada parcela y la fecha desde
la que rige, sin tener que ir al formulario de costos de parcelas.

## Requirements

### Requirement: La consulta de parcelas muestra el costo variable vigente
`LIST_CONSULTA_PARCELAS` SHALL devolver, por cada parcela, `COSTO_PARCELA` y `FECHA_DESDE_COSTO`
tomados de la fila de `COSTOS_PARCELAS` con mayor `FECHA_DESDE` para esa `COD_PARCELA` (el mismo
criterio que usa `PROC_GET_COSTOS_PARCELAS` en `costos_parcelas`). La grilla `GRILLA_PARCELAS` de
`consultaDeParcelas` SHALL mostrarlos en las columnas "Costo parcela" y "Costo desde", con el
importe formateado según el separador decimal del cliente (clase `jk_Numero`).

#### Scenario: Parcela con un solo costo cargado
- **WHEN** la parcela tiene una única fila en `COSTOS_PARCELAS` (`COSTO` 150000, `FECHA_DESDE`
  2026-01-01) y el usuario busca con `BTN_BUSCAR`
- **THEN** la fila de la parcela en `GRILLA_PARCELAS` muestra "Costo parcela" 150000 (con el
  formato numérico del cliente) y "Costo desde" con la fecha 2026-01-01 tal como la devuelve el
  webservice (formato ISO, `2026-01-01T00:00:00`; la grilla no tiene `ONPINTARCELDA` y se decidió
  no formatearla)

#### Scenario: Parcela con historial de costos
- **WHEN** la parcela tiene en `COSTOS_PARCELAS` una fila con `FECHA_DESDE` 2025-01-01 y otra con
  `FECHA_DESDE` 2026-03-01
- **THEN** la grilla muestra el `COSTO` y la `FECHA_DESDE` de la fila 2026-03-01, el mismo costo
  que `costos_parcelas` muestra para esa parcela en la solapa "Costos variables"

#### Scenario: Parcela sin costo cargado
- **WHEN** la parcela no tiene filas en `COSTOS_PARCELAS`
- **THEN** la parcela sigue apareciendo en `GRILLA_PARCELAS` y las columnas "Costo parcela" y
  "Costo desde" quedan vacías

#### Scenario: Los costos fijos no se suman
- **WHEN** la parcela tiene `COSTO_FIJO_1..6` cargados en `PARCELA` además de su costo variable
- **THEN** "Costo parcela" muestra solo el costo variable vigente, sin sumar los costos fijos

### Requirement: El resto de la consulta no cambia
Agregar el costo SHALL NOT alterar los parámetros de entrada de `LIST_CONSULTA_PARCELAS`, el
orden ni el contenido de sus campos de salida existentes, ni qué parcelas devuelve.

#### Scenario: Mismos filtros, mismas parcelas
- **WHEN** el usuario busca en `consultaDeParcelas` con los mismos filtros (`PARQUE`, `ZONA`,
  `MANZANA`, `PARCELA`, `tipo_estado`) antes y después del cambio
- **THEN** la grilla devuelve las mismas parcelas con los mismos valores en las columnas
  existentes, más las dos columnas de costo

#### Scenario: Otros consumidores del procedure
- **WHEN** `asignacion_estados_parcelas` busca con el webservice `LIST_CONSULTA_PARCELAS`, o se
  abre el browser `List_consulta_parcelas`
- **THEN** funcionan igual que antes: los campos nuevos se ignoran
