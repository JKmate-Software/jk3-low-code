## Context

Ver `proposal.md` - Why. `GET_ASIGNACION_DESARROLLADORES` ya resuelve varios datos derivados por
tarea (`HORARIO_INICIO`, `HORARIO_FIN`, `AVANCE`, `MENSAJE_SIN_LEER`, etc.) con subconsultas
correlacionadas dentro del mismo `SELECT`; el nuevo dato de adjunto sigue ese mismo patrón.
`GET_ACTUAL_HORARIOS_DES` es más simple (un `SELECT` directo sin subconsultas propias) y necesita el
mismo dato para las tareas "en curso".

Del lado front-end, `construirTarea(tarea)` (kanban-card) y el modal de adjuntos
(`170421183-FORM_SCRIPTS.js`, función de listado de adjuntos ~línea 2229) ya resuelven si un adjunto
es imagen con el mismo criterio: `['jpg', 'jpeg', 'png', 'gif'].includes(extension)` y arman la URL
con `WebapiJKMT.webservice + '/' + item.RUTA`.

## Goals / Non-Goals

**Goals:**
- Agregar el primer adjunto (nombre/extensión/ruta) como columnas nuevas de
  `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES`, sin cambiar ninguna columna
  existente ni el resto de su lógica.
- Reusar en la kanban-card el mismo criterio de "es imagen" y de armado de URL que ya usa el modal
  de adjuntos, para no introducir una segunda fuente de verdad sobre qué extensiones cuentan como
  imagen.

**Non-Goals:**
- No se toca `GET_ARCHIVO_ASIGNACION` ni el modal de adjuntos existente.
- No se resuelve el adjunto completo (tamaño, miniatura en BD, etc.) - solo lo necesario para
  decidir "es imagen" y construir la URL.

## Decisions

- **Criterio de "primer adjunto"**: subconsulta correlacionada `SELECT FIRST 1 ... FROM
  ARCHIVO_ASIGNACION_JK3 WHERE COD_ASIGNACION_JK3 = <tarea> ORDER BY COD_ARCHIVO_ASIGNACION_JK3
  ASC`, igual al orden natural que ya produce `GET_ARCHIVO_ASIGNACION` (sin `ORDER BY` propio, pero
  iterando por PK ascendente). Se agregan 3 columnas de salida: `ADJUNTO_NOMBRE`,
  `ADJUNTO_EXTENCION`, `ADJUNTO_RUTA` (mismo naming que usa `GET_ARCHIVO_ASIGNACION` para esos
  campos: `NOMBRE`, `EXTENCION`, `RUTA`, prefijadas con `ADJUNTO_` para no chocar con columnas ya
  existentes del procedure).
  - Alternativa descartada: hacer un `LEFT JOIN` a una subconsulta con `ROW_NUMBER()`/`RANK()` -
    Firebird 3 no tiene funciones de ventana con la sintaxis simple necesaria aquí y las
    subconsultas correlacionadas ya son el patrón establecido en
    `GET_ASIGNACION_DESARROLLADORES`.
- **Reutilizar el criterio de imagen del front-end**: la kanban-card usa el mismo array
  `['jpg', 'jpeg', 'png', 'gif']` y el mismo armado de URL (`WebapiJKMT.webservice + '/' +
  ADJUNTO_RUTA`) que ya existe en la función de listado de adjuntos del modal, en vez de inventar
  una variante.
  - Alternativa descartada: que el SP devuelva un flag `ES_IMAGEN` ya calculado - se descarta
    porque la lista de extensiones consideradas "imagen" es una decisión de presentación (UI), no
    de negocio, y ya vive en JS.

## Risks / Trade-offs

- [Riesgo] La subconsulta correlacionada del primer adjunto se ejecuta por cada fila devuelta por
  `GET_ASIGNACION_DESARROLLADORES`/`GET_ACTUAL_HORARIOS_DES`, agregando costo por tarea listada →
  Mitigación: es una subconsulta `FIRST 1` sobre `ARCHIVO_ASIGNACION_JK3` filtrada por
  `COD_ASIGNACION_JK3` (ya indexada como FK), mismo orden de magnitud que las subconsultas
  correlacionadas ya existentes en `GET_ASIGNACION_DESARROLLADORES` (`HORARIO_INICIO`,
  `HORARIO_FIN`, `AVANCE`, `MENSAJE_SIN_LEER`).
