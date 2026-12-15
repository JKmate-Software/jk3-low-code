## 1. Relevamiento inicial

- [x] 1.1 Tomar el formulario `abm/areas_proyectos` en inspección (`tomar_formulario_inspeccion`
  si hace falta) y releer su `AGENTS.md`; confirmar con `obtener_estado_formulario` el estado
  actual de controles y eventos, documentando cualquier diferencia encontrada respecto a
  `abm/actividades_modelos`.

## 2. Corrección de validación de NOMBRE_AREA

- [x] 2.1 Marcar el control `CONTROL_FORM_5463` (campo `NOMBRE_AREA`) como `REQUERIDO` con
  `modificar_control`, igualando el criterio ya usado en `actividades_modelos`/`NOMBRE_ACTIVIDAD`.
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y verificar en frío -- releyendo `form.json`, no
  confiando en el estado previo -- que `CONTROL_FORM_5463` quedó con `REQUERIDO: 1`.

## 3. Corrección de otros errores detectados

- [x] 3.1 Por cada error adicional que aparezca durante el testeo (sección 4) que no sea de
  validación de `NOMBRE_AREA`: corregirlo con la tool MCP estructural que corresponda
  (`modificar_control`/`crear_evento_control`/`crear_evento_formulario`, según el caso -- nunca
  editando `form.json`/`form.html` a mano) y cerrar la tanda con `compilar_y_previsualizar` +
  relectura en frío del archivo afectado. (Encontrado: `PROCESOS_SISTEMAS.CLAVE_PRIMARIA`/
  `GENERADOR` vacíos para `1111111525` -- se corrigió por `UPDATE` directo, confirmado por el
  desarrollador, ya que no existe tool MCP para modificar esos campos de un proceso existente.)
- [x] 3.2 Si algún error requiere tocar la estructura de `AREAS_PROYECTOS` (columna o trigger
  faltante): escribir el script en `db-scripts/areas_proyectos/pendientes/<nombre>.sql` y esperar
  confirmación explícita del desarrollador antes de aplicarlo -- no asumir ejecución directa.
  (La causa real de "no funciona nada" no era la estructura de `AREAS_PROYECTOS` -- el trigger
  `CRE_AREAS_PROYECTOS`/`GEN_AREAS_PROYECTOS` ya existían y están bien -- sino la falta de registro
  en la tabla de framework `TABLAS_SISTEMAS`. Se escribió el script, se mostró al desarrollador, se
  ejecutó con su confirmación y se movió a
  `db-scripts/areas_proyectos/aplicados/20261210-registrar-tabla-sistemas.sql`.)

## 4. Verificación manual end-to-end

- [x] 4.1 Verificación manual: el desarrollador abre `abm/areas_proyectos` y confirma que carga sin
  errores en consola ni mensajes visibles (captura o descripción explícita de lo visto).
- [x] 4.2 Verificación manual: alta de un área nueva, confirmando que `COD_AREA` se genera
  automáticamente y el guardado no muestra errores.
- [x] 4.3 Verificación manual: intento de alta con `NOMBRE_AREA` vacío, confirmando que el
  formulario bloquea el guardado y muestra el mensaje de validación esperado.
- [x] 4.4 Verificación manual: edición de un área existente, confirmando que se actualiza
  `NOMBRE_AREA` sin cambiar su `COD_AREA`.
- [x] 4.5 Verificación manual: búsqueda por `NOMBRE_AREA` con y sin resultados, confirmando el
  comportamiento esperado en ambos casos.
- [x] 4.6 Verificación manual: abrir `abm/administrador_proyectos` y confirmar que `select_area` y
  la columna `COD_AREA_PROYECTO` de `GRILLA_TAREAS` siguen listando las áreas correctamente después
  de los cambios en `areas_proyectos`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/areas_proyectos.spec.js` cubriendo: apertura sin errores, alta
  exitosa con `COD_AREA` autogenerado, validación de `NOMBRE_AREA` obligatorio, edición preservando
  `COD_AREA`, y búsqueda con y sin resultados.
- [x] 5.2 Ejecutar únicamente la spec nueva (filtrando por título con `-g`, nunca la suite
  completa) y confirmar que pasa. (5/5 passed, `npm test -- specs/areas_proyectos.spec.js`, con
  confirmación explícita del desarrollador antes de correr la corrida.)

## 6. Reporte de la tarea JKmate

- [x] 6.1 Antes de cerrar, mostrarle al desarrollador el resumen de errores encontrados/corregidos
  para confirmar su contenido, y recién con esa confirmación actualizar la tarea JKmate #6969
  (`editar_tarea`, reenviando el registro completo -- no es un PATCH) con ese resumen en Markdown.
