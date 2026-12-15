## 1. Investigación previa

- [x] 1.1 Ubicar en `dependencias/dependencias.json` del formulario y/o con `search_objects`/
      `get_dependencies` (máximo 1-2 búsquedas puntuales) las tablas/vistas de tickets, tareas y
      agenda a consultar, y confirmar cómo está cargado hoy (si lo está) el origen de datos de
      `COMBO_DESARROLLADOR_JKSEARCH`. Verificado cuando se identifican los nombres reales de esos
      objetos o se documenta que no se encontraron tras las búsquedas permitidas (en ese caso,
      preguntar al desarrollador antes de seguir).
- [x] 1.2 Leer `form.json` del formulario y confirmar las propiedades actuales de
      `COMBO_DESARROLLADOR_JKSEARCH` y `HTMLBOX_STAT_CARDS_RESUMEN` (dataset, eventos ya
      enlazados, condición de visibilidad por `ES_ADMIN`). Verificado con una lectura puntual del
      `ID` de ambos controles en `form.json`.

## 2. Stored procedure y webservice

- [x] 2.1 Redactar el script del stored procedure `PROC_GET_RESUMEN_DASH_X_DES` (parámetro
      `P_COD_DESARROLLADOR`, contrato `RESULTADO`/`MENSAJE_ERROR` + las 5 métricas de salida:
      tickets atendidos, tareas del backlog cerradas, tiempo de ciclo, reaperturas 30 días, y horas
      cargadas calculadas únicamente desde los registros de agenda) y escribirlo en
      `db-scripts/dashboard_detallex_desarrollador/pendientes/crear_proc_get_resumen_dash_x_des.sql`.
      Verificado cuando el archivo existe con el SQL completo, siguiendo `firebird-conventions`
      (naming, tipos de dato, sin `WHEN...DO` ni `AUTONOMOUS TRANSACTION` salvo pedido explícito).
- [x] 2.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
      ejecutarlo. Verificado cuando el desarrollador confirma por escrito la ejecución (o indica
      que lo corre él mismo).
- [x] 2.3 Tras la confirmación, ejecutar el script vía `query_database` (si el agente puede) o
      esperar que el desarrollador lo corra manualmente; en ambos casos mover el archivo a
      `db-scripts/dashboard_detallex_desarrollador/aplicados/AAAAMMDD-crear_proc_get_resumen_dash_x_des.sql`
      recién cuando la ejecución está confirmada. Verificado cuando el archivo aparece en
      `aplicados/` con el prefijo de fecha correcto.
- [x] 2.4 Dar de alta el webservice `PROC_GET_RESUMEN_DASH_X_DES` con
      `crear_webservice_desde_procedure` (pasando solo `nombreProcedure`) y linkearlo al
      formulario en la misma llamada. Verificado con la respuesta de la tool (`reutilizado:
      false` en el alta, o `true` si ya existía) y la aparición del webservice en
      `dependencias/dependencias.json` del formulario.

## 3. Combo de desarrollador

- [x] 3.1 Conectar `COMBO_DESARROLLADOR_JKSEARCH` al origen de datos real de desarrolladores
      (browser/webservice ya existente identificado en 1.1, o uno nuevo si no hay) sin modificar
      su condición de visibilidad por `ES_ADMIN`, usando `modificar_control` para ajustar
      `DATASET`/propiedades del combo. Verificado leyendo el `ID` del control en `form.json` tras
      `compilar_y_previsualizar` y confirmando el nuevo dataset.
- [x] 3.2 Implementar en el evento `onLoad` del formulario (o el que corresponda) la preselección
      por defecto del desarrollador del usuario actual de la sesión en el combo. Verificado
      manualmente abriendo el formulario con un usuario admin y confirmando que el combo queda
      preseleccionado.

## 4. Stat cards con datos reales

- [x] 4.1 Crear/editar la función JS (`SCRIPT` del formulario) que invoca
      `WebserviceJKMT.Ejecutar('PROC_GET_RESUMEN_DASH_X_DES', {P_COD_DESARROLLADOR: ...}, ...)` y
      repinta `HTMLBOX_STAT_CARDS_RESUMEN` con los 5 valores reales devueltos, reemplazando el
      hardcode actual, con un color distinto por card. Verificado releyendo el `.js` del evento
      tras guardarlo y confirmando que ya no quedan los valores de ejemplo hardcodeados.
- [x] 4.2 Llamar a esa función desde el `onLoad` del formulario (con el desarrollador
      preseleccionado) y desde el evento de cambio de `COMBO_DESARROLLADOR_JKSEARCH` (con el
      desarrollador recién elegido), usando `crear_evento_control` si el evento de cambio del
      combo todavía no existe, o editando el `.js` existente si ya está creado. Verificado
      revisando que ambos puntos de entrada llamen a la misma función sin duplicar lógica.
- [x] 4.3 Ejecutar `compilar_y_previsualizar` del formulario y, con una lectura fresca de
      `form.json`/`form.html`, confirmar que `COMBO_DESARROLLADOR_JKSEARCH` y
      `HTMLBOX_STAT_CARDS_RESUMEN` compilaron sin errores. Verificado con `exitoso: true` en la
      respuesta de la tool y la presencia esperada de ambos controles en `form.html`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/dashboardDetallexDesarrollador.spec.js` cubriendo:
      combo poblado y preseleccionado con el usuario actual al cargar (como admin), stat cards con
      valores reales (no los hardcodeados de ejemplo) tras la carga inicial, y repintado de las
      stat cards al cambiar la selección del combo a otro desarrollador. Verificado con los tests
      pasando contra la instancia local (`playwright/local/<Instancia>.json`).

## 6. Verificación manual

- [x] 6.1 Confirmar visualmente (con el desarrollador) que las 5 stat cards muestran colores
      distintos entre sí y que los valores de "Horas cargadas" coinciden con los registros de
      agenda del desarrollador seleccionado, ya que ese cruce no es verificable solo por
      Playwright sin datos de agenda reales conocidos de antemano.
