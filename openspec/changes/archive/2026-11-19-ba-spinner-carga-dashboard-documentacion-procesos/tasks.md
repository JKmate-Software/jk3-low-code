## 1. Placeholder neutro en stat-cards de "Consultar documentación"

- [x] 1.1 Usar `modificar_control` para cambiar el valor inicial de `STAT_CONSULTA_GUIA_USUARIO_VALOR`,
      `STAT_CONSULTA_GUIA_TECNICA_VALOR`, `STAT_CONSULTA_VIDEO_VALOR`, `STAT_CONSULTA_SIN_DOC_VALOR` y
      sus controles `_SUB` correspondientes de `"28 / 64"`/`"44%"`/etc. al placeholder `"-"` (mismo
      valor que ya usan las stat-cards de "Prioridad de tickets"); verificar con
      `compilar_y_previsualizar` (`exitoso: true`) y releer en frío el `form.html` buscando los IDs
      de estos controles para confirmar que ya no queda ningún valor mock hardcodeado.

## 2. Overlay de carga en las stat-cards de "Prioridad de tickets"

- [x] 2.1 En `eventos/170771186-FORM_onLoad.js`, envolver la llamada a
      `WebserviceJKMT.Ejecutar('PROC_GET_STATS_PRIORIDAD_DASHD', ...)` dentro de
      `cargarStatsPrioridadTickets()` con `mostrarSpinnerCarga('#HTMLBOX_STATS_PRIORIDAD_TICKETS')`
      antes de la llamada y `ocultarSpinnerCarga('#HTMLBOX_STATS_PRIORIDAD_TICKETS')` tanto en el
      callback de éxito como en el de error (sin alterar el `BSAlert` de error ya existente);
      verificar abriendo el formulario y observando el spinner sobre ese contenedor mientras carga.

## 3. Overlay de carga en las stat-cards de "Consultar documentación"

- [x] 3.1 En el mismo archivo, envolver la llamada a
      `WebserviceJKMT.Ejecutar('PROC_GET_STATS_CONSULTA_DASHD', ...)` dentro de
      `cargarStatsConsultarDocumentacion()` con `mostrarSpinnerCarga('#HTMLBOX_STATS_CONSULTAR_DOC')`
      antes de la llamada y `ocultarSpinnerCarga('#HTMLBOX_STATS_CONSULTAR_DOC')` en éxito y en
      error; verificar que, al cambiar a la vista "Consultar documentación", se vea el spinner y
      ningún valor mock antes de que resuelva la llamada.

## 4. Overlay de carga en el panel "Motivo de los tickets" (carga inicial y cambio de período)

- [x] 4.1 Envolver la llamada a `WebserviceJKMT.Ejecutar('PROC_GET_MOTIVO_TICKETS_DASHD', ...)`
      dentro de `cargarMotivoTickets(periodo)` con `mostrarSpinnerCarga('#HTMLBOX_PANEL_MOTIVO_TICKETS')`
      antes de la llamada y `ocultarSpinnerCarga('#HTMLBOX_PANEL_MOTIVO_TICKETS')` en éxito y en
      error, asegurando que esto se dispare tanto en la carga inicial (`cargarMotivoTickets('SEMANA')`
      desde `FORM_onLoad`) como en cada cambio de período desde los botones "Esta semana"/"Este
      mes"/"Todos"; verificar que el overlay cubra el panel completo (`#HTMLBOX_PANEL_MOTIVO_TICKETS`,
      que engloba `#BARRA_MOTIVO_TICKETS` y `#LEYENDA_MOTIVO_TICKETS`) y que no se vea la
      barra/leyenda del período anterior mientras el overlay está visible.

## 5. Compilación y verificación conjunta

- [x] 5.1 Correr `compilar_y_previsualizar` después de la tanda completa de cambios (controles +
      eventos) y confirmar `exitoso: true`; releer en frío `eventos/170771186-FORM_onLoad.js` y las
      secciones de `form.html` de los controles tocados en el paso 1 para confirmar que el contenido
      persistido coincide con lo esperado.
- [x] 5.2 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura):
      abrir `abm/dashboardDocumentacionProcesos` y confirmar visualmente los 5 criterios de
      aceptación de la tarea JKmate #6839 — spinner visible en los 3 bloques durante la carga
      inicial, spinner visible (sin dato del período anterior) al cambiar de período en "Motivo de
      los tickets", ausencia de valores mock en "Consultar documentación", y ocultamiento correcto
      del spinner ante un error simulado de alguno de los tres webservices.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear/actualizar `playwright/specs/dashboardDocumentacionProcesos.spec.js` cubriendo: (a)
      al entrar a la vista "Prioridad de tickets", el overlay de carga es visible sobre
      `#HTMLBOX_STATS_PRIORIDAD_TICKETS` antes de que aparezcan los valores de las stat cards; (b) al
      cambiar a la vista "Consultar documentación", el overlay es visible sobre
      `#HTMLBOX_STATS_CONSULTAR_DOC` y ningún valor mock (`"28 / 64"`, `"44%"`) llega a mostrarse; (c)
      el panel "Motivo de los tickets" muestra el overlay en la carga inicial y, al cambiar de
      período, vuelve a mostrarlo sin dejar ver la barra/leyenda del período anterior.
