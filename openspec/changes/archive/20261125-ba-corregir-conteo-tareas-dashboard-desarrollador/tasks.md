## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_BACKLOG_DASH_X_DES` (agrega la columna de
      salida `EN_CURSO`, contando asignaciones del desarrollador con un registro abierto en
      `HORARIOS_DESARROLLADORES` — `HORARIO_FIN IS NULL` —, y actualiza `TOTAL_TAREAS` para sumar las
      4 categorías) en `db-scripts/dashboardDetallexDesarrollador/pendientes/modificar_proc_get_backlog_dash_x_des.sql`.
      Verificación: el script compila mentalmente contra el DDL actual (ver design.md - Decisions) y
      sigue la convención de comentario obligatorio (`Nombre`/`Descripción`/`Última modificación`) de
      `firebird-conventions`.
- [x] 1.2 Esperar confirmación explícita del desarrollador para ejecutar el script; una vez aplicado
      (por el agente vía `query_database` o manualmente por el desarrollador), mover el archivo a
      `db-scripts/dashboardDetallexDesarrollador/aplicados/<AAAAMMDD>-modificar_proc_get_backlog_dash_x_des.sql`.

## 2. Webservice

- [x] 2.1 Revisar/actualizar la definición de parámetros de salida del webservice existente sobre
      `PROC_GET_BACKLOG_DASH_X_DES` (tool MCP de consulta/modificación de webservice) para que incluya
      la columna nueva `EN_CURSO`. Verificación: `consultar_webservice_por_nombre` (o por código)
      muestra `EN_CURSO` entre los parámetros de salida.

## 3. JS del formulario

- [x] 3.1 Editar el evento/función existente en `abm/dashboardDetallexDesarrollador` que arma el texto
      auxiliar del panel "Sus tareas del backlog" (edición directa del `.js` en `eventos/`, es un
      evento ya existente — no requiere `crear_evento_*`) para que use "`N` tareas - `X` en curso" con
      `N = TOTAL_TAREAS` y `X = EN_CURSO` recibidos del webservice, reemplazando el texto fijo "límite
      de 4 en curso". Verificación: lectura del `.js` editado confirma que ya no queda ningún literal
      "límite de 4 en curso" ni número de límite hardcodeado.
- [x] 3.2 Confirmar que el manejo de "sin dato todavía" sigue mostrando `"-"` para `N` y `X` (no un
      número ficticio) mientras el webservice no respondió. Verificación: lectura del `.js` muestra el
      mismo patrón de placeholder `"-"` que ya usan las 3 stat-cards existentes.
- [x] 3.3 Compilar y previsualizar el formulario con `compilar_y_previsualizar`, esperar
      `exitoso: true`, y releer en frío (fresh read, buscando el `ID` puntual del control del panel)
      `form.json`/`form.html` para confirmar que el texto auxiliar quedó actualizado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar/crear `playwright/specs/dashboardDetallexDesarrollador.spec.js` con un caso que
      mockee la respuesta de `PROC_GET_BACKLOG_DASH_X_DES` (o la fixture real del entorno de test) con
      `PENDIENTE_POR_INICIAR`, `INICIADO`, `REABIERTA` y `EN_CURSO` conocidos, y verifique que el texto
      auxiliar del panel muestra "`N` tareas - `X` en curso" con `N` igual a la suma de las 4 columnas
      y `X` igual a `EN_CURSO`, y que las 3 stat-cards existentes siguen mostrando sus valores
      correspondientes sin una 4ta stat-card nueva.
- [x] 4.2 Agregar un caso que cubra el estado "sin respuesta todavía" del webservice, verificando que
      el texto auxiliar y las 3 stat-cards muestran `"-"`.
