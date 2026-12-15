## Context

Ver `proposal.md` - Why. Dos procedures arman "asignado a"/"responsable"/"desarrollador" leyendo
un alias/username en vez del nombre real:

- `PROC_GET_INFO_TICKET_PORTAL`: join 1 a 1 `USUARIOS.COD_USUARIO = D.COD_USUARIO_DESTINO`, sin
  ambigüedad de filas duplicadas.
- `GET_ASIGNACION_DESARROLLADORES`: resuelve 4 campos de nombre a partir de `COD_DESARROLLADOR`
  (no de `COD_USUARIO`), y un mismo `COD_DESARROLLADOR` puede tener más de una fila en `USUARIOS`
  (7 casos confirmados con 2 filas cada uno) — no admite JOIN directo sin duplicar filas del
  resultado.

El change `misTareas/nombre-alias-planificacion-detalle` (ya archivado) resolvió el mismo tipo de
problema para `GET_HORARIOS_ASIGNACION`, `PROC_GET_MENSAJES_ASIGNACION` y
`PROC_GET_TAREAS_ASOCIADAS`, estableciendo el patrón `COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)`
vía `COD_DESARROLLADOR`/`COD_USUARIO`, con fallback a `DESARROLLADORES.NOMBRE`/`ALIAS`. Este change
extiende el mismo patrón a los dos procedures restantes.

## Goals / Non-Goals

**Goals:**
- Mismo criterio de prioridad (`USUARIOS.NOMBRE` > `USUARIOS.ALIAS` > `DESARROLLADORES.NOMBRE` >
  `DESARROLLADORES.ALIAS`) en los 4 campos de `GET_ASIGNACION_DESARROLLADORES` y en `ASIGNADO_A`
  de `PROC_GET_INFO_TICKET_PORTAL`.
- Resolver de forma determinística qué fila de `USUARIOS` usar cuando `COD_DESARROLLADOR` tiene
  más de una.

**Non-Goals:**
- No se toca `GET_HORARIOS_ASIGNACION`/`PROC_GET_MENSAJES_ASIGNACION`/`PROC_GET_TAREAS_ASOCIADAS`
  (ya resueltos en el change anterior).
- No se completa `USUARIOS.NOMBRE` para quienes no lo tengan cargado (carga de datos, fuera de
  alcance de este change).
- No se cambian nombres/firma de ningún campo de salida de ambos procs.

## Decisions

- **Subconsulta escalar por `COD_DESARROLLADOR` en `GET_ASIGNACION_DESARROLLADORES`**: para cada
  uno de los 4 campos, reemplazar `COALESCE(DA.NOMBRE, DA.ALIAS)` por una expresión que primero
  busca en `USUARIOS` vía una subconsulta escalar y cae a `DESARROLLADORES` solo si esa subconsulta
  no devuelve fila. El proc ya resuelve `COD_USUARIO` con el mismo patrón de subconsulta escalar
  por `COD_DESARROLLADOR` (`SELECT MIN(U.COD_USUARIO) FROM USUARIOS U WHERE U.COD_DESARROLLADOR = ...`) —
  se reusa la misma forma para consistencia interna del proc, en vez de introducir un JOIN
  adicional que requeriría agregación o `FIRST`/`ROWS 1` separados.

- **Criterio de desempate cuando `COD_DESARROLLADOR` tiene más de una fila en `USUARIOS`**: elegir
  la fila con `NOMBRE` no nulo (si existe alguna), y entre esas, la de menor `COD_USUARIO`; si
  ninguna fila tiene `NOMBRE` cargado, cualquiera sirve igual (todas caen a `ALIAS` como fallback,
  y por consistencia se usa también la de menor `COD_USUARIO`). Alternativa descartada: tomar
  siempre `MIN(COD_USUARIO)` sin mirar si tiene `NOMBRE` — se descarta porque en al menos uno de
  los 7 casos duplicados podría dejar fuera justo la fila que sí tiene el nombre real cargado,
  reproduciendo el mismo bug que este change busca resolver.

- **`PROC_GET_INFO_TICKET_PORTAL` no necesita subconsulta**: su join por `COD_USUARIO` ya es 1 a 1,
  así que el fix es un `COALESCE` directo sobre las columnas ya traídas por el `LEFT JOIN`
  existente, sin introducir ninguna subconsulta nueva.

- **Ubicación de los scripts SQL**: ambos procs son compartidos por más de un formulario
  (`PROC_GET_INFO_TICKET_PORTAL` por `detalleTicket`/`detalleTicketInterno` y otros;
  `GET_ASIGNACION_DESARROLLADORES` por `misTareas` y otros) - caso contemplado en
  `db-scripts/README.md` como "raro"; se deja marcado en `tasks.md` como pendiente de definir con
  el desarrollador en qué carpeta de `db-scripts/<Formulario>/pendientes/` ubicarlos, en vez de
  asumir una.

## Risks / Trade-offs

- [El criterio de desempate (NOMBRE no nulo, luego MIN(COD_USUARIO)) es una subconsulta más
  costosa que `MIN(COD_USUARIO)` simple, evaluada por fila de `GET_ASIGNACION_DESARROLLADORES` y
  por cada uno de los 4 campos] → el proc ya ejecuta una subconsulta equivalente para `COD_USUARIO`
  en cada fila; el volumen de filas de `ASIGNACION_JK3` es acotado (tareas internas de desarrollo,
  no una tabla transaccional de alto volumen), así que el costo adicional es aceptable.
- [Los consumidores adicionales detectados con `JKMT_DONDE_SE_USA` (`abm/agendaEvento`,
  `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`, `abm/emisioncomprobantev2`,
  `abm/pruebaAdjuntos`, `abm/control_horarios_desarrolladores`) no fueron confirmados uno por uno
  como consumidores reales de los campos modificados] → riesgo ya clasificado MEDIO en
  `proposal.md` (cambio de lógica interna, misma firma); si alguno rompe, el fallback a
  ALIAS/username sigue cubriendo el caso sin nombre real cargado.
