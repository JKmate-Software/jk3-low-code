**Tarea JKmate:** #6744 -- Activar y corregir PROC_GET_PROCESOS_DASHD en grilla Prioridad por tickets (Dashboard Doc. Procesos)

## Why

La grilla "Prioridad por tickets" del dashboard de documentación de procesos
(`abm/dashboardDocumentacionProcesos`) hoy muestra datos ficticios: el change
`ba-dashboard-doc-procesos-grilla-mock-sin-carrusel` (2026-11-06) comentó la llamada real a
`PROC_GET_PROCESOS_DASHD` porque el procedure "todavía no estaba listo/estable para esa etapa", y la
reemplazó por un array fijo de 5 filas (`mockGridPrioridadDocProc`) en
`eventos/170771186-FORM_onLoad.js`. El procedure ya existe, ya consulta
`RECLAMOS`/`PROCESOS_SISTEMAS`/`ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` y calcula
tickets 30d, tendencia, estado de las 3 guías y prioridad -- pero quedó pendiente de revisión antes
de activarlo, y hoy el equipo no tiene forma de ver con datos reales qué procesos priorizar para
documentar.

## What Changes

- Restaurar en `eventos/170771186-FORM_onLoad.js` la llamada real
  `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` para poblar `GRID_PRIORIDAD_DOC_PROC`, y
  eliminar el array `mockGridPrioridadDocProc`.
- Revisar la lógica interna de `PROC_GET_PROCESOS_DASHD` (cálculo de `GUIA_USUARIO`/`GUIA_TECNICA`/
  `VIDEO` contra `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`, `TENDENCIA`, `PRIORIDAD`) y
  corregir cualquier desvío respecto del comportamiento esperado por la grilla (ver `design.md`).
- No se toca `GRID_CONSULTAR_DOC_PROC` (vista "Consultar documentación"): sigue 100% mock a
  propósito (capability `mock-vista-consultar-documentacion`).
- Renombrar el título de la columna de grilla actualmente "Consultas de uso" (`CONTROL_GRID_PRIORIDAD_4`,
  campo `MODULO`) a "Módulo", para que coincida con el dato real que ya muestra -- no existe ninguna
  métrica de "consultas de uso" en el modelo de datos.
- Incorporar el estado de `VIDEO` al cálculo de `PRIORIDAD` en `PROC_GET_PROCESOS_DASHD`: hoy la
  fórmula solo pondera `GUIA_USUARIO`/`GUIA_TECNICA`; debe subir también cuando falte el video (ver
  `design.md`).

## Impact

- **Capability afectada**: `dashboardDocumentacionProcesos/grilla-prioridad-tickets` (modifica el
  requirement "Origen de datos real de la grilla" para invertir su SHALL: de data ficticia a
  `PROC_GET_PROCESOS_DASHD`).
- **Formulario**: `abm/dashboardDocumentacionProcesos` (COD_PROCESO_SISTEMA 170771186), evento
  `170771186-FORM_onLoad.js`.
- **Procedure**: `PROC_GET_PROCESOS_DASHD` -- modificación de un procedure existente, no creación.
  Se corrió `JKMT_DONDE_SE_USA('PROC_GET_PROCESOS_DASHD', NULL, NULL, NULL)`: el único consumidor es
  el webservice homónimo invocado desde `FORM_onLoad` de este mismo formulario (la propia llamada
  que este change reactiva) -- no hay otros formularios/browsers/reportes que lo usen. Riesgo BAJO:
  no hay consumidores externos a los que este change pueda romper la firma; el ajuste es interno a
  la lógica de cálculo de las 3 guías, sin cambiar parámetros de entrada ni columnas de salida.
