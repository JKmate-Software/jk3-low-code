---
name: jkmate-explore
description: Arranca una sesion de exploracion de OpenSpec (modo pensar, no implementar), opcionalmente anclada en un ticket real de soporte de JKmate. Recibe un numero de ticket, o una descripcion libre de un problema, y si corresponde a un ticket lo busca via el MCP mcp-tickets-jakemate (detalle + historial completo de mensajes y eventos) para usarlo como punto de partida del modo explore. Usar siempre que el usuario pida "explorar el ticket <numero>", "investigar/entender el ticket <numero> antes de armar un change", mencione "Explorar Ticket JKmate" explicitamente, o describa en texto libre un problema/reclamo real que podria estar asociado a un ticket de soporte -- incluso si no dice "openspec" ni "explore" ni da un numero, porque justamente ese es el objetivo de este skill: aclarar si hay un ticket detras, traerlo si existe, y entrar en modo explore con ese contexto ya cargado.
---

Este skill conecta dos cosas que normalmente el usuario hace a mano: buscar un ticket de soporte en JKmate y despues pegarlo en una conversacion de exploracion de OpenSpec. Automatiza el paso de "traer el ticket", para que la exploracion arranque ya con el problema real sobre la mesa en vez de con un resumen escrito de memoria.

## 1. Conseguir el punto de partida: numero de ticket o problema sin ticket

El usuario puede darte dos cosas distintas:

- **Un numero de ticket** (ej. `/explorar-ticket-jkmate 4521`, "explorame el ticket 4521", "quiero investigar el reclamo 4521"). Es el `COD_RECLAMO` / `NRO_TICKET` que usan las herramientas del MCP `mcp-tickets-jakemate`. Con esto, segui directo al paso 2.
- **Una descripcion libre de un problema**, sin numero (ej. "un cliente dice que no le anda el filtro de fechas en consulta de comprobantes"). Ahi no asumas nada en ninguna direccion: preguntale al usuario si ese texto corresponde a un ticket ya cargado en JKmate (y en ese caso pedile el numero, o buscalo vos con `listar_tickets`/`listar_tickets_todos` por titulo si te da pistas y confirmaselo antes de seguir) o si es un problema nuevo que todavia no tiene ticket.
  - Si hay ticket: con el numero confirmado, segui al paso 2.
  - Si no hay ticket: no llames a `detalle_ticket`/`historial_ticket` -- no hay nada que traer. Saltea directo al paso 4 (modo explore) usando la descripcion del usuario tal cual como brief de contexto.

Si el usuario no dio ni numero ni descripcion del problema, pedile uno de los dos antes de seguir -- no adivines ni busques "el ultimo ticket".

## 2. Traer el ticket completo

Con el numero, llama en paralelo:

- `mcp__mcp-tickets-jakemate__detalle_ticket` con `P_COD_RECLAMO` -- trae estado, prioridad, tipo, usuario asignado, cliente, titulo, tipo de sistema, contacto y fechas.
- `mcp__mcp-tickets-jakemate__historial_ticket` con `P_COD_RECLAMO` y `P_SOLO_VISIBLE_CLIENTE: false` -- trae la conversacion y los eventos completos en orden cronologico, incluyendo notas internas. La descripcion real del problema casi siempre esta en el historial (primer mensaje), no en el detalle, asi que no te saltees esta llamada.

Si `detalle_ticket` devuelve que el ticket no existe o da error, decíselo al usuario y pará ahí -- no sigas al modo explore sin ticket real. Si el historial viene vacio pero el detalle existe, segui igual con lo que haya (titulo + metadata) y avisa que no hay mensajes registrados.

## 3. Armar el brief de contexto

Este paso solo aplica si hay ticket (si veniste del caso "sin ticket" del paso 1, saltealo -- el brief ya es la descripcion del usuario tal cual).

Con lo que devolvieron ambas llamadas, arma un resumen en Markdown que sirva como punto de partida de la exploracion. No inventes campos que no vinieron en la respuesta ni fuerces una estructura fija -- listá lo que efectivamente hay. Como guia:

```markdown
## Ticket #<numero> -- <titulo>

**Estado:** ... | **Prioridad:** ... | **Cliente:** ... | **Tipo de sistema:** ...
**Asignado a:** ... | **Creado:** ... | **Ultimo cambio:** ...

### Historial (cronologico)
- [<fecha>] <autor/evento>: <mensaje o cambio de estado>
- ...
```

## 4. Entrar en modo explore con ese contexto

Invoca el skill `openspec-explore` (Skill tool) pasando el brief armado (o, si no hay ticket, la descripcion del usuario) como argumento, como si el usuario hubiera escrito `/opsx:explore` seguido de ese contenido. A partir de ahi, seguí la postura de exploracion tal cual la define ese skill: pensar en voz alta, investigar el codebase si aplica, y ofrecer -- sin forzar -- crear un change de OpenSpec cuando algo cristalice. Si conviene un nombre de change y hay ticket, una idea razonable es `ticket-<numero>-<slug-corto-del-titulo>`; si no hay ticket, usa un slug basado en el problema. En ambos casos es sugerencia, no algo a imponer.

No te adelantes a implementar ni a crear el change vos mismo en este paso: tu trabajo en el modo explore es acompañar el pensamiento, no ejecutar.

## 4.1 Si la solucion implica modificar (no crear) un SP/webservice/browser/reporte existente

Si en el curso de la exploracion se identifica que la solucion pasa por modificar un SP, webservice, browser o reporte que YA EXISTE (no crear uno nuevo), antes de dar la exploracion por cerrada corre `JKMT_DONDE_SE_USA` para dimensionar el impacto real -- no esperes a que esto se descubra recien en `jkmate-propose`.

Invoca la tool `query_database` del MCP `jk3-*` conectado (el VFS de la instancia con la que estas trabajando) con `SELECT * FROM JKMT_DONDE_SE_USA(<PROCEDIMIENTO_IN>, <WEBSERVICE_IN>, <REPORTE_IN>, <BROWSER_IN>)`, pasando un solo parametro segun el tipo de objeto y el resto en `NULL`:

- SP -> `PROCEDIMIENTO_IN`
- Webservice -> `WEBSERVICE_IN`
- Browser -> `BROWSER_IN`
- Reporte -> `REPORTE_IN`

El resultado (columnas `WEBSERVICE`, `PROCESO`, `NOMBRE_FUNCION`, `CONTROL`, `BROWSER`, `REPORTE`) lista que formularios/controles/webservices/reportes consumen ese objeto -- para un SP, la propia proc ya expande el impacto a dos niveles (SP -> webservice que lo llama -> formulario que llama a ese webservice) en una sola llamada. Es busqueda de texto (`CONTAINING`), no dependencia estructural garantizada: puede traer falsos positivos con nombres cortos/genericos y solo ve la ultima version de cada evento -- tratalo como una pista fuerte para la conversacion de alcance, no como verdad absoluta.

Suma lo que encuentres a la conversacion de exploracion: si el objeto tiene consumidores no obvios a primera vista, es informacion que deberia pesar en la decision de alcance (¿conviene tocar ese objeto compartido, o aislar la logica nueva para no arrastrar riesgo a otros formularios?) -- no vayas directo a proponer sin haberlo dimensionado. Si la exploracion deriva en `jkmate-propose`, este hallazgo se retoma y se detalla ahi con clasificacion de riesgo por consumidor -- con dejarlo anotado como parte del brief alcanza por ahora.

## 5. Al cerrar la exploracion, sugerir cargar la tarea de desarrollo

Cuando la exploracion llegue a un punto en el que el problema y el alcance quedaron bien definidos -- se haya creado un change de OpenSpec o simplemente haya quedado claro qué hay que hacer, para quién y con qué límites -- sugerí, sin forzar, dar el siguiente paso natural: cargar una tarea de desarrollo con el skill `crear-tarea-dev`. Es la misma lógica que la sugerencia de crear el change -- se ofrece porque el contexto ya está maduro, no porque el flujo lo exija.

No lo sugieras antes de tiempo: si todavía se está entendiendo el problema, o la exploración quedó abierta sin conclusión clara, no tiene sentido empujar hacia una tarea que el desarrollador no podría ejecutar. La señal de que es momento de sugerirlo es la misma que la señal para el change: que alguien podría ya sentarse a escribir criterios de aceptación con lo que hay.

Si el usuario acepta, invocá `crear-tarea-dev` (Skill tool) pasándole el contexto ya reunido en esta exploración -- el brief del ticket (o la descripción del problema, si no había ticket) más lo que haya cristalizado (el change de OpenSpec si se creó, o el resumen del alcance si no) -- para que no haga falta repetir el análisis desde cero. Si hay ticket, pasale también el número para que la tarea quede asociada vía `NRO_TICKET`; si no hay ticket, la tarea se carga sin esa asociación.
