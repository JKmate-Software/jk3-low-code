---
name: jkmate-archive
description: Archiva un change de OpenSpec ya implementado en este repo de JKmate agregándole tres capas específicas por encima de los skills del plugin "openspec-sync-specs" y "openspec-archive-change": los ejecuta juntos en un solo flujo (sincroniza los delta specs a openspec/specs/ y recién después archiva, en vez de dejar la sincronización librada a que el usuario elija bien la opción dentro del prompt de archive), avisa si quedan scripts .sql en db-scripts/<Formulario>/pendientes/ relacionados al change que todavía no pasaron a aplicados/ y si algún script destructivo ya aplicado (ALTER/DROP de un objeto preexistente, UPDATE/DELETE de datos) quedó sin su respaldo en db-scripts/<Formulario>/rollback/, y si el change tiene una tarea de desarrollador y/o un ticket de soporte JKmate asociado (lo que jkmate-propose deja como "**Tarea JKmate:** #<numero>" y/o "**Ticket JKmate:** #<numero>" al principio de proposal.md) ofrece marcar/comentar la tarea y/o comentar/cerrar el ticket vía el MCP mcp-tickets-jakemate, siempre con confirmación explícita del usuario. Usar siempre que el usuario pida archivar, cerrar o dar por terminado un change de OpenSpec en este repo -- incluso si no menciona "jkmate-archive" ni "openspec-archive-change" explícitamente, porque el objetivo de este skill es justamente que /openspec-archive-change nunca corra "pelado" en este repo: sin sincronizar los specs, sin avisar de SQL pendiente, y sin cerrar el loop con el ticket que originó el change.
---

Este skill es una capa fina sobre los skills del plugin `openspec-sync-specs` y `openspec-archive-change`:
no reimplementa la lógica de ninguno de los dos (selección de change, merge de delta specs, checks de
artifacts/tasks, el `mv` a `archive/`), solo orquesta ambos en un solo flujo y le agrega tres cosas
específicas de este repo antes/entre/después de invocarlos. Es el mismo patrón que `jkmate-apply` aplica
sobre `openspec-apply-change` y `jkmate-propose` sobre `openspec-propose`.

## 1. Resolver el change una sola vez

Si el usuario dio un nombre, usalo. Si no, resolvelo vos acá (inferirlo de la conversación, auto-
seleccionar si hay un solo change activo, o `openspec list --json` y preguntar si es ambiguo) --
**antes** de invocar cualquiera de los dos skills del plugin. Los pasos 2 y 3 de abajo necesitan saber
qué change es para leer sus artifacts, y si dejás que cada skill del plugin resuelva el nombre por su
cuenta el usuario puede terminar confirmando el mismo change dos veces. Una vez resuelto, pasale el
nombre explícito a `openspec-sync-specs` y a `openspec-archive-change` en los pasos 4 y 5 -- para ellos
equivale a que el usuario ya haya escrito `/openspec-sync-specs <name>` y `/openspec-archive-change
<name>`, así que no vuelven a preguntar.

## 2. Antes de sincronizar: rescatar la tarea y/o el ticket asociado, si los hay

Si este change vino de `jkmate-propose`, su `proposal.md` puede tener como primeras líneas del archivo
`**Tarea JKmate:** #<numero> -- <nombre>` y/o `**Ticket JKmate:** #<numero> -- <título>`. Leé las que
estén.

- Si aparece alguna, guardá el/los número(s) (y nombre/título) para el paso 6 -- ahí es donde se usan,
  después de archivar.
- Si no aparece ninguna, el change simplemente no tiene tarea ni ticket asociado. No es un error ni
  algo para preguntarle al usuario -- a diferencia de `jkmate-propose`, acá no tiene sentido inventar
  una trazabilidad que nunca se dejó registrada. Seguí sin ninguno de los dos.

## 3. Antes de archivar: avisar si queda SQL sin aplicar

Este repo tiene una regla dura (`CLAUDE.md`, sección "Seguridad de datos"): un script de
`db-scripts/<Formulario>/pendientes/<nombre>.sql` recién pasa a `aplicados/` una vez que el
desarrollador confirmó que lo aplicó. Si un change se archiva con ese script todavía en `pendientes/`,
la próxima persona que mire la carpeta no tiene forma de saber si ese script sigue esperando ejecución
o si ya es historia de un change cerrado.

- Identificá qué formulario(s) toca el change: los primeros tramos de los `<capability-path>` bajo
  `changes/<name>/specs/` (la misma convención que usa `jkmate-propose` al nombrar la carpeta), y
  cualquier ruta `db-scripts/<Formulario>/pendientes/<nombre>.sql` mencionada literalmente en
  `tasks.md` o `proposal.md`.
- Para cada formulario candidato, listá `db-scripts/<Formulario>/pendientes/`. Si hay algún `.sql`
  ahí -- en particular si su nombre coincide con uno mencionado en `tasks.md` -- mostraselo al usuario
  como aviso antes de seguir: qué archivo(s), en qué carpeta, y que `jkmate-apply` es quien mueve estos
  scripts a `aplicados/` una vez ejecutados.
- **`datos-prueba/` nunca genera aviso.** Esos scripts (fixtures de Playwright, seeds de desarrollo)
  no están pendientes de nada: esa carpeta es su destino definitivo, no una sala de espera. Listala
  solo si ves un archivo que evidentemente debería estar en otro lado.
- **Segundo chequeo: rollback faltante.** Para cada `.sql` que el change dejó en
  `db-scripts/<Formulario>/aplicados/` y que sea destructivo sobre algo preexistente (`ALTER`/`DROP`
  de un objeto que ya existía, `UPDATE`/`DELETE` de datos), fijate si tiene su par en
  `rollback/`. Si no lo tiene, avisalo igual que el punto anterior -- el change se archiva y queda un
  cambio en producción sin forma documentada de volver atrás, que es justo lo que nadie va a notar
  hasta que haga falta. Los `CREATE`/`INSERT` nuevos no cuentan: su reversión va en el encabezado del
  propio script (ver `db-scripts/README.md`).
- Esto es **una alerta, no un bloqueo**: no le impidas archivar por esto, no muevas ni edites el
  script vos, y no lo interpretes como tasks incompletas de `tasks.md` (`openspec-archive-change` ya
  chequea eso por su cuenta en su propio paso 3). Si no hay ningún `.sql` pendiente relacionado, no
  hace falta decir nada -- no generes un aviso vacío de "todo en orden".

## 4. Sincronizar los delta specs

Invocá el skill `openspec-sync-specs` (Skill tool) con el nombre de change resuelto en el paso 1, como
si el usuario hubiera escrito `/openspec-sync-specs <name>`. Dejalo hacer lo suyo: leer los delta
specs, mergearlos a los main specs bajo `openspec/specs/`, y validar. Si reporta que el change no tiene
delta specs para sincronizar, no es un error -- seguí igual al paso 5.

No te saltees este paso asumiendo que `openspec-archive-change` ya sincroniza solo. Es cierto que su
propio paso de archive detecta delta specs pendientes y *ofrece* sincronizar -- pero es una opción
("Sync now" vs "Archive without syncing") que depende de que el usuario elija bien en ese momento. La
expectativa de este repo (`CLAUDE.md`, "al terminarse se archiva... sincronizando el spec final a
`openspec/specs/`") es que el sync **siempre** pase, no que quede a criterio de una elección puntual en
medio del flujo de archive.

## 5. Archivar

Invocá el skill `openspec-archive-change` (Skill tool) con el mismo nombre de change, como si el
usuario hubiera escrito `/openspec-archive-change <name>`. Como ya sincronizaste en el paso 4, su
propio chequeo de estado de sync lo va a encontrar ya al día y te va a ofrecer "Archive now" (o
directamente seguir) en vez de "Sync now" -- es el comportamiento esperado, no un problema: dejá que
haga esa re-verificación en vez de intentar saltearla, es la garantía de que lo que se archiva
coincide con lo que se acaba de sincronizar. Si en el medio detecta artifacts o tasks incompletas, dejá
que maneje esa confirmación con el usuario tal cual lo define su propio flujo.

## 6. Después de archivar: cerrar el loop con la tarea y/o el ticket

Este paso solo aplica si en el paso 2 quedó un número de tarea y/o de ticket, y solo después de que el
archive del paso 5 haya terminado con éxito.

- **Si hay tarea:** preguntale al usuario si quiere reflejar en la tarea #\<numero\> que el change ya
  quedó implementado y archivado (por ejemplo, marcarla como terminada, o agregar un comentario). Igual
  que ya hace `jkmate-update` en su paso 6: buscá entre las tools realmente conectadas en este momento
  del MCP `mcp-tickets-jakemate` (o `tickets-jkmate-mcp`) si existe alguna de modificación/cambio de
  estado de una tarea existente -- no asumas su nombre de memoria, revisá su firma antes de llamarla.
  Si no aparece ninguna, decíselo con claridad y ofrecé como alternativa agregar un comentario (si hay
  tool para eso) o dejarlo sin acción -- nunca digas que "se cerró la tarea" si en los hechos no hay
  tool para eso.
- **Si hay ticket:** preguntale al usuario qué quiere hacer con el ticket #\<numero\>: comentarlo (por
  ejemplo, avisando que el change ya está implementado y archivado), cerrarlo/cambiarle el estado,
  ambas cosas, o ninguna. Nunca lo des por sentado ni lo hagas de una -- es una acción visible para otra
  persona (aparece en el ticket real del cliente/soporte) y no es reversible con un simple undo, el
  mismo criterio que ya aplica `crear-tarea-dev` para `crear_tarea`.
  El catálogo exacto de tools de `mcp-tickets-jakemate` (o `tickets-jkmate-mcp`, según cuál esté
  conectado) para comentar y cambiar estado no está fijado en este skill a propósito: buscá entre las
  tools disponibles de ese MCP la que corresponda a agregar un comentario y la que corresponda a
  cambiar estado/cerrar (los nombres pueden variar entre instancias), y revisá su firma antes de
  llamarla -- no asumas parámetros de memoria ni reuses a ciegas el nombre de un campo de otra tool del
  mismo MCP (como `NRO_TICKET` de `crear_tarea`, que puede no ser el mismo parámetro acá).
  Mostrale al usuario el texto del comentario y/o el estado nuevo exacto que vas a mandar antes de
  llamarlo, tanto para la tarea como para el ticket.
- Si el MCP no está conectado o pide autorización en esta sesión, decíselo al usuario y seguí sin
  bloquear nada -- el archive del paso 5 ya se completó igual; esto queda como pendiente manual.
- Si el usuario prefiere no tocar la tarea y/o el ticket, no insistas -- es trazabilidad informativa,
  no un requisito del archive.

## 7. Resultado final

Mostrá el resumen que ya da `openspec-archive-change` (ubicación del archive, si sincronizó, warnings
de artifacts/tasks) tal cual, sin recortarlo, y agregale al final:

- El aviso de SQL pendiente del paso 3, si hubo alguno (qué formulario, qué archivo), y el aviso de
  rollback faltante, si hubo alguno (qué aplicado destructivo quedó sin respaldo en `rollback/`).
- Si había tarea: qué se hizo con ella (marcada, comentada, o "sin acción"/"MCP no disponible").
- Si había ticket: qué se hizo con él (comentado, cerrado, ambas, o "sin acción" si el usuario no
  quiso tocarlo, o "MCP no disponible" si no se pudo).

**Guardrails**
- No dupliques la lógica de `openspec-sync-specs` ni de `openspec-archive-change`: merge de specs,
  checks de artifacts/tasks y el `mv` a `archive/` siguen siendo su responsabilidad exclusiva.
- Resolvé el change una sola vez (paso 1) y pasale el nombre explícito a los dos skills del plugin --
  no dejes que cada uno le vuelva a preguntar al usuario por separado.
- El sync (paso 4) va siempre antes del archive (paso 5), nunca al revés ni salteado, aunque
  `openspec-archive-change` también sepa ofrecerlo por su cuenta.
- Los dos avisos del paso 3 (`db-scripts/*/pendientes/` y rollback faltante) son informativos --
  nunca bloquees el archive por esto, ni muevas o edites un script vos mismo desde este skill, ni te
  pongas a extraer el rollback que falta: eso es trabajo de `jkmate-apply`, acá solo se señala.
- Nunca marques/comentes una tarea ni comentes/cierres un ticket sin confirmación explícita del
  usuario para esa acción puntual, ni asumas el nombre o la firma de la tool sin verificarla primero.
- Si no hay tarea ni ticket asociado, no lo conviertas en una pregunta para el usuario -- simplemente
  no aplica.
