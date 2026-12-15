## ADDED Requirements

### Requirement: TIPO_SALIDA sin padding de espacios
`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver `TIPO_SALIDA` sin espacios de relleno (padding) al final
del valor, en ninguna de las dos ramas del `UNION ALL` -- el valor recibido por el cliente SHALL ser
exactamente `Cierre` o exactamente `Sin coordinación`, sin caracteres extra, para que una comparación
estricta de string (`=== 'Cierre'`) en el consumidor coincida.

#### Scenario: Rama de salidas retiradas desde sala
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una salida retirada desde sala (branch `Cierre`)
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Cierre` (6 caracteres), sin espacios de relleno

#### Scenario: Rama de servicios sin coordinación
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa un servicio de la categoría `Sin coordinación`
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Sin coordinación` (16 caracteres), sin espacios
  de relleno adicionales
