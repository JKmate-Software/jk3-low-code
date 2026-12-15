## Context

`COMBO_DESARROLLADOR` (170772709) es un control tipo `SELECT AJAX`/JKSEARCH cuyo `DATASET` es:

```sql
select U.COD_USUARIO, U.ALIAS
from USUARIOS U
join DESARROLLADORES D on D.COD_DESARROLLADOR = U.COD_DESARROLLADOR
where D.ACTIVO = 1
order by U.ALIAS
```

(`CAMPO_CLAVE_DATASET = COD_USUARIO`, `CAMPO_DESC_DATASET = ALIAS`). El evento
`ONSELECTITEM` recibe únicamente `value` = `COD_USUARIO` — ninguno de los 5 procedures
`*_DASH_X_DES` que ya se invocan con ese valor (`PROC_GET_RESUMEN_DASH_X_DES`,
`PROC_GET_TIPOS_TAREA_DASH_X_DES`, `PROC_GET_TICK_RESP_DASH_X_DES`,
`PROC_GET_BACKLOG_DASH_X_DES`, `PROC_GET_CUMPLIM_DASH_X_DES`) devuelve `COD_DESARROLLADOR` en su
resultado, aunque todos lo resuelven internamente a partir de `cod_usuario`. Ver proposal.md para
el motivo del cambio.

## Goals / Non-Goals

**Goals:**
- Resolver, en el cliente, el `COD_DESARROLLADOR` y el nombre del desarrollador actualmente
  seleccionado en `COMBO_DESARROLLADOR`, sin un viaje de red adicional en el click del link.
- Armar el `href` de "Ver en el tablero de tareas" solo cuando `_usuario.ES_ADMIN == 1`.

**Non-Goals:**
- No se modifica ningún procedure `*_DASH_X_DES` existente (evita un script de BD y el análisis de
  impacto con `JKMT_DONDE_SE_USA` sobre un cambio de firma).
- No se toca `abm/misTareas` (el contrato de query string ya existe).

## Decisions

**Extender el `DATASET` del combo para incluir `COD_DESARROLLADOR`, en vez de tocar un SP o pedir
un dato nuevo al servidor en el click.**

El `DATASET` de `COMBO_DESARROLLADOR` ya hace el `JOIN` contra `DESARROLLADORES` — agregar la
columna `D.COD_DESARROLLADOR` a ese mismo `SELECT` (vía `modificar_control`, igual que cualquier
otro cambio estructural de control; no es DDL ni INSERT, es una propiedad de control que ya se
gestiona por tool MCP) deja el dato disponible del lado cliente sin agregar un procedure nuevo ni
modificar uno existente. `ALIAS` se mantiene como `CAMPO_DESC_DATASET` (no cambia el texto visible
del combo); el nombre a mostrar en `desarrolladorNombre` puede tomarse del mismo `ALIAS` ya
resuelto hoy (`$("#COMBO_DESARROLLADOR_JKSEARCH").val()` / el texto del item seleccionado), sin
necesitar una columna de nombre aparte.

Alternativas consideradas:
- *Agregar `COD_DESARROLLADOR` a la respuesta de `PROC_GET_BACKLOG_DASH_X_DES`* (el procedure que
  ya alimenta el panel "Sus tareas del backlog"): descartada por ahora — requeriría un script de BD
  (`db-scripts/.../pendientes/`) y correr `JKMT_DONDE_SE_USA` para medir impacto en otros
  consumidores del mismo SP, para resolver un dato que ya está disponible sin tocar BD.
- *Llamar a un webservice nuevo que resuelva `COD_USUARIO -> COD_DESARROLLADOR` al hacer click en
  el link*: descartada — agrega un viaje de red evitable para un dato estático que no cambia
  mientras el combo está poblado.

**Mecanismo exacto para leer la columna extra del item seleccionado en el handler
`ONSELECTITEM` del JKSEARCH**: se confirma durante la implementación inspeccionando el widget
compilado de este mismo formulario (no se encontró en los archivos de este repo un ejemplo previo
de un combo JKSEARCH leyendo una columna del dataset más allá de clave/descripción) — no cambia el
comportamiento observable ni el criterio de aceptación, solo el detalle de cómo se obtiene el dato
ya decidido arriba.

## Risks / Trade-offs

- [Agregar una columna al `DATASET` de un control ya compilado requiere `compilar_y_previsualizar`
  después del `modificar_control`, igual que cualquier cambio estructural] → ya contemplado en el
  protocolo de compilación del repo, sin pasos extra.
- [Si el mecanismo de JKSEARCH no expone columnas extra del dataset al handler `ONSELECTITEM` sin
  cambios adicionales] → Mitigación: si se confirma esa limitación durante la implementación, la
  alternativa descartada de extender `PROC_GET_BACKLOG_DASH_X_DES` pasa a ser la opción válida —
  se vuelve a este documento antes de escribir el script de BD, no se asume en silencio.
