## Context

Ver `proposal.md` - Why. Los 5 procedures `*_DASH_X_DES` reciben hoy `P_COD_USUARIO` y resuelven
puntualmente `COD_DESARROLLADOR` solo donde ya lo necesitan internamente (ej.
`PROC_GET_RESUMEN_DASH_X_DES` lo hace para la consulta de `HORARIOS_DESARROLLADORES`), mientras que
otras consultas del mismo procedure filtran directamente por `COD_USUARIO_CREADOR`/
`COD_USUARIO_DESTINO` sobre `EVENTOS`/`DET_RECLAMOS_CLIENTES`. El combo `COMBO_DESARROLLADOR`
(170772709, tipo `SELECT` simple -- no `JKSEARCH`, confirmado contra `obtener_estado_formulario`
pese a que la spec archivada lo documentaba como `COMBO_DESARROLLADOR_JKSEARCH`, inconsistencia de
documentación preexistente y fuera de alcance de este change) ya trae `DATASET` con
`COD_DESARROLLADOR` como tercera columna (agregada por otro change en curso, ver tarea), solo falta
que `CAMPO_CLAVE_DATASET` apunte ahí.

**Hallazgo clave:** `COD_DESARROLLADOR` NO es 1:1 con `COD_USUARIO` -- hay 7 desarrolladores
(`100005`, `100132`, `100136`, `100846`, `100936`, `100944`, `1008410`) con 2 filas en `USUARIOS`
cada uno (confirmado con `SELECT COD_DESARROLLADOR, COUNT(*) FROM USUARIOS ... GROUP BY ... HAVING
COUNT(*) > 1`). Esto descarta resolver `COD_DESARROLLADOR -> COD_USUARIO` como un escalar único
dentro de los procedures: haría que las consultas por `COD_USUARIO_CREADOR`/`COD_USUARIO_DESTINO`
perdieran silenciosamente datos de uno de los dos usuarios de esos 7 desarrolladores, violando el
criterio de aceptación "mismos datos por desarrollador" de la tarea.

## Goals / Non-Goals

**Goals:**
- Los 5 procedures reciben `P_COD_DESARROLLADOR` y devuelven exactamente los mismos valores que
  hoy devuelven para el `COD_USUARIO` equivalente (ningún cambio de resultado de negocio).
- El combo, los webservices y los eventos JS quedan consistentes en el dominio
  `COD_DESARROLLADOR`, habilitando el link `/abm/misTareas?desarrollador=COD_DESARROLLADOR` del
  change bloqueado.

**Non-Goals:**
- No se resuelve ni se documenta formalmente por qué existen desarrolladores con más de un
  `COD_USUARIO` -- se lo toma como dato de la base ya existente, a preservar tal cual.
- No se toca `getNovedades` (fuera de alcance, ver proposal.md).
- No se corrige la inconsistencia de naming `COMBO_DESARROLLADOR` vs. `COMBO_DESARROLLADOR_JKSEARCH`
  en la spec archivada -- excede el alcance de esta tarea puntual.

**Ampliación de alcance (detectada durante el apply):** `COMBO_DESARROLLADOR_ONSELECTITEM.js` pasa
el mismo `value` del combo a las 6 funciones de `FORM_SCRIPTS.js`, incluida
`iniciarGraficoHorasPorSemana` (panel "Horas por semana", `PROC_LIST_HORAS_AGENDA_SEM`). Al cambiar
`CAMPO_CLAVE_DATASET` a `COD_DESARROLLADOR` (Decisions 5), ese `value` deja de ser un `COD_USUARIO`
válido para ese procedure -- y el evento `onSelectItem` solo expone `value/text/framepadre`
(`esquema-eventos.json`), sin forma de recuperar un `COD_USUARIO` alternativo. Confirmado con el
desarrollador: se amplía el alcance para migrar también `PROC_LIST_HORAS_AGENDA_SEM` a
`P_COD_DESARROLLADOR`, mismo patrón que los otros 5 (Decisions 1/2/4), en vez de dejar el panel sin
repintarse o mostrando un estado degradado ante el cambio de combo.

## Decisions

### 1. Resolución interna: JOIN/IN contra `USUARIOS`, nunca un escalar `V_COD_USUARIO`
Donde el SQL original filtraba por `COD_USUARIO_CREADOR = :P_COD_USUARIO` o
`COD_USUARIO_DESTINO = :P_COD_USUARIO`, el reemplazo filtra por pertenencia al conjunto de usuarios
del desarrollador:

```sql
COD_USUARIO_CREADOR IN (SELECT COD_USUARIO FROM USUARIOS WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR)
```

(o el `JOIN USUARIOS U ON U.COD_USUARIO = ... WHERE U.COD_DESARROLLADOR = :P_COD_DESARROLLADOR`
equivalente, según la forma de la consulta existente). Donde el procedure YA resolvía
`V_COD_DESARROLLADOR` a partir de `P_COD_USUARIO` (ej. `PROC_GET_RESUMEN_DASH_X_DES` para
`HORARIOS_DESARROLLADORES`), esa resolución desaparece: el parámetro ya es directamente
`COD_DESARROLLADOR`.
**Alternativa descartada:** resolver `SELECT FIRST 1 COD_USUARIO ... INTO :V_COD_USUARIO` (incorrecta
para los 7 desarrolladores con más de un usuario -- perdería datos del segundo usuario).

### 2. Validación de existencia: contra `DESARROLLADORES`, no contra `USUARIOS`
El `IF (P_COD_USUARIO IS NULL OR NOT EXISTS (SELECT 1 FROM USUARIOS WHERE COD_USUARIO =
:P_COD_USUARIO))` inicial de cada procedure pasa a validar contra `DESARROLLADORES`
(`NOT EXISTS (SELECT 1 FROM DESARROLLADORES WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR)`),
igual que ya hace `GET_ASIGNACION_DESARROLLADORES` (patrón de referencia en `abm/misTareas`).

### 3. Contrato de retorno sin cambios
El contrato `RESULTADO`/`MENSAJE_ERROR` (`firebird-conventions`) no cambia -- solo cambia el
parámetro de entrada y la resolución interna. `MENSAJE_ERROR = 'Usuario no encontrado'` pasa a
`'Desarrollador no encontrado'` (o equivalente) donde corresponda, por consistencia con el nuevo
dominio del parámetro.

### 4. Nombre y tipo del parámetro
`P_COD_DESARROLLADOR INTEGER` (prefijo `P_`, mismo tipo que `COD_DESARROLLADOR` en
`DESARROLLADORES`). 19 caracteres, dentro del límite de 31 de Firebird 3. El parámetro
correspondiente en cada webservice autogenerado debe renombrarse igual -- verificar con
`consultar_parametros_webservice` antes de asumir que el nombre registrado coincide con el de la
firma del SP (gotcha documentado en `jk3-javascript-conventions`: ya confirmado que coincide para
`PROC_GET_RESUMEN_DASH_X_DES`, pendiente confirmar los otros 4 durante el apply).

### 5. Combo: cambio de clave, no de dataset
Solo cambia `CAMPO_CLAVE_DATASET` (de `COD_USUARIO` a `COD_DESARROLLADOR`) vía
`modificar_control` -- el `DATASET` SQL del combo no se toca (ya trae la columna).
`CAMPO_DESC_DATASET` se mantiene en `ALIAS`.

**Corrección durante el apply:** el supuesto de arriba ("el `DATASET` ya trae la columna") era
falso -- `obtener_estado_formulario` confirmó que el control no tenía `DATASET` ni
`CAMPO_DESC_DATASET` configurados (el combo no traía ningún desarrollador). Se cargó
`DATASET: SELECT * FROM PROC_GET_DESARROLLADORES` (mismo origen que el combo "Desarrollador" de
`abm/misTareas`, control 17042370 -- ese procedure ya expone `COD_DESARROLLADOR, NOMBRE, ALIAS,
FECHA_INGRESO, COLOR_PERFIL_JK` vía `JOIN USUARIOS`) junto con `CAMPO_DESC_DATASET: ALIAS`, en la
misma llamada que cambió `CAMPO_CLAVE_DATASET`.

## Risks / Trade-offs

- **[Riesgo] Un desarrollador con 2 usuarios podría duplicar filas si una consulta hace `JOIN`
  directo contra `USUARIOS` sin `IN`/subselect y la tabla destino no es 1:1 con `USUARIOS`** →
  Mitigación: usar `IN (SELECT COD_USUARIO FROM USUARIOS WHERE COD_DESARROLLADOR = ...)` en vez de
  `JOIN` cuando la tabla del lado derecho (`EVENTOS`, `DET_RECLAMOS_CLIENTES`) pueda tener más de
  una fila por usuario, para no multiplicar filas por el join 1-a-N con `USUARIOS`.
- **[Riesgo] Parámetro registrado en el webservice no coincide con el de la firma del SP** (gotcha
  confirmado en otro repo) → Mitigación: verificar con `consultar_parametros_webservice` cada uno
  de los 5 antes de renombrar (tarea explícita en `tasks.md`).
- **[Riesgo] Regresión visual/funcional no cubierta por este change** (el dashboard sigue
  funcionando igual para el desarrollador logueado) → Mitigación: criterio de aceptación explícito
  de "sin regresiones visibles en ningún panel"; verificar manualmente tras compilar.

## Migration Plan

1. Scripts `ALTER PROCEDURE` de los 5 procedures -> `db-scripts/dashboardDetallexDesarrollador/pendientes/`
   (ver tasks.md), a la espera de confirmación del desarrollador.
2. Una vez aplicados los scripts, renombrar el parámetro de cada webservice autogenerado
   (`modificar_webservice`/`modificar_parametro_webservice` según corresponda).
3. Cambiar `CAMPO_CLAVE_DATASET` del combo.
4. Actualizar los 3 archivos de eventos JS.
5. `compilar_y_previsualizar` y verificación manual de los 6 paneles.

Rollback: revertir los 3 `.js` y el `CAMPO_CLAVE_DATASET` del combo (tools MCP, instantáneo); los
`ALTER PROCEDURE` de vuelta a `P_COD_USUARIO` requieren un nuevo script en `db-scripts/` con
confirmación del desarrollador, igual que el cambio original.
