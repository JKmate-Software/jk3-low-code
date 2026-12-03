---
name: jkmate-propose
description: >-
  Genera la propuesta de un change de OpenSpec en este repo JKmate sobre openspec-propose, agregando:
  prefijo DEV_INITIALS en el nombre, trazabilidad con la tarea de desarrollador y/o el ticket de origen
  en proposal.md, SQL completo de cada task de BD en db-scripts/<Formulario>/pendientes/, impacto con
  riesgo vía JKMT_DONDE_SE_USA cuando se modifica un objeto existente, las convenciones de
  convenciones-jkmate, un comentario técnico de inicio en la tarea y un mensaje para el cliente en el
  ticket (se publica con ok), y ofrece el commit y el push de solo esa propuesta. Usar ante "proponé un change", "armame la propuesta", un número de tarea para
  proponer, o al pasar de una exploración a una propuesta formal, aunque no se nombre este skill.
---

Capa sobre `openspec-propose`: la creación del change, el schema y la escritura de artifacts son suyos.
Este skill prepara el contexto antes y ajusta los artifacts después. Solo planifica: no implementa
código ni ejecuta scripts.

## 1. Contexto de origen

Resolvé cuál de estas fuentes aplica; si no es evidente, preguntá una sola vez:

- **Número de tarea** (`COD_ASIGNACION_JK3`): traela según "Traer una tarea" de
  `.claude/skills/_shared/tickets-y-tareas.md`. Su `DESCRIPCION` es el brief; si trae `NRO_TICKET`,
  guardalo también.
- **Ticket**: lo da el usuario o vino de una exploración previa en esta conversación (brief
  `## Ticket #<n> -- <título>`). No queda persistido en ningún artifact, así que buscalo en el
  contexto. Si no está claro que haya uno, preguntá si la propuesta corresponde a algún ticket.
- **Texto libre**: sin tarea ni ticket, trabajá con la descripción tal cual.

La trazabilidad es opcional, nunca bloqueante.

**Referencia Delphi**: si el pedido nombra un archivo (`.pas`/`.dfm`) o formulario Delphi como
referencia ("mirá cómo está hecho abmclientes.pas"), aplicá "Referencia nombrada en un pedido" de
`_shared/delphi-referencia.md` antes de invocar `openspec-propose`: ubicarlo (si hay varios
candidatos o ninguno, preguntá), leer `.pas` y `.dfm`, y que `design.md` cite la ruta relativa a
`DELPHI_SRC_PATH` y la lógica reutilizada.

Si hay ticket y existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`),
sumalo al brief: la propuesta resuelve la necesidad y la alternativa recomendada o confirmada, no el
pedido literal, y las preguntas que sigan abiertas en "Pendiente" son ambigüedades de alcance (paso 7).
Si no existe, seguí sin él y no invoques `jkmate-ticket-validate`.

**Migraciones pendientes**: consultá sin filtros según `_shared/migraciones-pendientes.md`, aunque
`jkmate-explore` ya lo haya hecho en la sesión (la base pudo cambiar). Si hay pendientes, mostrá el
aviso junto al contexto de origen, sin esperar respuesta; si la base está al día, no lo menciones; si
la herramienta no está disponible, una línea.

## 2. Nombre e invocación

Si `.env` (raíz del repo, gitignorado; ver `.env.example`) define `DEV_INITIALS`, el change se llama
`<DEV_INITIALS>-<nombre-kebab>`: el nombre que dio el usuario o el que derive `openspec-propose`, sin
duplicar el prefijo si ya lo tiene. Sin la variable, va sin prefijo y sin preguntar.

Invocá `openspec-propose` (Skill tool) con ese nombre y dejá que genere todos los artifacts. Los pasos
siguientes se aplican sobre lo que generó.

## 3. Trazabilidad en proposal.md

Si hay tarea y/o ticket, agregá como primeras líneas de `proposal.md` las que correspondan, con el
formato de "Trazabilidad en proposal.md" de `_shared/tickets-y-tareas.md`. Sin números, no agregues
nada.

## 4. SQL de las tasks de BD (obligatorio si hay alguna)

Regla dura del repo (`CLAUDE.md`, "Seguridad de datos"). Por cada task que cree o altere un objeto de
base o inserte datos:

- Escribí el SQL completo y ejecutable (`CREATE OR ALTER`, `ALTER`, `INSERT`, con `SET TERM` si hace
  falta) en `db-scripts/<NombreFormulario>/pendientes/<nombre>.sql`, y que la task referencie ese
  archivo. Nada de "crear el procedure que haga X" sin script: lo que no está escrito no se puede
  validar.
- Clasificá cada script (criterio en `db-scripts/README.md`):
  - **Destructivo sobre algo existente** (`ALTER`/`DROP`/`CREATE OR ALTER` de un objeto existente,
    `UPDATE`/`DELETE`): sumá una task **previa** que extraiga el estado actual a
    `rollback/<nombre>-rollback.sql`, con `extract_ddl` de `jk3-*` o un `SELECT` por
    `firebird-desarrollo` (nunca `isql`; detalle en `db-scripts/README.md`, Rollback).
  - **Datos de prueba**: la task apunta a `datos-prueba/<nombre>.sql`, no a `pendientes/`.
  - **Resto** (`CREATE` nuevo, `INSERT` de catálogo): `pendientes/`, con el `DROP`/`DELETE` inverso en
    el encabezado.
- `<NombreFormulario>` es el identificador del formulario sin prefijo de módulo
  (`abm/consulta_de_comprobantes` → `consulta_de_comprobantes`), el mismo que el primer tramo de
  `specs/<capability-path>/`. Si `proposal.md` y `tasks.md` usan formas distintas, unificalas.
- Si el change toca varios formularios y no está claro dónde va el script, dejalo como pendiente de
  definir con el desarrollador.
- Preferí scripts cortos e idempotentes (`CREATE OR ALTER`): la ejecución para en el primer error y
  no hay rollback.
- No agregues una task de "ejecutar el script": ejecutarlo, con la confirmación del programador, es
  parte de `jkmate-apply`.

## 4b. Pendientes que tocan el change

Con los artifacts y los scripts ya escritos, consultá de nuevo según `_shared/migraciones-pendientes.md`
con los filtros derivados del change (procesos de sus formularios; tablas y SPs de sus scripts en
`pendientes/`; sin nada derivable, sin filtros). Guardá los coincidentes y los filtros usados para el
Resultado (paso 8). Si el desarrollador corrige los filtros, repetí la consulta. Si no hay
coincidentes (código `2`), el Resultado no agrega marcas.

## 5. Impacto de objetos existentes modificados (obligatorio si aplica)

Si el change modifica (no crea) un SP, webservice, browser o reporte, corré `JKMT_DONDE_SE_USA` por
cada uno según `.claude/skills/_shared/donde-se-usa.md`. Agregá cada consumidor a `Impact` en
`proposal.md` con el riesgo de la tabla de ese archivo, aunque no estuviera en el alcance original
(ej. "`FORM_X` (riesgo ALTO): usa `WEBSERVICE_Y`, que pierde el campo `CAMPO_Z`"). Para un SP, sumá
también los consumidores Delphi ("Consumidores Delphi" del mismo archivo), con su riesgo y la nota de
recompilar y redistribuir. Es información de riesgo, no un motivo para pausar.

## 6. Convenciones

Antes de decidir algo de estos dominios en `design.md`/`tasks.md`, invocá una vez por dominio el skill
correspondiente. Volvé a consultarlo solo si surge una decisión que la primera respuesta no cubrió.

- SP, tablas, generadores, contrato de retorno, tipos de dato → `convenciones-jkmate:firebird-conventions`
- JS de eventos y grillas, webservices, browsers, reportes → `convenciones-jkmate:jk3-javascript-conventions`
- C#/.NET → `convenciones-jkmate:netcore-conventions`
- Dart/Flutter → `convenciones-jkmate:flutter-conventions`
- Confirmación humana, secretos, operaciones con efecto real → `convenciones-jkmate:agent-safety-conventions`
- Qué control usar, validaciones, patrones de formulario de este repo → `docs/convenciones/preferencias-formularios.md` (leer, no es skill)

## 7. Ambigüedad de alcance

`openspec-propose` ya exige resolver con el usuario cualquier ambigüedad que cambie el alcance antes de
escribir `tasks.md`. Un caso frecuente en este repo: un control, webservice o browser existente que
podría solapar con lo pedido. Verificalo con evidencia (`AGENTS.md` del formulario, specs archivadas,
`dependencias/dependencias.json`, `obtener_estado_formulario`/`get_dependencies`). Si sigue siendo
ambiguo reusar o crear, pausá y preguntá; no lo resuelvas con una nota ni con una task de "confirmar
después".

## 7b. Mensajes de inicio en la tarea y el ticket

Solo si hay tarea y/o ticket (paso 1; el ticket puede venir del `NRO_TICKET` de la tarea) y los
artifacts quedaron escritos. Seguí "Mensajes de inicio y cierre" de `_shared/tickets-y-tareas.md`
(parte **Inicio**): el comentario técnico en la tarea se guarda sin preguntar; el mensaje público del
ticket se muestra al desarrollador y se publica solo con su ok (o tras el ajuste que pida). Si este
change ya tenía su mensaje de inicio (se está re-proponiendo), no lo dupliques.

## 8. Resultado

Al resumen de `openspec-propose` (sin recortarlo) sumale:

- Tarea y/o ticket agregados a `proposal.md`.
- Mensajes de inicio (paso 7b): tarea comentada / ticket publicado, ajustado o no publicado / MCP no
  disponible (con el texto para cargarlo a mano).
- Scripts dejados en `pendientes/`, `rollback/` y `datos-prueba/`, aclarando que `jkmate-apply` va a pedir confirmación antes de
  aplicarlos.
- Convenciones consultadas.
- Consumidores agregados a `Impact` por `JKMT_DONDE_SE_USA`, destacando los de riesgo ALTO.
- **Migraciones pendientes que tocan el change** (paso 4b, solo si hubo coincidentes): el aviso con los
  filtros usados, cada `codScript` con sus objetos coincidentes y el total de pendientes, y la
  recomendación de aplicarlos desde la GUI de ClienteFlutterMigraciones antes de implementar y de
  revisar si el SQL propuesto parte de la versión vigente del objeto. Ofrecé corregir los filtros.
- **git, solo esta propuesta**: ofrecé commitearla y subirla para que el equipo vea en qué está cada
  uno y quede respaldada, siguiendo `_shared/git-commit.md` (acción `proponer`). Rutas:
  `openspec/changes/<name>/`, los scripts de este change en `db-scripts/` y los `.md` de `docs/` de
  este ticket o change generados en la conversación (validación, exploración, cotización). Si dice
  que no, no insistas: el commit del archive se los lleva igual.
