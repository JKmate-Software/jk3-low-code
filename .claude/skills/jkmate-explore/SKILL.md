---
name: jkmate-explore
description: >-
  Explora un problema en modo openspec-explore (pensar, no implementar) partiendo de un ticket de
  soporte JKmate o de un reclamo en texto libre: aclara si hay ticket, lo trae completo (detalle +
  historial) y arranca la exploración con ese contexto. Usar ante "explorá/investigá el ticket <n>",
  "Explorar Ticket JKmate", o cuando el usuario describe un problema real de un cliente antes de armar
  un change, aunque no diga "openspec" ni "explore".
---

Capa sobre `openspec-explore`: trae el ticket real para que la exploración arranque con el problema tal
cual lo reportó el cliente, no con un resumen de memoria. Todo lo de tickets (tools, brief) está en
`.claude/skills/_shared/tickets-y-tareas.md`.

## 1. Punto de partida

- **Número de ticket** (`COD_RECLAMO` / `NRO_TICKET`, ej. "explorá el ticket 4521"): paso 2.
- **Descripción libre**: preguntá si corresponde a un ticket ya cargado (pedí el número, o buscalo con
  `listar_tickets` si te da pistas y confirmalo). Si no hay ticket, pasá al paso 3 con la descripción
  tal cual como brief.
- **Ni número ni descripción**: pedí uno de los dos; no busques "el último ticket".

## 2. Traer el ticket y armar el brief

Seguí "Traer un ticket" de `_shared/tickets-y-tareas.md`. Si el ticket no existe, avisá y pará.

## 2b. Validación de la necesidad, si existe

Si existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`), sumalo al brief:
explorá la necesidad y la alternativa recomendada o confirmada, no el pedido literal. Si no existe,
seguí sin él y no invoques `jkmate-ticket-validate`.

## 2c. Migraciones pendientes en la base local

Consultá los scripts del repositorio central pendientes de aplicar según
`_shared/migraciones-pendientes.md`: una vez por invocación (aunque ya se haya consultado antes en la
sesión), sin filtros salvo que el desarrollador haya indicado formulario, tablas o SPs. Si hay
coincidentes, sumá el aviso al brief; si la base está al día, no lo menciones; si la herramienta no
está disponible, una línea. No esperes respuesta: seguí con el paso 3.

## 2d. Código Delphi, si el pedido lo involucra

- Si el pedido refiere al sistema Delphi o a rehacer en JK3 un formulario que existe en Delphi,
  ubicá el formulario y resumí su estructura y handlers según `_shared/delphi-referencia.md`, y sumalo
  al brief.
- Si el pedido nombra un archivo (`.pas`/`.dfm`) o formulario Delphi como referencia ("mirá cómo está
  hecho abmclientes.pas"), aplicá "Referencia nombrada en un pedido" del mismo archivo: ubicarlo,
  leer `.pas` y `.dfm`, y preguntar si hay varios candidatos o ninguno.

## 3. Modo explore

Invocá `openspec-explore` (Skill tool) con el brief como argumento y seguí su postura: pensar en voz
alta, investigar el código si aplica y ofrecer, sin forzar, crear un change cuando algo cristalice.
Como nombre podés sugerir `ticket-<numero>-<slug>` (o un slug del problema si no hay ticket). No
implementes ni crees el change vos.

## 4. Si la solución modifica un SP/webservice/browser/reporte existente

Antes de cerrar la exploración, corré `JKMT_DONDE_SE_USA` según `_shared/donde-se-usa.md` y sumá los
consumidores a la conversación de alcance: ¿conviene tocar el objeto compartido o aislar la lógica
nueva? La clasificación de riesgo por consumidor la hace después `jkmate-propose`.

## 5. Al cerrar: sugerir la tarea de desarrollo

Cuando alguien ya podría escribir criterios de aceptación con lo que hay (se haya creado un change o
no), ofrecé sin forzar cargar la tarea con `crear-tarea-dev`. Si acepta, pasale el brief, lo que
cristalizó (el change o el resumen del alcance) y el número de ticket si hay, para que quede asociado
vía `NRO_TICKET`. No lo ofrezcas mientras el problema todavía no está entendido.
