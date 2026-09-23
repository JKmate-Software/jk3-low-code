---
name: jkmate-apply
description: Implementa las tasks de un change de OpenSpec en este repo de JKmate agregándole dos capas específicas por encima del skill del plugin "openspec-apply-change": hacer cumplir el protocolo obligatorio de compilación de JK3 (llamar compilar_y_previsualizar después de cada tanda de tools MCP estructurales -- crear_control, crear_evento_*, *_columna_grilla, etc. -- antes de dar una task de estructura por verificada, y antes de releer form.json/form.html) y forzar el flujo seguro de scripts SQL de db-scripts/ (nunca ejecutar DDL/INSERT de un .sql en pendientes/ sin confirmación explícita del desarrollador, y moverlo a aplicados/ con prefijo de fecha recién después; extraer el respaldo del estado actual a db-scripts/<Formulario>/rollback/ ANTES de correr cualquier ALTER/DROP sobre un objeto existente o UPDATE/DELETE sobre datos, porque después ya no se puede recuperar; y no arrastrar al flujo de confirmación los scripts de datos-prueba/, que son fixtures descartables y nunca llegan a aplicados/). Usar siempre que el usuario pida implementar, aplicar o seguir con las tasks de un change de OpenSpec en este repo -- incluso si no menciona "jkmate-apply" ni "openspec-apply-change" explícitamente, porque el objetivo de este skill es justamente que /openspec-apply-change nunca corra "pelado" en este repo, sin estas dos capas encima, y termine escribiendo DDL a lo loco o dando una task de formulario por hecha contra un form.html desactualizado.
---

Este skill es una capa fina sobre el skill del plugin `openspec-apply-change`: no reimplementa su
loop de selección de change, lectura de `contextFiles` ni el ciclo de implementar-tasks-y-marcar-
checkbox. Es el mismo patrón que `jkmate-explore` aplica sobre `openspec-explore` y `jkmate-propose`
sobre `openspec-propose` -- pero acá la diferencia es que las dos capas de abajo no van antes/después
de invocar al skill del plugin, sino que quedan **activas todo el tiempo mientras ese loop corre**,
porque son reglas que hay que cumplir en medio de la implementación, no al principio o al final.

## 1. Arrancar el flujo real

Invocá el skill `openspec-apply-change` (Skill tool) tal cual el usuario lo hubiera pedido con
`/openspec-apply-change`. Dejá que resuelva la selección del change, lea el estado y los
`contextFiles`, y entre en su loop de implementar tasks. A partir de ahí seguís ese loop -- mostrar
progreso, marcar `- [ ]` → `- [x]`, pausar ante ambigüedad -- tal cual lo define, pero con las dos
reglas de abajo activas en todo momento mientras vas resolviendo tasks.

## 2. Regla activa: protocolo de compilación antes de dar una task de estructura por hecha

Las tools MCP de estructura de JK3 (`crear_control`, `modificar_control`, `mover_control`,
`eliminar_control`, `agregar_columna_grilla`/`modificar_columna_grilla`/`eliminar_columna_grilla`,
`crear_evento_formulario`/`crear_evento_control`/`crear_evento_columna_grilla`, etc.) escriben a la
base al instante, pero **no regeneran `form.html`**. Si releés el archivo antes de compilar vas a ver
el estado viejo del formulario y podés convencerte -- vos o el usuario -- de que un cambio no se
aplicó cuando en realidad solo falta compilar. `openspec-apply-change` no sabe nada de esto: para él,
una task está resuelta en cuanto hizo el cambio, sin ese paso intermedio.

Esto también aplica a tools que crean/linkean webservices, browsers y reportes (`crear_webservice_
desde_procedure`, `modificar_webservice`, `linkear_webservice_formulario`, `crear_browser`,
`linkear_browser_formulario`, `crear_reporte`, `linkear_reporte_formulario`, etc.): no tocan
`form.html` así que no disparan por sí solas la necesidad de compilar, pero si una task de evento
(`crear_evento_control`) va a consumir uno de estos objetos, verificá que quedó bien creado y linkeado
(`listar_webservices_del_formulario`/`listar_browsers_del_formulario`/`listar_reportes_del_formulario`)
antes de escribir el evento que depende de él -- si el evento referencia un webservice que en realidad
no llegó a linkearse, vas a arrastrar el error sin notarlo hasta que se pruebe el formulario.

Mientras vas resolviendo tasks de estructura de un formulario:

- El corte de una tanda lo define la secuencia de tasks *consecutivas* que usan tools estructurales,
  no el encabezado de `tasks.md` que las agrupa. La mayoría de las veces coincide con el agrupamiento
  que ya trae el archivo (por ejemplo, todas las tasks bajo "Formulario: controles"), pero si un mismo
  grupo mezcla, por ejemplo, `crear_control` con una task de Playwright en el medio, la tanda estructural
  termina en la última task de estructura antes de esa interrupción, no al final del encabezado. No
  llames a `compilar_y_previsualizar` después de cada tool individual (es ruido innecesario), pero
  tampoco esperes a haber terminado el change entero si hay varias tandas de naturaleza distinta.
- Si `tasks.md` ya trae su propio grupo explícito de "Compilación y verificación" (algunos changes lo
  arman así, en vez de dejarlo implícito), esas tasks *son* el checkpoint de la tanda estructural que
  las precede -- no compiles dos veces por el mismo cambio. Resolvé esa tanda estructural, encadená sin
  pausa las tasks explícitas de compilación/verificación, y marcá ambos grupos juntos una vez confirmado.
- Al terminar una tanda, llamá a `compilar_y_previsualizar` y esperá su respuesta.
  - Si la llamada a la tool falla o no responde (error de conexión, VFS no montado), es un problema de
    entorno, no de negocio -- reportalo como tal y no reintentes en loop.
  - Si la tool responde pero sin `exitoso: true`, es un fallo de negocio: revisá primero las causas
    típicas antes de escalar -- un `ID` de control duplicado (por ejemplo un control de una prueba
    anterior que quedó sin borrar), un `contenedorPadreId` que ya no existe, o un error de sintaxis en
    el JS de un evento recién creado. Si identificás la causa y es corregible con las mismas tools
    (`eliminar_control` del duplicado, corregir el JS del evento), corregila y recompilá antes de
    escalar. Si no es evidente, no lo bloquees "en el aire" ni lo deshagas por tu cuenta -- reportalo
    como el bloqueo que ya contempla `openspec-apply-change` ("Error o bloqueo encontrado → reportar y
    esperar guía") y dejá explícito qué quedó a medio escribir en la base durante esa tanda.
- Recién con la compilación confirmada, releé `form.json`/`form.html` en frío buscando el `ID`
  puntual de lo que cambiaste (no listes el árbol completo con `obtener_estado_formulario` salvo que
  no tengas el VFS montado) y confirmá que quedó como esperabas. Si `exitoso: true` pero lo que leés no
  coincide con lo que esperabas (falta el control, quedó con una propiedad distinta), tratalo igual
  como un bloqueo -- una compilación "exitosa" no es por sí sola evidencia de que la task quedó bien.
- Solo entonces marcá como `- [x]` las tasks de esa tanda. Una task de estructura que hiciste pero
  todavía no compilaste/verificaste sigue siendo una task en curso, no completada.

## 3. Regla activa: ningún script de `db-scripts/` se ejecuta sin confirmación explícita

Cuando una task diga que hay que ejecutar un script que ya quedó escrito en
`db-scripts/<Formulario>/pendientes/<nombre>.sql` (normalmente porque `jkmate-propose` ya redactó la
task así), la redacción de la task **no es** la autorización para correrlo -- es una regla dura del
repo (`CLAUDE.md`, sección "Seguridad de datos"): ningún DDL (crear/alterar tabla, procedure, vista,
trigger, índice) ni INSERT directo corre contra la base sin que el desarrollador humano lo confirme
explícitamente para ese script puntual.

- **Gate de rollback, antes de pedir la confirmación.** Si el script es destructivo sobre algo
  preexistente (`ALTER`/`DROP`/`CREATE OR ALTER` sobre un objeto que ya existe, o `UPDATE`/`DELETE`
  sobre datos) y todavía no existe su `db-scripts/<Formulario>/rollback/<nombre>-rollback.sql`,
  extraelo **primero** -- el cuerpo actual con `isql -ch <charset> -x` (byte-exacto), o el `UPDATE`
  inverso / respaldo de las filas afectadas según el caso -- y mostráselo al desarrollador junto con
  el script. El respaldo es parte de lo que se confirma, no un trámite posterior: una vez que el
  `ALTER` corrió, el cuerpo viejo ya no se puede recuperar de ningún lado. Si la base es `ISO8859_1`
  y el objeto tiene literales acentuados que se comparan contra datos, guardá el archivo en latin-1 y
  dejá la advertencia de encoding en su encabezado (ver `db-scripts/README.md`). Un `CREATE` de objeto
  nuevo o un `INSERT` de catálogo no necesitan archivo aparte: alcanza con el `DROP`/`DELETE` inverso
  documentado en el encabezado del propio script.
- Antes de ejecutar nada, mostrale al desarrollador el contenido **tal cual quedó escrito en ese
  momento** en `pendientes/<nombre>.sql` (o al menos qué objetos crea/altera) y pedile confirmación
  explícita para correr *ese* script. Una aprobación anterior no vale como confirmación válida en
  ninguno de estos casos: un "dale, seguí con las tasks" genérico sobre el change entero; una
  aprobación dada antes de que la task de escritura terminara el archivo (pudo haber cambiado desde
  entonces); o una aprobación en bloque de varios scripts pendientes a la vez ("ejecutá los dos") --
  tratá cada script como su propia confirmación aunque el desarrollador los apruebe en el mismo mensaje.
- Si el desarrollador rechaza el script o pide cambios en vez de confirmarlo: editá el archivo en
  `pendientes/` con lo que pidió, y la próxima vez que lo muestres para confirmar es una confirmación
  nueva sobre la versión corregida -- no arrastres la aprobación vieja. Dejá la task de BD sin marcar,
  y si otra task más adelante depende del objeto que ese script crea (por ejemplo, un webservice sobre
  el stored procedure), esa task downstream queda bloqueada también hasta que el script se confirme y
  se aplique -- no la resuelvas asumiendo que el objeto ya existe.
- Con la confirmación en mano:
  - Si tenés forma de ejecutarlo (por ejemplo `query_database`), corré el script y después movelo a
    `aplicados/` con prefijo de fecha: `AAAAMMDD-<nombre>.sql`.
  - Si no podés ejecutarlo vos, pedile al desarrollador que lo corra manualmente. Recién cuando
    confirme que ya lo aplicó, movés el archivo a `aplicados/` con el mismo prefijo de fecha -- no lo
    muevas por anticipado asumiendo que lo va a correr.
  - Si el script tenía respaldo en `rollback/`, renombralo con **el mismo prefijo de fecha y el mismo
    nombre base** que el aplicado (`AAAAMMDD-<nombre>-rollback.sql`) para que se lea de un vistazo cuál
    deshace a cuál -- pero **dejalo en `rollback/`**: ese archivo no se mueve nunca.
- Marcá la task de BD como completada solo después de que el script terminó en `aplicados/`, no antes.
- **Dos scripts que no siguen este flujo**, y conviene no forzarlos dentro:
  - Los de `datos-prueba/` (fixtures de Playwright, seeds de desarrollo) no piden confirmación ni se
    mueven a ningún lado: `datos-prueba/` es su destino definitivo. Si encontrás uno en `pendientes/`,
    está mal ubicado -- movelo a `datos-prueba/`, sacale el prefijo de fecha si lo tiene, y avisá.
  - Ejecutar un rollback **no** consiste en mover su archivo a `aplicados/` (ahí perderías el
    respaldo): copialo como `aplicados/AAAAMMDD-revertir-<nombre>.sql`, porque cambió la base y eso
    debe quedar en el historial, y dejá el original donde está.
- Esto es exactamente el flujo que ya describe `db-scripts/README.md` -- esta regla no inventa nada
  nuevo, solo se asegura de que se cumpla en el momento de implementar, ya que `openspec-apply-change`
  genérico no conoce esta carpeta ni esta convención.

## 4. Resto del flujo: delegado entero a openspec-apply-change

Selección del change, progreso, pausas por ambigüedad o error, y el resto de las tasks que no sean de
estructura de formulario ni de BD siguen el loop tal cual lo define `openspec-apply-change`. No
dupliques esa lógica -- las dos reglas de arriba son condiciones adicionales para marcar una task como
completada, no un flujo paralelo.

## 5. Al mostrar el resumen final

Sumale al resumen que ya da `openspec-apply-change` (sin recortarlo) una mención breve de:

- Cuántas tandas de estructura se compilaron y verificaron con éxito durante la sesión.
- Qué scripts de `db-scripts/` se movieron a `aplicados/` (con su fecha) y cuáles quedaron todavía en
  `pendientes/` esperando confirmación o ejecución manual del desarrollador.
- Qué respaldos quedaron en `rollback/` por los scripts destructivos que se aplicaron, nombrándolos --
  es lo que el desarrollador necesita a mano si algo sale mal después de cerrar la sesión.

**Guardrails**
- No dupliques la lógica de `openspec-apply-change`: selección de change, `contextFiles`, progreso y
  manejo de bloqueos siguen siendo su responsabilidad.
- Nunca marques una task de estructura como `- [x]` sin haber confirmado `compilar_y_previsualizar`
  primero y releído el archivo resultante en frío.
- Nunca ejecutes DDL/INSERT de `db-scripts/*/pendientes/` sin una confirmación explícita del
  desarrollador para ese script puntual -- ni por costumbre, ni porque la task lo describa, ni porque
  el desarrollador ya aprobó el change en general.
- Un script solo pasa a `aplicados/` después de haberse ejecutado (por vos) o de que el desarrollador
  confirmó que lo aplicó manualmente -- nunca antes, y siempre con el prefijo de fecha `AAAAMMDD-`.
- Nunca ejecutes un script destructivo sobre algo preexistente (`ALTER`/`DROP` de un objeto que ya
  existe, `UPDATE`/`DELETE` de datos) sin que su respaldo esté escrito en `rollback/` **antes** --
  después del `ALTER` ya no hay de dónde sacarlo.
- Si compilar falla o el desarrollador no confirma un script, tratalo como el resto de los bloqueos de
  `openspec-apply-change`: reportar y esperar guía, no forzar el avance.
