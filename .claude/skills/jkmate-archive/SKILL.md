---
name: jkmate-archive
description: >-
  Archiva un change de OpenSpec ya implementado en este repo JKmate: corre openspec-sync-specs y
  después openspec-archive-change en un solo flujo, avisa si quedan scripts en
  db-scripts/<Formulario>/pendientes/ sin aplicar, deja un comentario técnico de cierre en la tarea
  asociada en proposal.md y propone un mensaje para el cliente en el ticket (se publica con ok), ofrece adoptar y subir al repositorio central de
  migraciones los DDL que el change aplicó en DESARROLLO (ClienteFlutterMigraciones, con
  previsualización), y ofrece el commit y el push de solo ese change, siempre con confirmación. Usar ante "archivá / cerrá /
  dá por terminado el change", aunque no se nombre este skill.
---

Capa sobre `openspec-sync-specs` y `openspec-archive-change`: el merge de specs, los chequeos de
artifacts y tasks y el `mv` a `archive/` son suyos.

## 1. Resolver el change una sola vez

Usá el nombre que dio el usuario; si no, inferilo de la conversación, tomá el único change activo, o
corré `openspec list --json` y preguntá. Pasalo explícito a los dos skills para que no vuelvan a
preguntar.

## 2. Tarea y ticket asociados

Leé las líneas de trazabilidad de `proposal.md` (ver la skill `jkmate-tickets-ciclo`) y
guardalas para los pasos 6 y 7. Si no están, no aplica: no preguntes.

## 3. Aviso de SQL pendiente

Los formularios del change son los primeros tramos de `specs/<capability-path>/` más las rutas
`db-scripts/<Formulario>/pendientes/...` citadas en `tasks.md` o `proposal.md`. Si en esos
`pendientes/` hay `.sql` (sobre todo los citados en `tasks.md`), avisá cuáles: archivado así, nadie
sabrá después si siguen esperando ejecución. `jkmate-apply` es quien los pasa a `aplicados/`.

Avisá también si un script destructivo del change que ya está en `aplicados/` no tiene su par en
`rollback/`. `datos-prueba/` nunca genera aviso.

Es una alerta, no un bloqueo: no muevas ni edites scripts, y si no hay nada pendiente, no digas nada.

## 4. Sincronizar

Invocá `openspec-sync-specs <name>` (Skill tool). Que no haya delta specs no es un error. Va siempre
antes del archive: `openspec-archive-change` solo *ofrece* sincronizar, y este repo espera que el sync
pase siempre.

## 5. Archivar

Invocá `openspec-archive-change <name>`. Va a encontrar los specs al día; dejá que haga su propia
re-verificación y que maneje con el usuario cualquier artifact o task incompleta.

## 6. Cerrar el loop con la tarea y el ticket

Solo si hay tarea o ticket y el archive terminó bien. Seguí "Mensajes de inicio y cierre" de la
skill `jkmate-tickets-ciclo` (parte **Cierre**), redactando a partir del change archivado
(proposal, specs, tasks, scripts aplicados):

- **Tarea:** el comentario técnico de cierre se guarda sin preguntar. Si el paso 7 sube una
  migración, comentá después de él para incluir el `codScript`.
- **Ticket:** previsualizá el mensaje público (≈ 500-600 caracteres) y publicalo solo con ok o tras
  el ajuste que pida el desarrollador.
- **Estados:** ofrecé, sin forzar, pasar la tarea a terminada y cerrar el ticket. Si acepta, seguí
  "Escrituras" de `tickets-jkmate-mcp` (`modificar_tarea` y `actualizar_ticket` con `cerrar`,
  previsualizando y con su ok); si no, quedan como pendientes manuales en el Resultado.

Editar la tarea (`modificar_tarea`) sigue siendo una acción aparte, solo a pedido y con confirmación.

## 7. Migración

Lleva al repositorio central de migraciones los DDL que el change aplicó en DESARROLLO. Solo corre si
el archive terminó bien; si falló, no se menciona. Todo va por `firebird-desarrollo` (ver
`_shared/firebird-mcp.md`); los `SELECT` de este paso **no** llevan el parámetro `change`. Si
`firebird-desarrollo` no está conectado, informalo en una línea y saltá el paso (las filas quedan
pendientes para subirlas después).

### 7.1 ¿Hay algo que migrar?

1. Objetos del change (determinista, no leas los SQL a mano):
   `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-archive\scripts\objetos-del-change.ps1 -Change <name>`
   Devuelve JSON con `fecha_desde`, `objetos` (`tipo_objeto`, `nombre_objeto`, `archivo`, `fecha`),
   `sin_objeto` (DML y otras sentencias no auditadas) y `errores` (scripts que no se pudieron partir:
   mencionalos, sus objetos no entran en la búsqueda).
2. Filas ya etiquetadas y pendientes:
   `SELECT COUNT(*) AS PENDIENTES FROM DB_AUDITORIA_CAMBIOS WHERE COD_MIGRACION IS NULL AND NOMBRE_CHANGE = ?`
   con `params: ["<name>"]`.
3. Candidatas a adoptar, solo si `objetos` no está vacío (un par por objeto distinto, con `OR`; no uses
   `UNION`, el filtro del fork lo rechaza):
   ```sql
   SELECT A.COD_AUDITORIA, A.FECHA, A.EVENTO, A.TIPO_OBJETO, A.NOMBRE_OBJETO, A.CLIENT_HOST,
          A.CLIENT_PROCESS, A.COD_USUARIO_DB, U.ALIAS, A.CURRENT_USER_NAME
   FROM DB_AUDITORIA_CAMBIOS A LEFT JOIN DB_USUARIOS U ON U.COD_USUARIO_DB = A.COD_USUARIO_DB
   WHERE A.COD_MIGRACION IS NULL AND A.NOMBRE_CHANGE IS NULL AND A.FECHA >= ?
     AND NOT EXISTS (SELECT 1 FROM DB_AUDITORIA_CAMBIOS C
                     WHERE C.COD_MIGRACION IS NULL AND C.NOMBRE_CHANGE = ?
                       AND C.TIPO_OBJETO = A.TIPO_OBJETO AND C.NOMBRE_OBJETO = A.NOMBRE_OBJETO)
     AND ((A.TIPO_OBJETO = ? AND A.NOMBRE_OBJETO = ?) OR (...))
   ORDER BY A.FECHA
   ```
   con `params: ["<fecha_desde>", "<name>", "<tipo1>", "<nombre1>", ...]`. El `NOT EXISTS` deja
   afuera los objetos que ya tienen alguna fila pendiente con el change: RN-01 suma sus filas sin
   change al lote igual, así que preguntar por ellas no cambia nada (aparecen en la previsualización
   como arrastradas).

Si pendientes y candidatas dan 0, **no menciones el paso** y seguí con el Resultado.

### 7.2 Adopción (solo si hay candidatas)

Las candidatas son DDL sobre objetos del change que quedaron sin etiqueta (aplicados a mano, con un
fork sin soporte de `change`, o de otro desarrollador). Mostralas en una tabla: `COD_AUDITORIA`,
fecha, evento, tipo y objeto, host (`CLIENT_HOST`), proceso (`CLIENT_PROCESS`, solo el ejecutable) y
autor (`ALIAS`, o `COD_USUARIO_DB` si no hay alias). Remarcá las de otro host o autor que no sea el
tuyo ni ANONIMO.

Preguntá cuáles adoptar (todas, algunas por `COD_AUDITORIA`, ninguna). Vale solo un ok explícito
sobre la tabla mostrada; "archivá y hacé todo" dicho antes no cuenta. Sin ok, no se etiqueta nada.

Con el ok, por cada `COD_AUDITORIA` confirmado, en orden, una llamada (sin `change`):

```sql
SELECT CANTIDAD_ADOPTADA, RESULTADO, MENSAJE_ERROR FROM SPDB_ADOPTAR_CAMBIOS_CHANGE(?, ?, ?, ?)
```

con `params: ["<name>", "<TIPO_OBJETO>", "<NOMBRE_OBJETO>", <COD_AUDITORIA>]`. Siempre con
`COD_AUDITORIA` (nunca `NULL`: adoptaría todas las filas del objeto, incluidas las que no se
mostraron). Ante el primer `RESULTADO = 0` o error, pará, informá el `MENSAJE_ERROR` y qué filas ya
quedaron adoptadas, y seguí con 7.3 con lo que haya. Es la única escritura sobre DESARROLLO fuera de
`db-scripts/` (`CLAUDE.md`, "Seguridad de datos"): nunca un `UPDATE` directo a la tabla.

### 7.3 Previsualización (dry-run)

1. **Herramienta**: leé `CF_MIGRACIONES_EXE` y `CF_MIGRACIONES_CONEXION` del `.env` del repo. Si falta
   alguna o el ejecutable no existe, informá cuál falta, decí que las filas quedan pendientes con su
   change para subirlas desde ClienteFlutterMigraciones y terminá el paso. Nunca subas por otra vía
   (webservice del repositorio, SQL directo...).
2. **Descripción**: `Change <name>`, más `| Tarea JKmate #<n>` y `| Ticket JKmate #<n>` según las líneas
   de trazabilidad leídas en el paso 2 (sin ellas, solo el change). Sin comillas dobles adentro.
3. **Procesos** (`COD_PROCESO_SISTEMA` de los formularios del change): según
   `_shared/procesos-del-change.md`, con los specs del change archivado y las carpetas de los
   `archivo` que devolvió `objetos-del-change.ps1` (7.1). Los sin resolver se avisan en la
   previsualización y no bloquean la subida.
4. **Invocación** (el exe es una app de ventana: usá `Start-Process` para esperar y capturar stdout,
   con los archivos en el scratchpad):
   ```powershell
   $p = Start-Process -FilePath "<CF_MIGRACIONES_EXE>" -Wait -NoNewWindow -PassThru `
     -RedirectStandardOutput "<scratchpad>\cfm-dryrun.json" -RedirectStandardError "<scratchpad>\cfm-dryrun.err" `
     -ArgumentList '--subir', '"--conexion=<CF_MIGRACIONES_CONEXION>"', '--change=<name>', '"--nombre=<name, primeros 50 caracteres>"', '"--descripcion=<descripción>"', '--cod-proceso=<cod1>,<cod2>', '--dry-run'
   $p.ExitCode
   ```
   `--cod-proceso` solo si hay al menos un código resuelto. El JSON (v1) es el stdout completo; stderr
   solo sirve para mostrar el motivo de un error.
5. **Según el código de salida**:
   - `0`: dry-run sin conflictos → mostralo (punto 6) y pedí el ok.
   - `2` (`sin_cambios`): no hay nada que subir para este change. Informalo; no es un error.
   - `3` (`conflicto`): listá `conflictos` (tipo, objeto y los tres hashes) y decí que se resuelven en
     ClienteFlutterMigraciones. **No ofrezcas la subida**, no intentes resolverlos ni reintentes.
   - `5`: precondición local (`error.codigo`: `sin_sesion`, `conexion_inexistente`,
     `esquema_sin_filtro_change`...). Tratalo como herramienta no disponible: informá el `mensaje` y
     qué falta (p. ej. iniciar sesión en la app en modo Individual).
   - `1` con `error.codigo: "rechazo_negocio"`, `etapa: "seleccion"` y mensaje "No hay objetos
     seleccionados": la limpieza previa de ClienteFlutterMigraciones descartó todo (p. ej. un objeto
     creado y borrado dentro del change). Tratalo como `sin_cambios`, no como error (Fase 44 del
     roadmap de ClienteFlutterMigraciones lo va a devolver como código 2).
   - `1` o `4` (otro caso): informá `error.codigo`, `error.etapa` y `error.mensaje`. No reintentes.
   - Si no hay JSON en stdout (app vieja que abre la GUI, por ejemplo): herramienta no disponible;
     pedí ClienteFlutterMigraciones 1.2.0 o superior.
6. **Mostrar**: las `filas` agrupadas por objeto (`tipoObjeto` + `nombreObjeto`), con
   `codAuditoria` y origen. Las de `origen: "arrastrada_rn01"` van marcadas como arrastradas por RN-01
   (todas las filas pendientes de un objeto suben juntas) con su `nombreChange` (o "sin change"),
   porque son de otro change o sin etiqueta. Debajo, las **consolidadas**: la herramienta deja en
   `filas` solo el último estado de cada objeto, y las filas anteriores viajan igual (al subir quedan
   con `OMITIDO_OPTIMIZACION = 1`). Consultá
   `SELECT COD_AUDITORIA, FECHA, EVENTO, TIPO_OBJETO, NOMBRE_OBJETO FROM DB_AUDITORIA_CAMBIOS WHERE COD_MIGRACION IS NULL AND NOMBRE_CHANGE = ? ORDER BY FECHA`
   con `params: ["<name>"]` (sin `change`) y listá las que no figuran en `filas` como "consolidadas en
   el último estado del objeto", para que no parezcan excluidas. Si no hay, no las menciones.
   Después, los procesos: cada formulario con su código y de
   dónde salió (carpeta montada o `PROCESOS_SISTEMAS`), los sin resolver marcados como tales, y
   confirmá que `codProcesos` del JSON trae los mismos códigos. Cerrá con `resumen` (incluidas, por
   filtro, arrastradas, conflictos) y el usuario (`usuario.alias`). Mencioná las `advertencias` si hay.
   Ofrecé corregir los procesos (quitar o agregar códigos) junto con el pedido de ok.

### 7.4 Subida

- Pedí un ok explícito para subir **esa** previsualización. No valen la aprobación del change, la del
  archive, el ok de los scripts ni un "seguí" dado antes de verla. El ok cubre filas y procesos.
- Si el desarrollador corrige los procesos, repetí el dry-run con el `--cod-proceso` nuevo (sin él si
  quedó vacío), mostrá la nueva previsualización y pedí el ok sobre esa.
- Si declina: no se sube nada; las filas quedan pendientes con su change. Pasá al Resultado.
- Con el ok, repetí primero el dry-run (7.3, punto 4). Si el conjunto de `codAuditoria` cambió,
  mostrá la nueva previsualización y pedí otro ok. Si es el mismo, corré la misma invocación **sin**
  `--dry-run` (archivos `cfm-subida.json` / `cfm-subida.err`).
- Resultado de la subida real:
  - `0` y `staging: "confirmado"`: informá `codScript` (y `codMigracion`).
  - `1` con `staging: "sin_registro_local"`: el repositorio central **ya confirmó** el script.
    Informá `codScript` y avisá que la migración existe en el repositorio pero el registro local
    falló: se resuelve desde ClienteFlutterMigraciones. Nunca reintentes la subida.
  - `3`: apareció un conflicto entre el dry-run y la subida; igual que en 7.3, no se sube.
  - Otro código: informá `error` y que no se reintenta. `staging: "abandonado"` es solo una
    advertencia.

## 8. Resultado

Al resumen de `openspec-archive-change` (sin recortarlo) sumale el aviso de SQL pendiente o de rollback faltante, si hubo, y
qué se hizo con la tarea y el ticket (tarea comentada / ticket publicado, ajustado o no publicado /
estado cambiado / MCP no disponible, con el texto para cargarlo a mano). Si el paso 7 corrió, sumá la migración: filas adoptadas (`COD_AUDITORIA`), y subida con
su `codScript`, o no subida y por qué (declinada, sin cambios, conflictos, herramienta no
disponible o error, con las filas pendientes con su change). Si el change no tenía DDL, no lo
menciones.

## 8.1 Formularios tomados

Antes de ofrecer el commit, por cada formulario del change (`_shared/procesos-del-change.md`,
"Formularios"):

- Si faltan las tools `*_formulario_vcs` (ADA < 1.8.0, `_shared/vcs-formularios.md` sección 1), una
  línea ("no puedo revisar desde acá si quedaron formularios tomados: enviá y liberá desde ADA") y
  seguí al paso 9.
- Si no, `buscar_formulario_vcs`. Los que estén `BLOQUEADO` por el desarrollador: ofrecé enviarlos
  (con la `descripcion` armada desde el change y su tarea o ticket), cada uno con su confirmación de
  `jkmate-form-checkout`. El envío sube también sus dependencias tomadas y libera todo: no ofrezcas
  liberar después, salvo que el envío informe una liberación incompleta (o con ADA 1.8.x, que no
  libera). El ok del archive no cuenta para ninguna operación.
- Si el desarrollador declina, seguí igual y mencionalo en el resultado (formulario que sigue tomado).

## 8.2 Webservices y browsers tomados

Después de 8.1 (enviar un formulario ya sube y libera sus dependencias linkeadas tomadas) y antes del
commit:

- Si faltan las tools `*_metodo_webservice_vcs`/`*_browser_vcs` (ADA < 1.11.0, `jkmate-dep-checkout`
  sección 0), una línea ("no puedo revisar desde acá si quedaron webservices o browsers tomados:
  envialos desde el IDE de JK3 o ADA") y seguí al paso 9.
- Si no, `listar_metodos_webservice_tomados_vcs` y `listar_browsers_tomados_vcs` (sin filtro). De lo
  que **sigue** tomado, ofrecé enviar solo lo que el change modificó según `tasks.md`, cada uno con su
  confirmación de `jkmate-dep-checkout` (sección 2, incluido el aviso de `CAMPO_TOKEN_ACCESO`). El ok
  del archive no cuenta para ninguna operación; enviar ya libera, no ofrezcas liberar después.
- Lo demás tomado (no aparece en `tasks.md`) se menciona en una línea, sin ofrecer enviar ni liberar:
  puede ser de otro trabajo.
- Si el change modificó un webservice o browser existente que no figura tomado ni se envió con un
  formulario en 8.1, mencionalo en el resultado: el cambio quedó solo en la base local y el próximo
  checkout lo pisa.
- Si el desarrollador declina, seguí igual y mencionalo en el resultado (objeto que sigue tomado).

## 9. Commit

La migración no genera archivos en el repo: no suma rutas al commit.


Ofrecé el commit y el push del change siguiendo `_shared/git-commit.md` (acción `archivar`). Rutas:

- `openspec/changes/archive/<fecha>-<name>/` y `openspec/changes/<name>/` (la ruta vieja, para que el
  `mv` quede registrado como borrado si estaba commiteada);
- `openspec/specs/<capability-path>/` por cada carpeta de `specs/` del change archivado (incluye el
  tramo del formulario, p. ej. `openspec/specs/cierre_caja/reporte-cierre-caja/`);
- los scripts de este change en `db-scripts/` (los mismos formularios del paso 3);
- los `.md` de `docs/` del ticket o del change (`docs/explorations/<ticket>-*`, validaciones,
  cotizaciones), si existen.
