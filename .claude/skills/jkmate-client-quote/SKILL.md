---
name: jkmate-client-quote
description: >-
  Genera en docs/cotizaciones/ una cotización de desarrollo en lenguaje llano para enviarle al
  cliente: lo que entendimos del pedido, qué vamos a hacer, qué queda fuera de alcance y un estimado
  de horas por ítem. Parte de una validación de alcance, un change de OpenSpec, un ticket/tarea JKmate
  o el pedido en texto libre, e investiga el formulario real en modo openspec-explore si hace falta.
  Usar ante "cotizá este desarrollo", "armá un presupuesto de horas para el cliente", "cuántas horas
  lleva esto, para mandarle al cliente", aunque no se nombre este skill.
---

Mismo esquema que `jkmate-client-validate`, pero entrega una cotización en vez de preguntas de
alcance. El documento es para el cliente; el desglose técnico que sostiene las horas queda en la
conversación con el desarrollador.

## 1. Fuente del pedido y formulario

Usá la fuente más elaborada que exista, en este orden:

1. **Validación de alcance** en `docs/validaciones-cliente/` para este pedido: tomá de ahí el pedido,
   "Cómo funciona hoy" y "Qué haríamos". Preguntá qué respondió el cliente a los "Puntos a confirmar";
   si no respondió, esos puntos pasan a supuestos (paso 4) o conviene esperar su respuesta.
2. **Change de OpenSpec** (`openspec/changes/<nombre>/`): `proposal.md` y `tasks.md` dan el alcance
   y el desglose de trabajo.
3. **Ticket o tarea JKmate**: traelo según "Traer un ticket" o "Traer una tarea" de la skill `tickets-jkmate-mcp`.
4. **Texto libre** del pedido.

Necesitás el pedido y el formulario o proceso afectado. Si no te dan el formulario, buscalo en
`JK3-ADA/Forms/` (`<codProceso>-<nombre>`) y, si hay más de un candidato razonable, confirmalo. Si
falta el pedido, pedilo; no lo inventes.

## 2. Entender el impacto real

Si ya partís de una validación o un change, no repitas la investigación: solo completá lo que falte.

Si no, leé el `AGENTS.md` del formulario e invocá `openspec-explore` (Skill tool) con el pedido y el
formulario para responder, sobre el formulario real (controles, `eventos/*.js`,
`dependencias/dependencias.json`, `form.json`/`form.html`):

- ¿Qué se puede hacer hoy respecto de lo pedido?
- ¿Qué hay que cambiar para cumplirlo (UI, eventos, SP/webservice, browser, reporte, permisos)?
- ¿Toca un objeto compartido? Si implica modificar un SP, webservice, browser o reporte existente,
  corré `JKMT_DONDE_SE_USA` según `.claude/skills/_shared/donde-se-usa.md`: los consumidores suman
  horas de prueba y regresión.

Si aparecen ambigüedades que cambian mucho las horas, sugerí primero una validación de alcance con
`jkmate-client-validate`. Si el desarrollador prefiere cotizar igual, fijá cada una como supuesto.
No implementes nada ni crees un change.

## 3. Estimar las horas con el desarrollador

1. Armá un **desglose técnico interno** (no va al documento): por cada ítem de "Qué vamos a hacer",
   las piezas concretas (controles, eventos, SP/webservice nuevo o modificado, browser, reporte,
   script de BD) y las horas de cada una. Sumá un renglón de pruebas y puesta en producción, más
   horas de regresión si hay consumidores de `JKMT_DONDE_SE_USA`.
2. Usá horas enteras o medias horas. Si una pieza tiene mucha incertidumbre, dala como rango (ej.
   4 a 6 h) y decí de qué depende.
3. Mostrale el desglose al desarrollador y pedile que confirme o ajuste las horas **antes de escribir
   el documento**. La estimación final es suya: nunca la presentes como definitiva sin su ok.

## 4. Redactar

Seguí al pie de la letra `docs/cotizaciones/plantilla.md`. El destinatario es el cliente y el
documento va como **anexo de un comprobante** que ya trae fecha, referencia (ticket/pedido) y datos
del cliente:

- **Máximo 3000 caracteres** en total, contando título y marcas de formato. Antes de guardar, medilo
  (ej. `(Get-Content <archivo> -Raw -Encoding utf8).Length`); si se pasa, condensá redacción, juntá
  ítems chicos o recortá supuestos obvios, sin perder ítems ni horas.
- Sin encabezado de fecha/referencia, sin cita del pedido recibido y sin saludo ni cierre final: el
  documento termina en "Supuestos de la estimación".
- Se imprime como **texto plano** y además se ve con formato markdown en el portal de tickets: usá
  solo markdown que se lea bien en los dos (`##` para títulos, `**` para negritas, listas). Nada de
  tablas: las horas van en lista, como en la plantilla.
- Cero jerga técnica (ni IDs de control, tablas, SPs, webservices, eventos ni tools): todo en términos
  de lo que el usuario hace en pantalla y con el nombre del menú que él ve.
- **"Lo que entendimos"**: el pedido reformulado y cómo funciona hoy, según lo que constataste en el
  código, en un párrafo breve. Si hay una discrepancia con lo documentado, contásela al desarrollador
  antes de escribir.
- **"Qué vamos a hacer"**: ítems numerados; la misma numeración se usa en la estimación de horas.
- **"Fuera de alcance"**: expectativas razonables que el pedido no cubre (ej. otros formularios que
  usan el mismo dato, migración de datos históricos, reportes nuevos, otras sucursales o empresas).
- **"Estimación de horas"**: lista con una línea por ítem (`1. <Trabajo>: <horas>`) con las horas
  confirmadas; los trabajos sin número de ítem (revisión, pruebas, puesta en producción) van con
  `-.`, y al final `**Total estimado**: <horas>`. Los rangos se escriben "4 a 5"; si hay rangos, el
  total también es un rango.
- **"Supuestos de la estimación"**: las condiciones de las que dependen las horas, incluidos los
  puntos que el cliente no confirmó.
- No incluyas precios, valor hora ni condiciones comerciales salvo que el desarrollador los indique.

## 5. Guardar y cerrar

Guardala como `docs/cotizaciones/<nombre>.md` según la convención del `README.md` de la carpeta.
Indicá dónde quedó, el total de horas y la cantidad de caracteres. Si hay ticket, ofrecé sin forzar
dejar la cotización como mensaje en el ticket según "Escrituras" de la skill
`tickets-jkmate-mcp`. Cuando el cliente la apruebe, el paso siguiente es `jkmate-propose`;
no lo arranques en esta misma pasada.
