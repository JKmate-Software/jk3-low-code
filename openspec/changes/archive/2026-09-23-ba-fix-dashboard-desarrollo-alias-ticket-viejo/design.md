## Context

Ver `proposal.md` - Why. `PROC_GET_DASH_DES_RECONOC` (SP existente, `COD_METODO_WEBSERVICE`
1704240) resuelve hoy `TICKET_VIEJO_DEV_ALIAS` vía `ASIGNACION_JK3` + `HORARIOS_DESARROLLADORES`
buscando una tarea de desarrollo con `PORCENTAJE_FIN = 100` asociada al `NRO_TICKET` del ticket
más viejo. Ese concepto no corresponde a "quién finalizó el ticket": el reconocimiento existe para
premiar al desarrollador que destrabó el ticket, no a quien tenga una tarea marcada 100% completa
sin relación necesaria con la acción de finalizar.

El SP ya calcula, en su lógica de "ticket más viejo", el registro de `DET_RECLAMOS_CLIENTES` que
matchea `ER.FINALIZADO=1`/`RR.CERRADO=1` (usado para determinar `TICKET_VIEJO_COD_RECLAMO`). La
hipótesis de causa raíz (no confirmada todavía contra el evento/webservice real de "finalizar
ticket") es que ese mismo registro tiene `COD_MENSAJE_CLIENTE`, que permite encadenar
`MENSAJES_CLIENTES.COD_USUARIO` → `USUARIOS.COD_DESARROLLADOR` → `DESARROLLADORES.ALIAS`.

## Goals / Non-Goals

**Goals:**
- Reemplazar la cadena de resolución de `TICKET_VIEJO_DEV_ALIAS` dentro de
  `PROC_GET_DASH_DES_RECONOC` sin cambiar su firma (mismos parámetros de entrada, mismos campos de
  salida) — es un cambio de lógica interna, no de contrato.
- Alinear la jerarquía visual del sub-bloque "Destrabó el más viejo" con la de "Mejor
  Desarrollador" en `eventos/170421184-FORM_SCRIPTS.js`.

**Non-Goals:**
- No se toca la resolución de `MEJOR_DEV_*` ni de `RACHA_DIAS_SIN_REAPERTURAS`.
- No se agregan parámetros de entrada ni campos de salida nuevos al SP (ver Riesgos: agregar
  campos sería BAJO riesgo si hiciera falta, pero no está en el alcance de esta propuesta).
- No se cambia el cálculo del período (semana calendario), ya resuelto en el requirement homónimo
  de `reconocimiento-semana`.

## Decisions

**Cadena de resolución de `TICKET_VIEJO_DEV_ALIAS`:** usar
`DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE` → `MENSAJES_CLIENTES.COD_USUARIO` →
`USUARIOS.COD_DESARROLLADOR` → `DESARROLLADORES.ALIAS`, sobre el mismo registro que el SP ya usa
hoy para identificar el cierre del ticket más viejo (`ER.FINALIZADO=1`/`RR.CERRADO=1`). Alternativa
descartada: mantener la cadena vía `ASIGNACION_JK3`/`HORARIOS_DESARROLLADORES` y solo usarla como
fallback -- se descarta porque el problema de fondo es que ese concepto (tarea 100% completa) no
equivale a "quién finalizó", así que mezclarlo como fallback seguiría devolviendo alias incorrectos
en casos donde sí hay una tarea 100% completa de otro desarrollador distinto al que finalizó.

**Cambio en tabla real, no en vista:** se edita el cuerpo de `PROC_GET_DASH_DES_RECONOC`
directamente (no hay vista intermedia involucrada), consistente con "no poner lógica de negocio en
vistas" de `firebird-conventions`.

**Sin captura de excepciones nueva:** el cambio no agrega ningún bloque `WHEN ... DO` -- si la
cadena de joins no encuentra un desarrollador, `TICKET_VIEJO_DEV_ALIAS` simplemente queda `NULL`
(igual que hoy), y el fallback visual se resuelve del lado del JS (ver requirement ADDED en
`specs/dashboard_desarrollo/reconocimiento-semana/spec.md`).

**Fallback visual:** cuando `TICKET_VIEJO_DEV_ALIAS` viene vacío/nulo, el círculo de avatar muestra
un placeholder neutro (iniciales genéricas, p. ej. "?" o un ícono), nunca `T-<numero_ticket>` --
de forma consistente con que el círculo de avatar es siempre "avatar de desarrollador", nunca
"identificador de ticket".

## Risks / Trade-offs

- [La hipótesis de la cadena `DET_RECLAMOS_CLIENTES` → `MENSAJES_CLIENTES` → `USUARIOS` →
  `DESARROLLADORES` no fue confirmada contra el evento/webservice real que inserta el registro de
  finalización] → Mitigación: primera tarea de implementación es trazar ese evento/webservice
  (búsqueda acotada, 1-2 intentos) antes de escribir el SQL definitivo; si la hipótesis no aplica,
  ajustar la cadena real sin cambiar el requirement (que solo exige "resolver a quien ejecutó la
  finalización", no una tabla puntual).
- [Un ticket finalizado por un usuario que no está mapeado a ningún `DESARROLLADOR` en `USUARIOS`
  (p. ej. finalizado por un usuario de soporte no-desarrollador)] → Mitigación: cubierto por el
  fallback visual definido arriba; `TICKET_VIEJO_DEV_ALIAS` queda `NULL` y el front no rompe.

## Migration Plan

1. Confirmar la cadena de resolución (ver Riesgos) antes de escribir el SQL final.
2. Escribir el `ALTER PROCEDURE` de `PROC_GET_DASH_DES_RECONOC` en
   `db-scripts/dashboardDesarrollo/pendientes/` (ver `tasks.md`) -- no se ejecuta directo, requiere
   confirmación explícita del desarrollador.
3. Editar `eventos/170421184-FORM_SCRIPTS.js` en paralelo (no depende de que el script de BD ya
   esté aplicado para poder programarse, pero sí para poder probarse end-to-end).
4. Validar con Playwright/prueba manual una vez aplicado el script en la instancia de DESARROLLO.

No hace falta rollback especial: es un `ALTER PROCEDURE` de lógica interna, reversible con otro
`ALTER PROCEDURE` que restaure el cuerpo anterior si hiciera falta.

## Open Questions

- Confirmación empírica de la cadena `DET_RECLAMOS_CLIENTES` → `MENSAJES_CLIENTES` → `USUARIOS` →
  `DESARROLLADORES` contra el evento/webservice real de "finalizar ticket" -- no cambia el
  requirement ni el criterio de aceptación (que exige "resolver a quien finalizó", no una tabla
  puntual), solo el detalle SQL exacto a implementar. Se resuelve como primer paso de `tasks.md`.
