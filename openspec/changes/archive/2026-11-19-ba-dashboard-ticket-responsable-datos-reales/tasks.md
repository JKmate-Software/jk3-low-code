## 1. Base de datos — stored procedure

- [x] 1.1 Escribir el script del SP `PROC_GET_TICK_RESP_DASH_X_DES` (ver `design.md` - Decisions,
      columnas de salida y contrato `RESULTADO`/`MENSAJE_ERROR`) en
      `db-scripts/dashboardDetallexDesarrollador/pendientes/crear_proc_get_tick_resp_dash_x_des.sql`,
      sin ejecutarlo contra la base. Verificar que el archivo exista en esa ruta y que el nombre del
      SP mida ≤31 caracteres.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Una vez
      confirmado y aplicado (por el agente vía `query_database` o manualmente por el desarrollador),
      mover el archivo a `db-scripts/dashboardDetallexDesarrollador/aplicados/` con prefijo de fecha
      `AAAAMMDD-` y verificar que el SP exista en el esquema (`extract_ddl`/`search_objects`).

## 2. Webservice

- [x] 2.1 Crear el webservice `PROC_GET_TICK_RESP_DASH_X_DES` con `crear_webservice_desde_procedure`
      (una vez aplicado el SP) y verificar en la respuesta que quedó linkeado al formulario
      `abm/dashboardDetallexDesarrollador`.
- [x] 2.2 Declarar el webservice nuevo en
      `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/dependencias/dependencias.json` y
      verificar que aparezca en el archivo.

## 3. Layout y color de HTMLBOX_TICKETS_RESPONSABLE

- [x] 3.1 Con `modificar_control` sobre `HTMLBOX_TICKETS_RESPONSABLE` (170772703), cambiar `mb-3` a
      `my-2` en el `<span class="small fw-medium text-secondary d-block">` del texto auxiliar
      ("X abiertos hoy").
- [x] 3.2 Con `modificar_control`, cambiar `mb-1` a `my-2` en los tres
      `<p class="text-uppercase text-secondary fw-semibold">` de las stat-cards del panel.
- [x] 3.3 Con `modificar_control`, ajustar el bloque de tiempo promedio de primera respuesta para
      que `#ticket-resp-tiempo-promedio` y `#ticket-resp-tiempo-promedio-comparativo` queden en la
      misma línea (quitar/reemplazar el `d-block` del segundo `<span>`), preservando `text-end` en
      el contenedor.
- [x] 3.4 Con `modificar_control`, quitar la clase `border-top` del último
      `<div class="d-flex align-items-center justify-content-between border-top pt-2">` del panel
      (queda `d-flex align-items-center justify-content-between pt-2`).
- [x] 3.5 Con `modificar_control`, reemplazar los 3 `style="border-top: 3px solid #HEX"` inline de
      las stat-cards por `data-stat-metrica="<clave>"`, agregando las 3 claves nuevas (colores
      #E74C3C, #D97706, #94A3B8) a `COLORES_METRICA_STATCARD` en `plantilla.js` de "Portal de
      Tickets".
- [x] 3.6 Ejecutar `compilar_y_previsualizar` y verificar con una lectura puntual del control
      170772703 en `form.html` que los cambios de 3.1-3.5 quedaron aplicados.

## 4. Integración de datos reales en el onLoad

- [x] 4.1 Agregar la función `cargarPanelTicketsResponsable` en `SCRIPT`
      (`eventos/170771187-FORM_SCRIPTS.js` o donde vivan las funciones hermanas) que invoca
      `WebserviceJKMT.Ejecutar()` sobre `PROC_GET_TICK_RESP_DASH_X_DES` con `P_COD_USUARIO` y pinta
      los 5 valores del panel (abiertos hoy, esperan respuesta, con tarea en curso, esperan cliente,
      tiempo promedio + comparativo).
- [x] 4.2 Llamar `cargarPanelTicketsResponsable` desde `onLoad` del formulario
      (`eventos/170771187-FORM_onLoad.js`) con el desarrollador preseleccionado, siguiendo el mismo
      patrón que las llamadas existentes a `PROC_GET_RESUMEN_DASH_X_DES`/
      `PROC_GET_TIPOS_TAREA_DASH_X_DES`.
- [x] 4.3 Llamar `cargarPanelTicketsResponsable` también desde el handler de cambio de
      `COMBO_DESARROLLADOR_JKSEARCH`, para que el panel se recalcule al cambiar de desarrollador.
- [x] 4.4 Ejecutar `compilar_y_previsualizar` y verificar en frío (releyendo `form.html`/los `.js`
      de eventos) que el panel ya no muestra los valores de ejemplo fijos ("4 abiertos hoy", "3,5
      h", etc.) sino el resultado de la llamada al webservice.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/dashboardDetallexDesarrollador.spec.js` con un caso que
      verifique que el panel "Tickets donde es responsable" muestra valores numéricos distintos de
      los literales mock originales ("4", "3,5 h") tras cargar el formulario.
- [x] 5.2 Agregar un caso que, cambiando `COMBO_DESARROLLADOR_JKSEARCH` (como admin), verifique que
      los valores del panel se actualizan (nueva llamada de red a
      `PROC_GET_TICK_RESP_DASH_X_DES`/su webservice).
- [x] 5.3 Agregar un caso que verifique, inspeccionando el DOM del panel, que ninguna de las 3
      stat-cards tiene `style="border-top"` inline y que cada una tiene `data-stat-metrica`.

## 6. Verificación manual

- [x] 6.1 Confirmación del desarrollador (con captura) de que el espaciado (`my-2`) y la línea única
      del tiempo promedio + comparativo se ven correctamente en el formulario real, ya que es un
      detalle visual que Playwright no puede validar con certeza por sí solo.
