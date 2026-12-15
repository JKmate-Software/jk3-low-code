## 1. Spinner en paneles de carga directa

- [x] 1.1 Editar `eventos/170771187-FORM_SCRIPTS.js`: en `cargarStatCardsResumen`, agregar
  `mostrarSpinnerCarga("#HTMLBOX_STAT_CARDS_RESUMEN")` antes de `WebserviceJKMT.Ejecutar` y
  `ocultarSpinnerCarga("#HTMLBOX_STAT_CARDS_RESUMEN")` en ambos callbacks (éxito y error) — verificar
  releyendo el archivo tras guardar que las 3 líneas quedaron en el lugar correcto.
- [x] 1.2 Editar la misma función `iniciarGraficoHorasPorSemana`, agregando
  `mostrarSpinnerCarga("#HTMLBOX_HORAS_POR_SEMANA")` antes de `WebserviceJKMT.Ejecutar` y
  `ocultarSpinnerCarga("#HTMLBOX_HORAS_POR_SEMANA")` en ambos callbacks.
- [x] 1.3 Editar `cargarPanelEnQueSeFueElTiempo`, agregando
  `mostrarSpinnerCarga("#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO")` antes de `WebserviceJKMT.Ejecutar` y
  `ocultarSpinnerCarga("#HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO")` en ambos callbacks.
- [x] 1.4 Editar `cargarPanelTicketsResponsable`, agregando
  `mostrarSpinnerCarga("#HTMLBOX_TICKETS_RESPONSABLE")` antes de `WebserviceJKMT.Ejecutar` y
  `ocultarSpinnerCarga("#HTMLBOX_TICKETS_RESPONSABLE")` en el callback de éxito (en todos sus
  caminos de salida: sin comparativo, con comparativo) y en el de error.
- [x] 1.5 Editar `cargarPanelTareasBacklog`, agregando
  `mostrarSpinnerCarga("#HTMLBOX_TAREAS_BACKLOG")` antes de `WebserviceJKMT.Ejecutar` y
  `ocultarSpinnerCarga("#HTMLBOX_TAREAS_BACKLOG")` en ambos callbacks.
- [x] 1.6 Editar `cargarPanelCumplimiento`, agregando `mostrarSpinnerCarga("#HTMLBOX_CUMPLIMIENTO")`
  antes de `WebserviceJKMT.Ejecutar` y `ocultarSpinnerCarga("#HTMLBOX_CUMPLIMIENTO")` en los 3
  caminos de salida existentes (`RESULTADO != 1`, callback de éxito, callback de error).

## 2. Compilación y verificación en frío

- [x] 2.1 Ejecutar `compilar_y_previsualizar` sobre `abm/dashboardDetallexDesarrollador` y esperar
  `exitoso: true` — [[feedback_compilar_tras_editar_evento_js]] aplica aunque sea edición directa de
  un evento ya existente.
- [x] 2.2 Releer en frío (no confiar en el estado previo) `eventos/170771187-FORM_SCRIPTS.js` para
  confirmar que las 12 líneas de spinner (6 paneles × mostrar/ocultar) quedaron persistidas tal como
  se escribieron.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/dashboardDetallexDesarrollador.spec.js` (crearlo si no existe)
  agregando un caso que, interceptando/demorando la respuesta de cada uno de los 6 webservices
  (`PROC_GET_RESUMEN_DASH_X_DES`, `PROC_LIST_HORAS_AGENDA_SEM`, `PROC_GET_TIPOS_TAREA_DASH_X_DES`,
  `PROC_GET_TICK_RESP_DASH_X_DES`, `PROC_GET_BACKLOG_DASH_X_DES`, `PROC_GET_CUMPLIM_DASH_X_DES`),
  verifique que el spinner estándar se muestra sobre el `HTMLBOX_*` correspondiente mientras la
  respuesta está pendiente y desaparece al resolver.
- [x] 3.2 Agregar un caso que cambie el desarrollador seleccionado en `COMBO_DESARROLLADOR` y
  verifique que los 6 spinners reaparecen durante ese refresco, no solo en la carga inicial del
  formulario.

## 4. Verificación manual

- [x] 4.1 Abrir `abm/dashboardDetallexDesarrollador` contra la instancia local y confirmar
  visualmente que cada uno de los 6 paneles muestra el spinner estándar durante su carga inicial y
  durante un cambio de desarrollador en `COMBO_DESARROLLADOR`, sin ningún panel sin feedback visual
  de carga — confirmar con el desarrollador (captura o descripción explícita de lo visto).
  Confirmado por el desarrollador (soporte@jkmatesoftware.com.ar): "funciona".
