## 1. Investigación del origen del problema

- [x] 1.1 Ubicar en el código C# del controlador `abm` el método `getBusqueda` y confirmar si la
      proyección de columnas que arma la respuesta es completamente genérica (ej. todas las
      columnas de la tabla del proceso) o depende de una lista/configuración por proceso.
      Verificación: documentar en un comentario de PR o en el propio cambio cuál de las dos
      alternativas aplica, citando el archivo/método real inspeccionado.
      **Resultado:** no se encontró código C# del controlador `abm` en este repo (confirmado:
      no es parte de `JK3-ADA/Forms/*`). En su lugar se confirmó por evidencia empírica + lectura
      de `TABLAS_SISTEMAS_BROW_ABM`/`PROC_GET_CAMPOS_BROWSER_TABLA` que la proyección es
      configuración por tabla (ver `design.md` - Context), no código. `api/cABMForm.js` es
      idéntico entre `abm/sprints_tareas_actividades` y `abm/procesos_proyectos` (diff sin
      salida), descartando que el filtro esté en el frontend.
- [x] 1.2 Confirmar con una llamada real (DevTools o log) qué columnas trae hoy la respuesta de
      `getBusqueda` para `proceso: "abm/sprints_tareas_actividades"`, para verificar si
      `DESCRIPCION` ya viene en el payload y solo falta pintarla en el frontend, o si falta del
      lado del backend. Verificación: captura de la respuesta JSON real (red o log) adjunta al
      cambio.
      **Resultado:** no se hizo captura de red (sin Claude in Chrome en este repo), pero se
      confirmó la causa por la vía de datos: la tabla real del proceso es `PROYECTOS_SPRINTS`
      (no `SPRINTS_TAREAS_ACTIVIDADES`) y no tiene ninguna fila en `TABLAS_SISTEMAS_BROW_ABM`,
      a diferencia de `PROCESOS_PROYECTOS` que sí tiene una fila para `NOMBRE` y muestra esa
      columna correctamente.

## 2. Fix de la columna faltante

- [x] 2.1 Dar de alta en `TABLAS_SISTEMAS_BROW_ABM` una fila para
      `NOMBRE_TABLA='PROYECTOS_SPRINTS'`, `CAMPO_TABLA='DESCRIPCION'`,
      `NOMBRE_ETIQUETA='Nombre'`, `ES_BUSQUEDA=1`, `ACTIVO=1` (análoga a la fila existente
      de `PROCESOS_PROYECTOS`/`NOMBRE`). **Aplicado por el desarrollador** (confirmado:
      `COD_TABLAS_SISTEMAS_BROW_ABM 15366`); script movido a
      `db-scripts/sprints_tareas_actividades/aplicados/
      20261210-agregar_descripcion_browser_abm_proyectos_sprints.sql`.
      La etiqueta se insertó inicialmente como `'Descripcion'` y se corrigió a `'Nombre'`
      (coincide con `TITULO` del control `CONTROL_FORM_11112629` en `form.json`) con el `UPDATE`
      ya **aplicado por el desarrollador**, movido a
      `db-scripts/sprints_tareas_actividades/aplicados/
      20261210-corregir_etiqueta_descripcion_browser_abm_proyectos_sprints.sql` (confirmado:
      `NOMBRE_ETIQUETA='Nombre'` en `COD_TABLAS_SISTEMAS_BROW_ABM 15366`).
      Verificación visual en instancia real pendiente (ver task 4.1).
- [x] 2.2 No requiere cambios de código: no se toca `api/cABMForm.js` (genérico, sin filtro) ni
      hay backend C# de este proceso en este repo para modificar. Confirmado durante la
      investigación de 1.1 — no quedó ningún cambio de código pendiente, solo el script de datos
      de 2.1.
- [x] 2.3 Confirmar que `seleccionar()` en `api/cABMForm.js` sigue identificando y cargando el
      registro elegido por `NRO_REGISTRO` sin cambios, con la columna nueva ya visible.
      Verificación: confirmado por Playwright (ver 3.2) — seleccionar un registro desde el
      browser con la columna `NOMBRE` visible carga el mismo registro, identificado por
      `NRO_REGISTRO`/`clave`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar o actualizar `playwright/specs/sprints_tareas_actividades.spec.js` con un caso
      que abra el browser de búsqueda de `abm/sprints_tareas_actividades` y verifique que la
      tabla de resultados muestra una celda no vacía de `DESCRIPCION` además de `NRO_REGISTRO`
      (cubre el `Requirement: Columna descriptiva en el browser de búsqueda`).
      **Hecho:** test `el browser de búsqueda muestra la columna NOMBRE (DESCRIPCION) además de
      NRO_REGISTRO` — pasa. Se descubrió en el camino que el template real de este formulario no
      usa el modal `#modal-brw-abm` (está comentado/no se usa) sino un panel inline
      "Filtros"/"Registros" con `#contiene-busqueda-abm` como filtro de texto; documentado en el
      comentario del spec.
- [x] 3.2 Agregar un caso que seleccione un registro desde ese browser y verifique que el
      formulario carga el registro correcto (cubre el `Requirement: Selección de registro sin
      cambios de comportamiento`).
      **Hecho:** test `seleccionar un registro desde el browser de búsqueda carga el registro
      correcto` — pasa. Suite completa de `sprints_tareas_actividades.spec.js` corrida: 5/5 OK.

## 4. Verificación manual

- [x] 4.1 Verificación manual, con confirmación del desarrollador (captura de pantalla
      preferentemente): abrir en la instancia real el browser de búsqueda de
      `abm/sprints_tareas_actividades` y confirmar visualmente que la columna `DESCRIPCION` se ve
      correctamente alineada y legible junto a `NRO_REGISTRO`, incluyendo un caso con
      `DESCRIPCION` vacía/nula.
      **Confirmado por el desarrollador** (2026-12-10) tras verificar en la instancia real.
