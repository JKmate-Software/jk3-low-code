## REMOVED Requirements

### Requirement: Grilla mock de consulta de documentación
**Reason**: La grilla `GRID_CONSULTAR_DOC_PROC` deja de llenarse con datos quemados/mock -- pasa a
consumir `PROC_GET_DOC_PROCESOS_DASHD` con datos reales, agrega la columna "Módulos" y cambia su
orden de columnas. El comportamiento real queda documentado en la nueva capability
`dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales`.
**Migration**: No aplica -- no hay consumidores externos de este requirement, es comportamiento
interno de una vista de dashboard.
