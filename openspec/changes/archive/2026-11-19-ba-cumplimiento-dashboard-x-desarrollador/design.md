## Context

Ver `proposal.md` - Why/What Changes. El formulario `abm/dashboardDetallexDesarrollador` ya tiene 4
paneles conectados a datos reales siguiendo el mismo patrón (`PROC_GET_RESUMEN_DASH_X_DES`,
`PROC_GET_TICK_RESP_DASH_X_DES`, `PROC_GET_BACKLOG_DASH_X_DES`, etc.): SP público con
`P_COD_USUARIO` + contrato `RESULTADO`/`MENSAJE_ERROR`, webservice autogenerado 1:1 con
`crear_webservice_desde_procedure`, y una función `cargarPanelX(codUsuario)` en
`eventos/170771187-FORM_SCRIPTS.js` que invoca `WebserviceJKMT.Ejecutar()` y repinta el DOM, llamada
desde `FORM_onLoad.js` y desde `COMBO_DESARROLLADOR_ONSELECTITEM.js`.

## Goals / Non-Goals

**Goals:**
- Reusar exactamente ese patrón para el panel "Cumplimiento", sin introducir un mecanismo nuevo.
- Resolver con una sola consulta por métrica para no multiplicar roundtrips (el SP devuelve las 3
  estadísticas en una sola fila).

**Non-Goals:**
- No se diseña un mecanismo genérico de "definición de cumplimiento" reutilizable por otros
  formularios -- las 3 reglas de negocio (cumplida a tiempo / vencida / sin respuesta +2 días) ya
  están fijadas en la spec de este formulario (`dashboard_detallex_desarrollador/
  vista-detalle-desarrollador`) desde el change anterior, no se re-discuten acá.
- No se cambia el layout/estilo del panel (ya resuelto en `vista-detalle-desarrollador`: 2
  stat-cards + porcentaje con su presentación actual).

## Decisions

### Nombre del procedure: `PROC_GET_CUMPLIM_DASH_X_DES`, no `PROC_GET_CUMPLIMIENTO_DASH_X_DES`
El nombre "obvio" sugerido en la tarea original (`PROC_GET_CUMPLIMIENTO_DASH_X_DES`) tiene 32
caracteres, 1 por encima del límite de 31 de Firebird 3 para identificadores (contado
explícitamente, ver `firebird-conventions`). `PROC_GET_CUMPLIM_DASH_X_DES` (27 caracteres) conserva
el prefijo `PROC_GET_` y el sufijo `_DASH_X_DES` ya usado por los demás procedures de este
dashboard, acortando solo la palabra variable. Mismo nombre se usa para el webservice autogenerado
(naming 1:1 SP↔webservice, sin prefijo adicional, ya confirmado en `jk3-javascript-conventions`).

### Una sola fila de retorno con las 3 estadísticas, no 3 procedures separados
Los demás paneles de este dashboard ya devuelven varias métricas relacionadas en una sola fila
(ej. `PROC_GET_TICK_RESP_DASH_X_DES` devuelve 6 columnas). Separar en 3 procedures implicaría 3
webservices y 3 llamadas `WebserviceJKMT.Ejecutar()` por carga de panel, sin ningún beneficio real
porque las 3 estadísticas comparten el mismo `P_COD_USUARIO` → `V_COD_DESARROLLADOR` y se calculan
sobre el mismo desarrollador en el mismo momento.

### Cálculo de "cumplida a tiempo": sobre el universo de tareas con `FECHA_COMPROMISO` no nula
Alternativa descartada: incluir en el denominador (`Y`) todas las tareas del desarrollador, usando
0/NULL para las que no tienen `FECHA_COMPROMISO`. Se descarta porque mezclaría tareas sin
compromiso de plazo (indefinibles como "a tiempo" o "tarde") con las que sí lo tienen, distorsionando
el porcentaje. La spec ya fija esto explícitamente ("tareas con fecha de compromiso al cliente"), así
que `Y` = tareas del desarrollador con `FECHA_COMPROMISO` no nula (estén o no finalizadas: una tarea
con compromiso vencido y aún abierta ya "no se cumplió a tiempo") y `X` = de esas, las finalizadas
con fecha de cierre (mismo criterio de cierre que `PROC_GET_RESUMEN_DASH_X_DES` usa para
`TAREAS_BACKLOG_CERRADAS`: `MIN(HORARIOS_DESARROLLADORES.HORARIO_FIN)` con `PORCENTAJE_FIN = 100`)
en o antes de su `FECHA_COMPROMISO`.

### Cálculo de "tickets sin respuesta +2 días": mismo criterio que `ESPERAN_RESPUESTA` + filtro de fecha
`PROC_GET_TICK_RESP_DASH_X_DES` ya resuelve "¿de qué lado está la pelota?" comparando el autor del
último mensaje del ticket contra `P_COD_USUARIO` (`ESPERAN_RESPUESTA` = último mensaje no es del
desarrollador). `PROC_GET_CUMPLIM_DASH_X_DES` reutiliza esa misma lógica (duplicada dentro del
cuerpo del SP nuevo -- no hay mecanismo de composición entre procedures públicos en este
ecosistema, ver `firebird-conventions`), agregando el filtro de que ese último mensaje tenga más de
2 días (`CURRENT_TIMESTAMP - 2`) de antigüedad.

## Risks / Trade-offs

- **[Riesgo] Duplicación de lógica SQL entre `PROC_GET_TICK_RESP_DASH_X_DES` y
  `PROC_GET_CUMPLIM_DASH_X_DES`** (ambos recorren tickets donde el desarrollador es
  destinatario/responsable para determinar quién debe responder) → Mitigación: aceptado a
  propósito -- extraer un `PRV_*` compartido es una refactorización más amplia, fuera de alcance de
  este change puntual; documentar la duplicación en el comentario del SP nuevo para que quede
  trazable si mañana se decide unificar.
- **[Riesgo] `FECHA_COMPROMISO` puede no estar poblada de forma consistente para tareas viejas**
  (campo nullable, visto `NULL` en registros reales de `ASIGNACION_JK3`) → Mitigación: ya
  contemplado en la regla de negocio (solo entran al cálculo las tareas con `FECHA_COMPROMISO no
  nula`), así que una tarea vieja sin ese dato simplemente no afecta el porcentaje, en vez de
  contar como incumplimiento.
