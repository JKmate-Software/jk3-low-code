# exclusion-servicios-anulados-listado-dia Specification

## Purpose

Garantiza que el listado de salidas del día del formulario `1125813951-salidasFuneraria` nunca
muestre un `SERVICIO_SEPELIO` anulado, sin importar por cuál rama del `UNION` de
`PROC_GET_SALIDAS_FUN_DIA` calificaría.

## Requirements

### Requirement: Exclusión de servicios anulados en ambas ramas del listado
`PROC_GET_SALIDAS_FUN_DIA` SHALL excluir de su resultado toda fila de `SERVICIO_SEPELIO` con
`ANULADO = 1`, tanto en la rama de salidas `'Cierre'` (retiradas desde sala) como en la rama de
salidas `'Sin coordinación'`.

#### Scenario: Servicio anulado retirado desde sala
- **WHEN** existe un `SERVICIO_SEPELIO` con `ANULADO = 1` que de otro modo calificaría para la rama
  `'Cierre'` (sin `COD_CREMACION` ni `COD_INHUMACION`)
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` no devuelve esa fila

#### Scenario: Servicio anulado sin coordinación cargada
- **WHEN** existe un `SERVICIO_SEPELIO` con `ANULADO = 1`, `FECHA >= CURRENT_DATE`, sin `COD_SALA` ni
  `COD_ENTIDAD_DESTINO` cargados
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` no devuelve esa fila con `TIPO_SALIDA = 'Sin coordinación'`

#### Scenario: Servicio no anulado sigue apareciendo
- **WHEN** existe un `SERVICIO_SEPELIO` con `ANULADO = 0` que califica para cualquiera de las dos
  ramas del listado
- **THEN** `PROC_GET_SALIDAS_FUN_DIA` sigue devolviendo esa fila igual que antes de este cambio
