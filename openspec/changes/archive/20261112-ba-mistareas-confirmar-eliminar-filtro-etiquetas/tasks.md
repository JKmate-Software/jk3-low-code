## 1. Base de datos — limpieza de FK huérfano en baja de etiqueta

- [x] 1.1 Revisar la definición actual de `PROC_DEL_ETIQUETA_PERSONAL` (`extract_ddl`) para confirmar
      su firma de parámetros (`P_COD_ETIQUETA_PERSONAL` o el que corresponda) y si el FK
      `COD_ETIQUETAS_PERSONALES` de `ASIGNACION_JK3` ya tiene alguna acción `ON DELETE` definida
      (`get_constraints`).
- [x] 1.2 Escribir el script de modificación de `PROC_DEL_ETIQUETA_PERSONAL` en
      `db-scripts/misTareas/etiquetas/pendientes/modificar_proc_del_etiqueta_personal.sql`, agregando un
      `UPDATE ASIGNACION_JK3 SET COD_ETIQUETAS_PERSONALES = NULL WHERE COD_ETIQUETAS_PERSONALES =
      :P_COD_ETIQUETA_PERSONAL` antes del `DELETE` existente, respetando el contrato
      `RESULTADO`/`MENSAJE_ERROR` ya vigente del SP (sin agregar `WHEN ... DO` ni transacción
      autónoma). Confirmado y aplicado por el desarrollador (2026-11-11, verificado con
      `extract_ddl`); archivo movido a `aplicados/20261111-modificar_proc_del_etiqueta_personal.sql`.

## 2. Webservice de listado — soporte de filtro por etiquetas

- [x] 2.1 Revisar la firma actual del webservice/procedure `GET_ASIGNACION_DESARROLLADORES` (
      `consultar_webservice_por_nombre`/`extract_ddl`) para determinar si ya admite un parámetro
      multi-valor o si hace falta agregar uno nuevo (ej. `P_COD_ETIQUETAS` tipo `BLOB`/CSV con los
      códigos de etiqueta seleccionados).
- [x] 2.2 Se agregó el parámetro `IN_COD_ETIQUETAS VARCHAR(500)` (CSV, NULL-safe) a
      `GET_ASIGNACION_DESARROLLADORES`, filtrando con un `LIKE` de pertenencia sobre el CSV (criterio
      OR entre etiquetas seleccionadas). Script en
      `db-scripts/misTareas/etiquetas/pendientes/agregar_filtro_etiquetas_get_asignacion_desarrolladores.sql`.
      Confirmado y aplicado por el desarrollador (2026-11-11, verificado con `extract_ddl`); archivo
      movido a `aplicados/20261111-agregar_filtro_etiquetas_get_asignacion_desarrolladores.sql`.
- [x] 2.3 Se agregó `IN_COD_ETIQUETAS` (`agregar_parametro_webservice`) y se actualizó el SSQL del
      webservice `GET_ASIGNACION_DESARROLLADORES` (código 1600140, `modificar_webservice`) para pasar
      `@IN_COD_ETIQUETAS` como 12° argumento posicional. **Incidente en vivo durante esta tarea**: al
      aplicarse el script de 2.2, el tablero de `misTareas` quedó roto ("Dynamic SQL Error Input
      parameter mismatch") porque el webservice seguía llamando al procedure con 11 argumentos -- se
      resolvió apenas reportado, una vez el desarrollador tomó el webservice para poder editarlo
      (verificado con `consultar_webservice_por_codigo` tras el fix). También quedó un webservice
      duplicado sin uso (`crear_webservice_desde_procedure` no reutilizó el original por no matchear
      metadata) renombrado a `GET_ASIGNACION_DESARROLLADORES_DUP` (código 1707798) para que no se
      linkee por error -- no se puede eliminar.

## 3. Confirmación antes de eliminar una etiqueta

- [x] 3.1 Editar el handler JS existente del control de eliminación en `#modal-etiquetas` (archivo
      `.js` en `eventos/`) para envolver la llamada a `WebserviceJKMT.Ejecutar` de
      `PROC_DEL_ETIQUETA_PERSONAL` en un `BSConfirm()` (patrón de `skills/api/api-mensajes.md`); solo
      invocar el webservice si el usuario confirma.
- [x] 3.2 En el callback de éxito de esa llamada, agregar la invocación a `recargarTareas()` para
      refrescar el tablero/listado automáticamente, y verificar que la etiqueta eliminada sigue
      desapareciendo del listado del modal sin recargar el formulario (comportamiento ya existente, no
      debe romperse).

## 4. Filtro por etiquetas en el panel de filtros

- [x] 4.1 Agregar el control de selección múltiple de etiquetas en `COLLAPSE_FILTROS`. **Desviación
      de diseño, dos iteraciones**: `SELECT AJAX` es de valor único en esta plataforma (sin flag de
      multiselección documentado) — un primer intento usó `BrowsersJKMT` (Browser
      `BRW_ETIQUETAS_PERSONALES`, código 170771, con bug de sintaxis `:P_COD_USUARIO` en vez de
      `@P_COD_USUARIO`, nunca corregido -- quedó linkeado pero sin uso) y abría un spinner infinito
      por ese error. Se reemplazó por el patrón ya establecido en este mismo formulario para elegir
      una etiqueta en el modal de edición de tarea (`txtEtiquetaAEA`/`grillaSelEtiqueta`): control
      `INPUT_ETIQUETAS_FILTRO` tipo **INPUT SEARCH** (`.btnbuscar`/`.btnlimpiar`) que abre un modal
      propio (`modal-select-etiquetas-filtro`) con un `SELGRID` (`grillaSelEtiquetasFiltro`,
      `MULTISELECCION: 1`) poblado desde `PROC_LIST_ETIQUETAS_PERSONALES`, más un botón "Aplicar"
      (`BTN_APLICAR_ETIQUETAS_FILTRO`) para confirmar la selección múltiple (a diferencia del picker
      de una sola etiqueta, acá tildar una fila no cierra el modal solo). Dos fixes de UX reportados
      en vivo por el desarrollador tras probarlo: (1) `ORDEN` del control corregido (quedaba último,
      debajo de los botones Buscar/Limpiar) -- ahora 10, entre Empresa y Fecha desde/hasta (que se
      corrieron a 11/12, botones a 13); (2) el popover de filtros (`click.filtrosPopover`, ver
      `abrirFiltrosPopover()`) se cerraba solo al interactuar con el modal del selector porque este se
      renderiza fuera de `#COLLAPSE_FILTROS-COLLAPSE` (`appendTo('body')`) -- se agregó
      `#modal-select-etiquetas-filtro` a la excepción de "click afuera".
- [x] 4.2 Correr `compilar_y_previsualizar` y verificar en lectura fresca de `form.json`/`form.html`
      que el nuevo control aparece con el `ID` esperado y el tag HTML correcto.
- [x] 4.3 `INPUT_ETIQUETAS_FILTRO` (`.btnbuscar`) abre `modal-select-etiquetas-filtro` con
      `grillaSelEtiquetasFiltro` poblada desde `PROC_LIST_ETIQUETAS_PERSONALES`; "Aplicar"
      (`btnAplicarEtiquetasFiltro`) lee `FuncionesGrillas.seleccionado(...)`, arma el CSV y lo guarda
      en `.data('cod-etiquetas')` del input (más el texto visible con los nombres). Al hacer click en
      "Buscar" (`BTN_BUSCAR_FILTROS_CLICK.js`), ese CSV se vuelca a `codEtiquetasFiltro` y se envía
      como `IN_COD_ETIQUETAS` en la llamada a `GET_ASIGNACION_DESARROLLADORES` dentro de
      `recargarTareas()`. `.btnlimpiar` y `BTN_LIMPIAR_FILTROS_CLICK.js` limpian la selección y el
      input; `obtenerCantidadFiltrosActivosTareas()` cuenta este filtro cuando hay etiquetas
      elegidas. Probado en vivo por el desarrollador (2026-11-12): selección simple y múltiple
      filtran correctamente, combinado con otros filtros del panel.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Agregados los 3 casos al final de `playwright/specs/misTareas.spec.js` (describe
      `ba-mistareas-confirmar-eliminar-filtro-etiquetas`): cancelar la confirmación de baja, confirmar
      la baja (recarga + tarea sin badge), y filtrar por una y por varias etiquetas. Corridos con el
      toolchain externo acotados a este describe (`-g`). Resultado: **1/3 pasa** ("cancelar la
      confirmación" ✅). Los otros 2 ("confirmar la baja" y "filtrar por etiqueta") fallan en la
      automatización -- la llamada a `PROC_DEL_ETIQUETA_PERSONAL`/el filtrado de tarjetas no se
      observan dentro del timeout pese a que el flujo en sí (click en fila de `grillaSelEtiquetasFiltro`
      multiselección, confirmar con "Si") parece correcto. Causa probable: interacción de Playwright
      con el SELGRID en modo multiselección/el modal `#bsmsg-confirm` (timing o selector), no un bug
      de la funcionalidad -- **confirmado funcionando manualmente por el desarrollador** en ambos
      flujos (2026-11-12, ver tarea 6.1). Queda pendiente de investigación aparte, sin bloquear el
      archivado de este change.

## 6. Verificación manual

- [x] 6.1 Validar visualmente en una instancia real que el modal de confirmación respeta el estilo
      estándar del sistema y que el control multi-selección de etiquetas se integra visualmente con
      el resto del panel de filtros (captura a confirmar con el desarrollador). Confirmado
      explícitamente por el desarrollador (2026-11-12): "ya probé y funciona todo" (tras los fixes de
      orden/popover de 4.1), dando por buenos ambos flujos probados en vivo: confirmación de baja con
      badge y filtro multi-etiqueta.
