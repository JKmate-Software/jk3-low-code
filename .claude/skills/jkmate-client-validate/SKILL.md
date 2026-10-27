---
name: jkmate-client-validate
description: >-
  Genera en docs/validaciones-cliente/ un .md en lenguaje llano para que el cliente valide el alcance
  de un pedido antes de proponer un change: investiga en modo openspec-explore cómo funciona hoy el
  formulario y el impacto de cumplir el pedido, y lo vuelca en la plantilla de esa carpeta. Usar ante
  "armá un documento para validar con el cliente", "quiero confirmar el alcance antes de implementar",
  "necesito un .md para mandarle al cliente", o un pedido de cliente cuyo impacto hay que chequear
  antes de tocar código.
---

Usa `openspec-explore` como motor de investigación, pero entrega un `.md` para mandarle al cliente, no
un change.

## 1. Pedido y formulario

- Necesitás el texto del pedido (aunque sea informal) y el formulario o proceso afectado. Si falta
  alguno de los dos, pedilo; no lo inventes.
- Si no te dan el formulario, buscalo en `JK3-ADA/Forms/` (`<codProceso>-<nombre>`) y, si hay más de
  un candidato razonable, confirmalo.
- Si hay número de ticket, podés traer el texto real según "Traer un ticket" de
  `.claude/skills/_shared/tickets-y-tareas.md`; si no, seguí con lo que te dieron.
- Si existe `docs/explorations/<ticket>-*-validacion.md` (de `jkmate-ticket-validate`), partí de la
  necesidad y la alternativa recomendada o confirmada, no del pedido literal. Si no existe, seguí sin
  él y no invoques `jkmate-ticket-validate`.

## 2. AGENTS.md

Leé el `AGENTS.md` del formulario antes de explorar, aunque no vayas a modificar nada.

## 3. Investigar

Invocá `openspec-explore` (Skill tool) con el pedido y el formulario. Investigá el formulario real
(controles, `eventos/*.js`, `dependencias/dependencias.json`, `form.json`/`form.html`) para responder
como mínimo:

- ¿Qué puede hacer hoy el usuario respecto de lo que pide? (¿el dato existe pero es de solo lectura?
  ¿no existe? ¿está en otro formulario?)
- ¿Qué habría que cambiar para cumplirlo tal cual está redactado (UI, evento, SP/webservice, permisos)?
- ¿Toca un objeto compartido? Si implica modificar un SP, webservice, browser o reporte existente,
  corré `JKMT_DONDE_SE_USA` según `.claude/skills/_shared/donde-se-usa.md`.
- ¿Qué ambigüedades conviene resolver con el cliente (condiciones de uso, validaciones, alcance exacto,
  impacto en otros procesos, auditoría)?

No implementes nada ni crees un change.

## 4. Redactar

Seguí al pie de la letra `docs/validaciones-cliente/plantilla.md`. El destinatario es el cliente:

- Cero jerga técnica (ni IDs de control, tablas, SPs, webservices, eventos ni tools): todo en términos
  de lo que el usuario hace en pantalla.
- "Cómo funciona hoy" describe lo que constataste en el código. Si hay una discrepancia con lo
  documentado, contásela al usuario antes de escribir el documento.
- "Puntos a confirmar" son preguntas cerradas o de opción simple.
- "Fuera de alcance" anticipa expectativas razonables que el pedido no cubre.

## 5. Guardar y cerrar

Guardalo como `docs/validaciones-cliente/<nombre>.md` según la convención del `README.md` de la
carpeta. Indicá dónde quedó y ofrecé, sin forzar, correr `jkmate-propose` cuando el cliente confirme.
No propongas el change en esta misma pasada.



