# numeracion-renglones-asiento Specification

## Purpose

Define qué número de ítem recibe un renglón nuevo del detalle de un asiento en Asientos Módulos, para que sea
consecutivo, no repita uno existente y no desborde `DET_ASIENTOS_MODULOS.ITEM`.

## Requirements

### Requirement: Ítem de un renglón nuevo
Al agregar un renglón a `CONTROL_FORM_5541`, el evento `antesAgregarFilaForm` SHALL asignarle como `ITEM` el
máximo valor numérico de `ITEM` entre los renglones de la grilla no eliminados (`_ESTADO_` distinto de 3) más
uno, y 1 si no hay renglones vigentes.

#### Scenario: Asiento con ítems consecutivos
- **WHEN** se agrega un renglón a un asiento con ítems 1, 2 y 3
- **THEN** el renglón nuevo tiene `ITEM` 4 (no 31)

#### Scenario: Varios renglones agregados en la misma edición
- **WHEN** se agregan dos renglones seguidos a un asiento con ítems 1, 2 y 3
- **THEN** los renglones nuevos tienen `ITEM` 4 y 5, y el asiento se guarda sin error en `DET_ASIENTOS_MODULOS`

#### Scenario: Último renglón con ítem menor que el máximo
- **WHEN** la última fila de la grilla tiene `ITEM` 2 y otra fila tiene `ITEM` 5, y se agrega un renglón
- **THEN** el renglón nuevo tiene `ITEM` 6 y no repite un ítem existente

#### Scenario: Renglón eliminado sin guardar
- **WHEN** el renglón con el ítem más alto está marcado como eliminado (`_ESTADO_` 3) y se agrega un renglón
- **THEN** el ítem nuevo se calcula sin ese renglón

#### Scenario: Grilla vacía
- **WHEN** se agrega el primer renglón a un asiento sin renglones vigentes
- **THEN** el renglón nuevo tiene `ITEM` 1

### Requirement: Ítems existentes sin renumerar
El cálculo del ítem nuevo SHALL respetar los ítems ya grabados, incluidos los generados con la numeración
anterior (por ejemplo `31` o `311`), sin renumerarlos.

#### Scenario: Asiento con ítems de la numeración anterior
- **WHEN** se agrega un renglón a un asiento con ítems 1, 2, 3, 31 y 311
- **THEN** el renglón nuevo tiene `ITEM` 312 y los ítems existentes no cambian
