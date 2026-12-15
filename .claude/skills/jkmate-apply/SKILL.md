---
name: jkmate-apply
description: >-
  Implementa las tasks de un change de OpenSpec en este repo JKmate sobre openspec-apply-change,
  con dos reglas activas durante todo el loop: compilar_y_previsualizar y verificar form.json/form.html
  antes de dar por hecha una tanda de tasks de estructura, y el flujo seguro de scripts de BD de
  db-scripts/<Formulario>/pendientes/ (confirmación explícita del programador, ejecución por el agente
  con firebird-desarrollo o manual, siempre en DESARROLLO, registro en aplicados/). Usar siempre que
  se pida implementar, aplicar o seguir con las tasks de un change, aunque no se nombre este skill.
---

Capa sobre `openspec-apply-change`: su loop (selección del change, `contextFiles`, progreso, marcar
`- [x]`, pausas ante ambigüedad o error) se usa tal cual. Las dos reglas de abajo no van antes ni
después: son condiciones extra para dar una task por completada, activas mientras el loop corre.

## 1. Arrancar

Invocá `openspec-apply-change` (Skill tool) como si el usuario hubiera escrito `/openspec-apply-change`
y seguí su loop con las reglas 2 y 3 activas.
Antes de crear controles o eventos, leé `docs/convenciones/preferencias-formularios.md`.

**Formularios no montados** (antes de la primera task que toque un formulario): obtené los
formularios del change según `_shared/procesos-del-change.md` ("Formularios") y, por cada uno sin
carpeta `JK3-ADA/Forms/<cod>-<nombre>/`:

- Si faltan las tools `*_formulario_vcs` (ADA < 1.8.0, `_shared/vcs-formularios.md` sección 1), una
  línea ("`<nombre>` no está montado y este ADA no permite tomarlo desde el agente: tomalo desde ADA")
  y seguí.
- Si no, `buscar_formulario_vcs` y ofrecé solicitar o tomar según el `ESTADO`, con el flujo y las
  confirmaciones de `jkmate-form-checkout` (el `motivo` cita este change y su tarea o ticket). Nunca
  solicites ni tomes sin el ok explícito de esa confirmación; la aprobación del change no cuenta.
- Mientras un formulario no esté montado (solicitud pendiente, rechazada, tomado por otro o declinado),
  sus tasks quedan bloqueadas: decilo y seguí con las que no dependen de él (p. ej. scripts de BD,
  documentación).

**Webservices y browsers existentes** (antes de la primera task que modifica uno: cabecera,
parámetros o columnas con `modificar_webservice`, `*_parametro_webservice`, `modificar_browser`,
`*_parametro_entrada_browser`, `*_columna_salida_browser`):

- Si faltan las tools `*_metodo_webservice_vcs`/`*_browser_vcs` (ADA < 1.11.0), una línea ("`<nombre>`
  se va a modificar sin tomarlo: este ADA no permite tomarlo desde el agente; tomalo desde el IDE de
  JK3") y seguí.
- Si ya figura en `listar_*_tomados_vcs`, no ofrezcas nada.
- Si no, ofrecé tomarlo con la confirmación de tomar de `jkmate-dep-checkout` (sección 1: pisa la
  versión local con la de la central). La aprobación del change no cuenta como ok.
- Los creados por el mismo change (`crear_webservice_desde_procedure`, `crear_browser`) no se
  ofrecen: quedan tomados en la local y no existen en la central.
- Si el desarrollador declina (o la toma falla, p. ej. lo tiene otro), la task no se bloquea: seguí y
  mencionalo en el resumen final (el cambio queda solo en la base local y el próximo checkout lo
  pisa).

## 2. Regla: compilar y verificar antes de dar por hecha una tanda de estructura

Las tools de estructura (`crear_control`, `modificar_control`, `mover_control`, `eliminar_control`,
`*_columna_grilla`, `crear_evento_*`) escriben en la base al instante pero no regeneran `form.html`:
releerlo sin compilar muestra el estado viejo.

- **Tanda** = tasks consecutivas que usan tools estructurales. Suele coincidir con un grupo de
  `tasks.md`, pero si en el medio hay una task de otra naturaleza (p. ej. Playwright), la tanda
  termina antes. No compiles después de cada tool ni recién al final del change.
- Si `tasks.md` trae un grupo explícito de "Compilación y verificación", ese es el checkpoint de la
  tanda anterior: no compiles dos veces; resolvé ambos grupos seguidos y marcalos juntos.
- Webservices, browsers y reportes (`crear_webservice_desde_procedure`, `modificar_webservice`,
  `crear_browser`, `crear_reporte`, `linkear_*`) no requieren compilar, pero antes de escribir un
  evento que los consume verificá que quedaron creados y linkeados (`listar_*_del_formulario`).
- Al cerrar la tanda, llamá a `compilar_y_previsualizar` y esperá la respuesta:
  - Si la tool falla o no responde (conexión, VFS no montado): es un problema de entorno; reportalo
    sin reintentar en loop.
  - Si responde sin `exitoso: true`: revisá las causas típicas (un `ID` duplicado que quedó de una
    prueba, un `contenedorPadreId` que ya no existe, un error de sintaxis en un evento recién creado).
    Si se corrige con las mismas tools, corregí y recompilá. Si no, reportalo como bloqueo indicando
    qué quedó a medio escribir en la base; no deshagas nada por tu cuenta.
- Con la compilación OK, releé `form.json`/`form.html` buscando el `ID` puntual (no uses
  `obtener_estado_formulario` salvo sin VFS). Si no coincide con lo esperado, es un bloqueo aunque la
  compilación haya sido exitosa.
- Recién ahí marcá `- [x]` las tasks de la tanda.

## 3. Regla: scripts de BD

Ningún DDL ni INSERT directo corre contra la base fuera de este flujo (`CLAUDE.md`, "Seguridad de
datos"; `db-scripts/README.md`). `jkmate-propose` deja cada script en
`db-scripts/<Formulario>/pendientes/<nombre>.sql`. La aprobación del change no autoriza nada: el gate
es la confirmación del programador (3.2); el entorno solo define quién ejecuta después.

### 3.1 ¿Puede ejecutar el agente? (una vez por sesión)

Los scripts de `db-scripts/` se aplican **siempre en DESARROLLO**, con el server
`firebird-desarrollo` (base única, fija). No hay base destino que elegir; ver
`.claude/skills/_shared/firebird-mcp.md`.

Al llegar a la primera task de BD, verificá que `firebird-desarrollo` esté conectado en la sesión
(`mcp__firebird-desarrollo__execute-query` disponible, vía ToolSearch si está diferida). Si está,
ejecuta el agente (3.3). Si no (no declarado en `.mcp.json` o no conectado), ejecución manual (3.5),
informando el motivo. No se "prueba a ver si anda", y nunca se usa `query_database` para escribir.

Si el desarrollador pide aplicar un script de `pendientes/` en la base de un cliente (`honduras`,
`tepic-test`...), no lo ejecutes: explicale que los scripts se aplican solo en DESARROLLO y que en
un cliente lo corre él a mano. Esa ejecución no mueve el archivo a `aplicados/`.

### 3.2 Confirmación explícita, una por grupo

- **Migraciones pendientes, antes de mostrar el grupo**: consultá según
  `_shared/migraciones-pendientes.md`, cada vez que vayas a pedir un ok (sin reutilizar resultados de
  la sesión), con los SPs y tablas de los scripts del grupo y los procesos del change. Si hay
  coincidentes, incluí en el mismo pedido de ok una **alerta destacada** con los filtros usados, cada
  `codScript` y su objeto, y que aplicar esa migración después pisaría el cambio del change (o que el
  cambio puede salir en conflicto de hash al archivar). El desarrollador puede dar el ok igual,
  aplicar antes la migración desde la GUI de ClienteFlutterMigraciones o no confirmar. Sin
  coincidentes pero con pendientes (`scriptsTotal > 0`), una línea con la cantidad total; al día, nada;
  herramienta no disponible, una línea. La alerta no bloquea ni cambia qué se confirma ni cómo: todo lo
  de abajo sigue igual. Sin scripts del change en `pendientes/`, no se consulta.
- Mostrá todos los `.sql` del change en `pendientes/`, releídos del disco (no de memoria), completos y
  en el orden de las tasks, indicando que el destino es DESARROLLO y el modo (agente con
  `firebird-desarrollo` o manual).
- Un script destructivo sobre algo existente se muestra junto con su `rollback/<nombre>-rollback.sql`.
  Si falta, extraelo antes (ver `db-scripts/README.md`), o pedíselo al desarrollador si no podés. El
  respaldo forma parte de lo que se confirma.
- Los scripts de `datos-prueba/` no entran en el grupo. Si hay uno en `pendientes/`, movelo a
  `datos-prueba/` y avisá.
- Un ok autoriza el grupo mostrado, y se ejecuta exactamente ese contenido.
- No valen como ok: la aprobación del change, un "seguí" anterior a ver los scripts, ni un ok sobre un
  grupo que después cambió.
- Cualquier cambio en el grupo (corrección, archivo agregado o quitado) o un script que aparece más
  adelante en la sesión exige un ok nuevo, mostrando el grupo actualizado.
- Si el programador pide cambios, editá el script en `pendientes/` y volvé a pedir confirmación.

### 3.3 Ejecución por el agente

- Scripts en el orden de las tasks y, dentro de cada uno, sentencias en orden. `SET TERM` y el
  terminador final (`^` o `;`) no se envían: solo marcan dónde termina cada sentencia. Es el único
  tratamiento permitido del texto, junto con descartar los comentarios y líneas vacías entre
  sentencias.
- Partí cada script con `scripts/partir-sql.ps1` (no a mano), y enviá cada sentencia tal como sale:
  `powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\partir-sql.ps1 -Script <ruta>`
  (con `-Sentencia i` devuelve solo esa). Usá su numeración (`i/N`) para reportar. Si termina con
  exit 2, no ejecutes nada de ese script. `ENCODING: latin-1` no cambia nada: el script ya sale
  decodificado y `firebird-desarrollo` translitera los acentos a `ISO8859_1`.
- Una sentencia por llamada a `mcp__firebird-desarrollo__execute-query` (sin `base`: el server es
  de base única), esperando cada resultado. Nunca `execute-batch-queries` para DDL: en el fork corre en paralelo, con commit por
  sentencia y sin cortar ante un error.
- **Etiqueta del change**: cada `execute-query` que aplica una sentencia de un script del change
  (incluidos los rollback que se ejecuten) lleva `change: "<nombre-change>"`, así la auditoría de
  DESARROLLO (`DB_AUDITORIA_CAMBIOS.NOMBRE_CHANGE`) registra a qué change pertenece cada DDL. Los
  `SELECT` de verificación y cualquier otra consulta **no** lo llevan. Detalle en
  `_shared/firebird-mcp.md` ("Parámetro `change`").
- **Server sin soporte del parámetro**: si el schema de `execute-query` (ToolSearch) no declara
  `change`, aplicá igual sin él (no lo mandes: la llamada fallaría) y avisá una sola vez por sesión
  que esas filas quedan sin change y se podrán adoptar al archivar con `jkmate-archive`. No es un
  bloqueo.
- Ante el primer error: detenete (ni sentencias ni scripts restantes), no reintentes, y reportá qué
  quedó aplicado, qué sentencia falló y el error textual. No hay rollback: decí explícitamente que
  DESARROLLO puede haber quedado aplicada en parte. Corregir el script vuelve a 3.2.
- **`SECURITY_ERROR`** (el filtro `validateSql` da falsos positivos con `DELETE`, `UNION`, `;` seguido
  de `INSERT`/`UPDATE`...): nunca reescribas el SQL para esquivarlo (partir palabras, envolver en
  `BEGIN`/`END`, sacar comentarios...) ni actives `MCP_FIREBIRD_SKIP_SAFETY_CHECK`. Detenete como ante
  cualquier error, dejá el script intacto y pasá a manual (3.5); ese contenido ya está confirmado.
- Cada script terminado sin errores se registra (3.4) antes de seguir con el siguiente.

### 3.4 Registro en `aplicados/`

Una vez aplicado el script (por vos, o confirmado por el desarrollador que lo corrió), movelo a
`db-scripts/<Formulario>/aplicados/<AAAAMMDD>-<nombre>.sql` (misma carpeta de formulario, fecha de
aplicación), con esta primera línea y el resto sin cambios:

```sql
-- Change: <nombre-change> | Task: <n.m> | Base: desarrollo | Modo: <firebird-desarrollo o manual> | Aplicado: AAAA-MM-DD
```

Los encabezados viejos (`Server: firebird-escritura`, `Base: <alias> | Modo: firebird`) de scripts
ya aplicados quedan como están.

Si tiene respaldo, renombralo a `rollback/<AAAAMMDD>-<nombre>-rollback.sql` (misma fecha) sin sacarlo
de `rollback/`. La task se marca `- [x]` recién después del movimiento.

Hacelo con `scripts/registrar-aplicado.ps1`, no a mano: copia el resto del archivo byte a byte
(encoding, BOM y saltos de línea intactos), reemplaza la primera línea solo si es la mínima
`-- Change: <change> | Task: <n.m>` (si no, agrega el encabezado arriba) y renombra el respaldo:

```
powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-apply\scripts\registrar-aplicado.ps1 -Script db-scripts\<Formulario>\pendientes\<nombre>.sql -Change <nombre-change> -Task <n.m> -Modo <firebird-desarrollo|manual> [-Fecha AAAA-MM-DD]
```

Con exit 2 no movió nada: leé el error (destino existente, otro change/task en la línea mínima...)
y resolvelo antes de marcar la task.

### 3.5 Ejecución manual

Aplica si falló 3.1 (`firebird-desarrollo` no declarado o no conectado), ante un `SECURITY_ERROR`,
o para scripts de changes anteriores que ya estaban en `pendientes/`. Con la confirmación de 3.2
hecha, indicale al desarrollador qué scripts correr en DESARROLLO y en qué orden (y qué sentencias ya
estaban aplicadas, si venís de un fallo). `query_database`
de `jk3-*` bloquea DDL: no sirve para esto. Movelos a `aplicados/` (`Modo: manual`) recién cuando
confirme que los corrió.

### 3.6 Tasks que dependen de un objeto de BD

Una task que depende de un objeto creado por una task de BD (p. ej. un webservice sobre el SP) queda
bloqueada hasta que ese script esté en `aplicados/`.

## 4. Resumen final

Al resumen de `openspec-apply-change` (sin recortarlo) sumale:

- Tandas de estructura compiladas y verificadas.
- Modo de BD: agente con `firebird-desarrollo`, o manual y por qué.
- Scripts aplicados por el agente (con su archivo en `aplicados/`), scripts para ejecución manual (y
  por qué; cuáles ya se movieron a `aplicados/`) y scripts que siguen esperando confirmación.
- Si un script falló a mitad de camino: qué sentencias quedaron aplicadas en DESARROLLO.
- Respaldos que quedaron en `rollback/` de los scripts destructivos aplicados.
- Webservices y browsers existentes modificados sin tomar (declinado, toma fallida o ADA < 1.11.0).

**Guardrails**
- Ninguna task de estructura pasa a `- [x]` sin `compilar_y_previsualizar` exitoso y relectura en frío.
- Ningún script se ejecuta (ni se pide ejecutar) sin el ok explícito sobre el grupo mostrado con su
  contenido actual.
- El agente ejecuta solo con `firebird-desarrollo` conectado (3.1), siempre en DESARROLLO; ante la
  duda, manual. Nunca un script de `pendientes/` con `firebird-clientes`.
- Solo el contenido confirmado, una sentencia por `mcp__firebird-desarrollo__execute-query`, en orden
  y parando al primer error. Nunca un workaround ante `SECURITY_ERROR`.
- Ningún script destructivo sobre algo existente se ejecuta sin su respaldo en `rollback/`.
- Un script pasa a `aplicados/` solo después de aplicado, y su task se marca solo después de ese
  movimiento.
- Si la compilación falla o un script no se confirma, es un bloqueo: reportar y esperar guía.
