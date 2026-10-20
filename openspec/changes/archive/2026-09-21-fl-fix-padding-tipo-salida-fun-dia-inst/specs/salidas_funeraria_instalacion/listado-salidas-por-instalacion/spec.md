## ADDED Requirements

### Requirement: TIPO_SALIDA sin padding de espacios
`PROC_GET_SALIDAS_FUN_DIA_INST` SHALL devolver `TIPO_SALIDA` sin espacios de relleno (padding) al
final del valor, en ninguna de las dos ramas del `UNION ALL` -- el valor recibido por el cliente
SHALL ser exactamente `Instalación` o exactamente `Sin coordinación`, sin caracteres extra, para que
una comparación estricta de string (`=== "Instalación"`) en el consumidor coincida.

#### Scenario: Rama de instalación coordinada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` procesa un servicio con instalación coordinada (branch
  `Instalación`)
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Instalación` (11 caracteres), sin espacios de
  relleno

#### Scenario: Rama de servicios sin coordinación
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` procesa un servicio de la categoría `Sin coordinación`
- **THEN** el `TIPO_SALIDA` devuelto es exactamente `Sin coordinación` (16 caracteres), sin espacios
  de relleno adicionales
