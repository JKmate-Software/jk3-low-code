## MODIFIED Requirements

### Requirement: Totales por régimen y por proveedor correctamente rotulados
El pie del grupo de régimen (grupo interno, `{wsListRetenciones.REGIMEN}`) SHALL decir "Total Regimen:" y el
pie del grupo de proveedor (grupo externo, `{wsListRetenciones.CODIGO_PROVEEDOR}`) SHALL decir
"Total Proveedor:". Los importes de cada pie MUST seguir sumando el grupo al que pertenecen.

#### Scenario: Proveedor con dos regímenes
- **WHEN** un proveedor tiene retenciones en dos regímenes dentro del período
- **THEN** cada régimen cierra con "Total Regimen:" con la suma de ese régimen, y el proveedor cierra con
  "Total Proveedor:" con la suma de ambos regímenes

#### Scenario: Exportación sin cambios
- **WHEN** el usuario usa `btnExportar` con la misma configuración que imprimió
- **THEN** el Excel descargado (ver `listado-retenciones-pantalla-excel`) contiene las mismas retenciones
  que el listado impreso; el diseño del impreso no afecta a la exportación
