# Spec Delta

## Purpose

Define qué pasa al eliminar renglones del detalle de un asiento en Asientos Módulos y guardar: el renglón deja de
existir en la base junto con su distribución de centros de costo, y el resto del asiento queda igual.

## ADDED Requirements

### Requirement: Guardar un asiento con renglones eliminados
Al guardar un asiento con renglones marcados como eliminados en la grilla del detalle, el sistema SHALL borrar esos
renglones de `DET_ASIENTOS_MODULOS` y SHALL dejar sin cambios los renglones que no se eliminaron.

#### Scenario: Renglón sin distribución
- **WHEN** se elimina un renglón sin centros de costo y se guarda el asiento
- **THEN** el renglón ya no está en `DET_ASIENTOS_MODULOS` y al reabrir el asiento no aparece en la grilla

#### Scenario: Varios renglones en la misma edición
- **WHEN** se eliminan dos renglones que se compensan (uno al debe y otro al haber por el mismo importe) y se guarda
- **THEN** los dos desaparecen de `DET_ASIENTOS_MODULOS` y los totales del asiento siguen balanceados

#### Scenario: Eliminar y cancelar
- **WHEN** se elimina un renglón y se cancela la edición sin guardar
- **THEN** el renglón sigue en `DET_ASIENTOS_MODULOS` sin cambios

### Requirement: Distribución de un renglón eliminado
Al guardar un asiento con un renglón distribuido eliminado, el sistema SHALL quitar las imputaciones de ese renglón de
`IMPUTACIONES_DET_MOD` y SHALL conservar las imputaciones de los demás renglones.

#### Scenario: Renglón distribuido entre otros distribuidos
- **WHEN** un asiento tiene tres renglones distribuidos, se elimina uno y se guarda
- **THEN** `IMPUTACIONES_DET_MOD` ya no tiene filas de ese renglón y los otros dos conservan sus centros, montos y
  porcentajes
