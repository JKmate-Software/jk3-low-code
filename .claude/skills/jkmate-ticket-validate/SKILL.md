---
name: jkmate-ticket-validate
description: >-
  Analiza un ticket o pedido de cliente JKmate antes de explorar, proponer o tocar un formulario:
  separa lo que el cliente pide (muchas veces una solución: "habilitá el botón X", "sacá la
  validación Y", "agregá el campo Z") de lo que realmente necesita, detecta reglas o motivos que cita y
  que contradicen o vuelven innecesaria esa solución, contrasta con el sistema real y entrega un
  análisis para el desarrollador más un borrador de mensaje para confirmar la necesidad con el cliente.
  Usar solo cuando el desarrollador lo pide: "validá el ticket <n>", "¿qué necesita realmente el
  cliente?", "analizá este pedido antes de hacerlo". Otros skills (jkmate-explore, jkmate-propose,
  jkmate-client-validate) no deben invocarlo: solo leen su análisis si ya existe.
---

Los desarrolladores tienden a implementar la solución que redacta el cliente sin preguntarse qué
problema intenta resolver. Este skill frena ese reflejo: **no se implementa lo pedido hasta entender
para qué lo pide**. Solo analiza: no implementa, no crea changes y no escribe en el ticket sin
confirmación.

## 1. Traer el pedido completo

- Con número de ticket, seguí "Traer un ticket" de `.claude/skills/_shared/tickets-y-tareas.md`.
  Leé **todo** el historial: la necesidad real suele estar en una frase al pasar ("es para dar de baja
  un contrato de prueba"), en una respuesta posterior o en una nota interna.
- Si el ticket trae capturas o adjuntos, pedilos si no los tenés. Una captura muestra **dónde intentó
  resolverlo el cliente**, que no es necesariamente el lugar donde corresponde la solución.
- Si el MCP no está conectado, trabajá con el texto que te pasen y avisá que falta el historial.

## 2. Descomponer el pedido

Separá explícitamente, citando el texto del cliente:

| Elemento | Pregunta guía |
|---|---|
| **Pedido literal** | ¿Qué pide hacer, tal cual lo escribió? |
| **Solución implícita** | ¿El pedido es una solución (un botón, un permiso, quitar una validación, un campo, un reporte) o un problema? |
| **Objetivo / necesidad** | ¿Qué quiere lograr al final del día? ¿Qué tarea de negocio no puede completar? |
| **Contexto y motivo** | ¿Cuándo pasa, con qué frecuencia, a quién, por qué (error de carga, prueba, caso excepcional, cambio de proceso)? |
| **Reglas o restricciones citadas** | ¿Menciona una regla del sistema o del negocio ("no deberían quedar…", "para poder X necesito Y")? |
| **Apertura** | ¿Deja la puerta abierta ("o si hay otra manera, explíquenme")? |

Si no podés completar **Objetivo / necesidad** con el texto disponible, esa es la primera pregunta para
el cliente.

## 3. Señales de alerta

Revisá si aparece alguna. Cada una que aparezca obliga a confirmar con el cliente antes de implementar:

- **Pide habilitar, deshabilitar o saltear algo** (botón, validación, permiso, bloqueo). Esa
  restricción existe por algo: averiguá por qué antes de quitarla.
- **Cita una regla o una precondición.** "Necesito Y para poder hacer X" casi siempre significa que la
  necesidad es X e Y es un rodeo. Lo correcto suele ser resolver X directamente (p. ej. que el proceso
  X haga Y solo, con sus controles).
- **Es un workaround manual para un caso excepcional** (dato mal cargado, prueba, corrección puntual).
  Preguntá si es un caso aislado (corrección de datos por soporte, sin desarrollo) o recurrente (falta
  un flujo de anulación o corrección).
- **Toca datos con impacto contable, de cobranza o de auditoría** (borrar cuotas, comprobantes,
  movimientos o pagos). Dar una herramienta genérica de borrado suele ser más peligroso que el problema
  original.
- **Pide un dato, campo o reporte** sin decir para qué. Preguntá qué decisión toma con él: puede que ya
  exista o que otra vista lo resuelva mejor.
- **La solución pedida beneficia a un caso pero cambia el comportamiento para todos** los usuarios o
  clientes que comparten el formulario u objeto.
- **El pedido contradice otro proceso del sistema** (lo que habilita ahí, otro formulario lo valida o
  lo supone imposible).
- **Reporta un error, pero puede ser otra interpretación** de un filtro, un dato o una etiqueta (p. ej.
  toma un rango de fechas del documento por una fecha de corte del saldo). Antes de tratarlo como bug,
  constatá qué hace realmente el sistema. Si funciona como fue diseñado, la necesidad suele ser otra
  vista o consulta, no cambiar el comportamiento de la pantalla. Con los datos que adjunte, recalculá
  el valor que esperaba y el que obtuvo para confirmar la hipótesis.
- **Pide información de consulta en una pantalla operativa** (que registra pagos, imputaciones o
  comprobantes). Lo que necesita para consultar o conciliar puede romper lo que la pantalla necesita
  para operar.
- **Pide reutilizar un campo o columna que ya tiene otro significado** ("que en tal columna aparezca
  X"). Antes de aceptarlo, constatá qué carga hoy ese campo en cada caso: pisarlo rompe a quien lo
  usa con el significado actual.
- **Supone una relación 1 a 1 que puede ser 1 a N** (un pago y una factura, un contrato y una cuota,
  un comprobante y un asiento). Buscá en los datos casos con varios relacionados, parciales o netos
  de ajustes. Si existen, una celda o un campo único no alcanza.
- **El adjunto muestra trabajo manual** (filas reordenadas, subtotales, colores, columnas agregadas,
  cálculos al costado). Ese trabajo es la necesidad real; lo pedido es el atajo que imaginan para
  hacerlo. Describí qué están haciendo a mano y diseñá la alternativa para eliminar ese trabajo.
- **El dato pedido puede no existir en el sistema** (p. ej. el usuario lo escribe a mano en un
  concepto u observación). Verificá que haya de dónde sacarlo antes de prometer cualquier
  alternativa.
- **El cliente atribuye el problema a otro ticket** ("tal vez está relacionado con…"). Verificá la
  causa de cada uno por separado: el mismo síntoma ("no sale el proveedor") puede venir de una versión
  desactualizada en un caso y de un diseño que nunca lo mostró en el otro. Copiar la solución del
  otro ticket puede no resolver nada.

## 4. Contrastar con el sistema real

Verificá lo mínimo necesario para no razonar en el aire. No es una exploración completa: eso viene
después.

- ¿Por qué existe hoy la restricción o el comportamiento que el cliente quiere cambiar? (evento, SP o
  permiso que lo bloquea; leé el `AGENTS.md` del formulario si está montado).
- ¿Ya existe una vía para lograr la necesidad sin desarrollo (otro formulario, un permiso, un
  procedimiento de soporte)?
- ¿Dónde vive el proceso que el cliente realmente quiere completar (en el #74944, la baja del
  contrato, no la imputación)?

Respetá la exploración acotada del `CLAUDE.md`: 1 o 2 búsquedas con la mejor hipótesis y, si no
aparece, anotalo como pregunta abierta. Si la base o el VFS no están disponibles, seguí con el
análisis y marcá qué quedó sin verificar.

## 5. Alternativas y veredicto

Armá una tabla de alternativas que incluya siempre:

- **Lo pedido tal cual**, con sus riesgos.
- **Sin desarrollo**: un procedimiento que ya exista o una corrección puntual por soporte, si aplica.
- **Al menos una alternativa orientada a la necesidad**.

Para cada una indicá qué resuelve, qué riesgo tiene y a quién afecta. Después elegí un veredicto:

| Veredicto | Cuándo | Sigue |
|---|---|---|
| **Pedido bien planteado** | La solución pedida es la adecuada para la necesidad y no hay señales de alerta sin resolver | `jkmate-explore` / `jkmate-propose` |
| **Confirmar necesidad** | Hay señales de alerta o la necesidad parece distinta de la solución pedida | Mensaje al cliente; con su respuesta, `jkmate-client-validate` o `jkmate-explore` |
| **Se resuelve sin desarrollo** | Ya existe una vía, o es una corrección puntual de datos | Explicación al cliente o tarea de soporte |
| **Falta información** | No se puede inferir el objetivo | Mensaje al cliente solo con preguntas |

No descartes lo pedido por principio: a veces el cliente tiene razón. El objetivo es elegir con
fundamento, no contradecirlo.

## 6. Mensaje al cliente

Salvo con el veredicto **Pedido bien planteado**, redactá un mensaje corto para el ticket:

- En lenguaje llano y sin jerga (ni tablas, ni SPs, ni eventos, ni IDs de control).
- Arrancá reformulando lo que entendiste de **su necesidad** ("Entendemos que lo que necesitan es poder
  dar de baja un contrato mal cargado sin que queden cuotas pendientes"), no la solución que pidió.
- Explicá en una o dos líneas por qué lo pedido tal cual puede no ser lo mejor, sin tono de corrección.
- Ofrecé la alternativa recomendada y hacé 2 a 4 preguntas cerradas o de opción simple.
- Si hay una solución sin desarrollo, explicala paso a paso.

Mostrale el mensaje al desarrollador. Para publicarlo en el ticket seguí "Acciones sobre tareas y
tickets" de `_shared/tickets-y-tareas.md` (visible para el cliente, `P_ES_INTERNO: false`, con
confirmación explícita y el texto exacto a la vista). Si el MCP no está conectado, queda para que lo
pegue a mano.

## 7. Guardar y derivar

Guardá el análisis en `docs/explorations/<ticket>-<slug>-validacion.md` (sin ticket:
`<slug>-validacion.md`) con esta estructura:

```markdown
# Validación de ticket #<n> — <título>

**Veredicto:** <veredicto>

## Pedido literal
> <cita>

## Descomposición
<tabla del paso 2>

## Señales de alerta
- <señal>: <por qué aplica>

## Verificación en el sistema
<qué se constató y qué quedó sin verificar>

## Alternativas
<tabla del paso 5, con la recomendada marcada>

## Mensaje al cliente
<borrador del paso 6, o "No aplica">

## Pendiente
<qué falta confirmar y quién lo confirma>
```

Cerrá indicando el veredicto y el siguiente skill sugerido según la tabla del paso 5, sin invocarlo.
`jkmate-explore`, `jkmate-client-validate` y `jkmate-propose` leen este archivo si existe. Cuando el
cliente responda, actualizá "Pendiente" y marcá en "Alternativas" la opción confirmada.

## 8. Sugerir mejoras a este skill

Al terminar, revisá si el caso dejó algo que este skill no cubre:

- Una señal de alerta que detectaste pero que no está en el paso 3 (la tuviste que deducir).
- Una señal del paso 3 que te llevó a una conclusión equivocada o que sobró.
- Un paso que faltó, sobró o quedó ambiguo (fuentes, verificación, alternativas, mensaje, guardado).
- Un caso distinto de los ejemplos, que serviría como ejemplo nuevo.

Si encontrás algo, proponelo al final de tu respuesta en una sección corta **"Mejoras sugeridas al
skill"**, con el texto concreto a agregar o cambiar y en qué sección. Si no hay nada, no agregues la
sección. **No edites este `SKILL.md` sin la confirmación explícita del desarrollador.** Si la da,
aplicá el cambio respetando el estilo del archivo: señales en una línea en negrita más su
explicación, y ejemplos breves al final. Si los ejemplos crecen demasiado, proponé reemplazar uno
parecido en vez de sumar otro.

## Ejemplo: ticket #74944

- **Pedido literal**: "habiliten el botón eliminar cuota" (con una captura del botón "Eliminar CP" en
  Imputación y Facturación).
- **Regla citada**: "supuestamente no deberían quedar cuotas pendientes antes de dar de baja un
  contrato".
- **Necesidad**: dar de baja contratos mal cargados o de prueba a los que el proceso automático ya les
  generó cuotas.
- **Señales**: pide habilitar un botón bloqueado, cita una precondición, es un caso excepcional y toca
  datos de cobranza.
- **Error típico**: habilitar "Eliminar CP" en Imputación y Facturación. Eso le da a cualquier usuario
  una herramienta de borrado de cuotas que no queda atada a la baja.
- **Alternativa orientada a la necesidad**: que la baja del contrato, con un motivo como "mal cargado"
  o "prueba", anule las cuotas pendientes sin pagos ni movimientos, o que lo permita con un permiso
  específico.
- **Veredicto**: confirmar la necesidad. Preguntas: frecuencia del caso, motivos de baja que lo
  habilitan, qué hacer si la cuota ya tiene un pago parcial y quién puede hacerlo.

## Ejemplo: ticket #74486

- **Pedido literal**: "el saldo no respeta el filtro de fecha; hay que calcular el saldo a la fecha
  del filtro" (Pagos Pasivos Financieros).
- **Señales**: reporta un error que puede ser otra interpretación ("Fecha desde/hasta" filtra la fecha
  del pasivo, no es un corte de saldo) y pide un dato de consulta en una pantalla que registra pagos.
- **Verificación**: con el mayor que adjuntan, el saldo al 30/06 era 200M y el actual 150M, que es lo
  que muestra la pantalla. El reclamo es correcto en los números, pero la pantalla funciona según su
  propósito.
- **Error típico**: hacer que la grilla muestre el saldo al corte. El pago quedaría sobre un saldo
  histórico y permitiría pagar dos veces.
- **Alternativa orientada a la necesidad**: una consulta de saldos de pasivos a fecha de corte, separada
  del formulario de pago.
- **Veredicto**: confirmar la necesidad.

## Ejemplo: ticket #74814

- **Pedido literal**: "que NRO_COMPROBANTE_ASOCIADO muestre en los pagos la factura que cancelan", en
  el Excel del Informe Control Contable Módulo, "para conciliar Compras contra Contabilidad".
- **Señales**: reutiliza una columna que en los pagos ya trae el comprobante de reversión, supone 1 a 1
  cuando hay pagos netos de NC, el adjunto muestra el emparejamiento manual pago-factura y el saldo
  calculado a mano, y el vínculo pago → factura puede no existir (el número de factura se escribe en el
  concepto).
- **Error típico**: pisar la columna en el SP contable compartido. Se pierde el vínculo de reversión y
  sigue sin cubrir los pagos de varias facturas.
- **Alternativa orientada a la necesidad**: una consulta de conciliación de la cuenta del proveedor por
  comprobante (factura, NC y pagos aplicados, saldo), que totalice igual que la cuenta contable.
- **Veredicto**: confirmar la necesidad. La pregunta clave es si los pagos se aplican a las facturas.
