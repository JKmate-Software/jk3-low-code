## Context

`GET_ASIGNACION_DESARROLLADORES` alimenta en una sola llamada tanto el tablero Kanban (columnas
activas) como la grilla `GRID_ARCHIVADOS` del modal de Archivados de `170421183-misTareas`. Su
`ORDER BY` actual es:

```
ES_ACTUAL, ORDEN, ORDEN_KANBAN ASC NULLS LAST, FECHA_COMPROMISO ASC NULLS LAST,
PRIORIDAD DESC NULLS LAST, FECHA_HORA_CREA (según :IN_ORDEN_DESC), COD_ASIGNACION_JK3 DESC, NOMBRE_ASIGNACION
```

`ORDEN` agrupa por estado (`ARCHIVADO` = grupo 7, exclusivo -- no se mezcla con estados activos),
así que el resto de la cadena de desempate solo importa *dentro* de ese grupo.

Se verificó contra datos reales (`query_database`, instancia `CREAR`) que las tareas archivadas
**no** tienen `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` reseteados al archivarse -- conservan
cualquier valor que tenían mientras estaban activas en el Kanban (algunas con `ORDEN_KANBAN`
2-7, `FECHA_COMPROMISO` seteada y `PRIORIDAD` no nula; otras con los tres en `NULL`, según cuándo
se crearon). Como esos tres campos preceden a `FECHA_HORA_CREA` en el `ORDER BY`, simplemente
conectar el select del modal a `recargarTareas()` (que ya manda `IN_ORDEN_DESC`) **no alcanza**:
para las tareas archivadas que conservan `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` no nulos, el
orden visible seguiría dominado por esos valores residuales, no por `FECHA_HORA_CREA`, sin importar
qué elija el usuario en el select. Esto no es una suposición: se confirmó con una consulta directa
sobre `ASIGNACION_JK3` filtrando `ESTADO_ASIGNACION = 'ARCHIVADO'`.

Para las columnas activas del Kanban, en cambio, `ORDEN_KANBAN` es único y no nulo por columna
(garantizado por `misTareas/orden-persistente-tablero-kanban`), así que domina siempre el orden y
`FECHA_COMPROMISO`/`PRIORIDAD`/`FECHA_HORA_CREA` nunca actúan como desempate real ahí -- ese
comportamiento no cambia con este design.

## Goals / Non-Goals

**Goals:**
- Que el `ORDER BY` de `GET_ASIGNACION_DESARROLLADORES` ordene las filas `ARCHIVADO` únicamente
  por `FECHA_HORA_CREA` (según `IN_ORDEN_DESC`), ignorando cualquier `ORDEN_KANBAN`/
  `FECHA_COMPROMISO`/`PRIORIDAD` residual.
- Que el `change` de `CONTROL_FORM_170422489` dispare una recarga para que el valor elegido llegue
  al webservice.

**Non-Goals:**
- No se resetea `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` al archivar una tarea (eso sería un
  cambio de comportamiento de archivado, fuera del alcance de esta tarea).
- No se toca el `ORDER BY` aplicado a filas no archivadas (Kanban), ni el mecanismo de
  `ORDEN_KANBAN` documentado en `misTareas/orden-persistente-tablero-kanban`.
- No se agrega un procedure/webservice nuevo -- se modifica el `ORDER BY` del existente.

## Decisions

**1. Modificar el `ORDER BY` de `GET_ASIGNACION_DESARROLLADORES` con un `CASE` que anule
`ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` cuando `ESTADO_ASIGNACION = 'ARCHIVADO'`, en vez de
duplicar el procedure o agregar un parámetro nuevo.**

```sql
ORDER BY
  ES_ACTUAL,
  ORDEN,
  CASE WHEN F.ESTADO_ASIGNACION = 'ARCHIVADO' THEN NULL ELSE F.ORDEN_KANBAN END ASC NULLS LAST,
  CASE WHEN F.ESTADO_ASIGNACION = 'ARCHIVADO' THEN NULL ELSE F.FECHA_COMPROMISO END ASC NULLS LAST,
  CASE WHEN F.ESTADO_ASIGNACION = 'ARCHIVADO' THEN NULL ELSE F.PRIORIDAD END DESC NULLS LAST,
  CASE WHEN COALESCE(:IN_ORDEN_DESC, 1) = 1 THEN F.FECHA_HORA_CREA END DESC,
  CASE WHEN COALESCE(:IN_ORDEN_DESC, 1) = 0 THEN F.FECHA_HORA_CREA END ASC,
  COD_ASIGNACION_JK3 DESC,
  upper(f.NOMBRE_ASIGNACION)
```

Como `ORDEN` ya separa `ARCHIVADO` (grupo 7) del resto de estados en grupos exclusivos, anular esos
tres campos solo para filas archivadas no puede alterar el orden de ninguna fila no archivada: el
`CASE` evalúa a `F.ORDEN_KANBAN`/`F.FECHA_COMPROMISO`/`F.PRIORIDAD` (el valor original) para
cualquier fila con `ESTADO_ASIGNACION <> 'ARCHIVADO'`. Reutiliza `IN_ORDEN_DESC`, que ya existe y ya
se envía desde `recargarTareas()` -- no hace falta un parámetro dedicado nuevo (se evaluó y se
descartó, ver alternativa B).

*Alternativa A descartada -- resetear `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` a `NULL` al
archivar una tarea:* cambiaría el significado de esos campos para consumidores futuros que
reactiven una tarea archivada (perderían su prioridad/fecha de compromiso original), y es un
cambio de comportamiento de archivado no pedido por la tarea.

*Alternativa B descartada -- agregar un parámetro/procedure dedicado para Archivados en vez de
tocar el `ORDER BY` compartido:* el problema no es que `IN_ORDEN_DESC` afecte al Kanban (no lo
afecta, ver Context) sino que el `ORDER BY` compartido no aisla correctamente el grupo archivado de
campos residuales. Un `CASE` acotado por `ESTADO_ASIGNACION = 'ARCHIVADO'` resuelve esto sin
duplicar lógica ni agregar superficie nueva.

**2. Conectar `#CONTROL_FORM_170422489` (`change`) a `recargarTareas()`, replicando el patrón de
`misTicketsInterno` (`CONTROL_FORM_1704278` → `cargarTickets()`), en vez de un fetch/sort propio en
JS.** `recargarTareas()` ya arma el payload completo (incluido `IN_ORDEN_DESC` leído del mismo
select) y ya reparte el resultado entre Kanban y `GRID_ARCHIVADOS` -- reordenar en SQL vía este
mismo llamado es más simple que mantener un `.sort()` en JS y coincide con la regla del repo de
resolver el orden en SQL, no en JS.

## Risks / Trade-offs

- [Riesgo] El `ALTER PROCEDURE` toca un procedure compartido por Kanban y Archivados → Mitigación:
  el `CASE` está acotado por `ESTADO_ASIGNACION = 'ARCHIVADO'`, que es un grupo `ORDEN` exclusivo;
  no puede afectar filas de otros estados. Igual se prueba manualmente que el orden del Kanban no
  cambió después de aplicar el script (ver tasks.md).
- [Riesgo] `recargarTareas()` recarga Kanban + Archivados juntos, así que cambiar el select del
  modal de Archivados dispara un refresco visible también en las columnas del Kanban de fondo →
  Mitigación: es el mismo comportamiento que ya tienen hoy los demás filtros de este formulario
  (todos pasan por `recargarTareas()`); no se introduce un patrón nuevo.

## Migration Plan

- El script `ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` se escribe en
  `db-scripts/misTareas/pendientes/` (ver tasks.md) y se aplica solo tras confirmación explícita
  del desarrollador -- no se ejecuta como parte de este change.
- Sin rollback especial: el `ALTER PROCEDURE` es reversible con un segundo `ALTER PROCEDURE` que
  restaure el `ORDER BY` anterior si hiciera falta.
