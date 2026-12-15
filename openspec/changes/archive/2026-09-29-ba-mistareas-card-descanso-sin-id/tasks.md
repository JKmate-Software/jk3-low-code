## 1. Implementación

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, en la función que arma el HTML de la card kanban
  (línea ~499), condicionar el `<span>` del identificador: si `tarea.ES_DESCANSO` es `1`/`true`
  renderizar el texto "Descanso"; en caso contrario mantener
  `#D-${tarea.COD_ASIGNACION_JK3}`. Verificar leyendo el archivo tras el guardado que ambas ramas
  quedaron escritas.
- [x] 1.2 Confirmar que el `data-id` de la card (basado en `claveTarea(tarea)`) y el resto del
  markup de la card no se tocaron — verificar con un diff acotado a la línea modificada.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/mistareas.spec.js` (crear si no existe), agregar un caso que abra
  `abm/misTareas`, localice una card cuya tarea tenga `ES_DESCANSO = 1` y verifique que el texto
  del identificador sea "Descanso" (y no `#D-<id>`).
- [x] 2.2 En el mismo spec, agregar un caso que verifique que una card de tarea normal
  (`ES_DESCANSO = 0`) sigue mostrando `#D-<COD_ASIGNACION_JK3>`.

## 3. Verificación manual

- [x] 3.1 Con Claude in Chrome (o manualmente), abrir el tablero de `abm/misTareas` contra una
  instancia real, localizar una card de descanso y confirmar visualmente que muestra "Descanso"
  sin romper el drag & drop hacia otra columna. Pedir confirmación del desarrollador (captura o
  descripción explícita de lo visto).
