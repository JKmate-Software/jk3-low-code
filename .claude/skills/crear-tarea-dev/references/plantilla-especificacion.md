# Plantilla: tarea de especificación (analista)

Para quien va a **definir qué hay que hacer**, no a hacerlo: redactar la especificación, armar el
change de OpenSpec, validar el alcance con el cliente o cotizar. El entregable es un documento que
después permite crear la tarea de desarrollo.

- **Verificar objetos JK3**: sí, los que se citen como punto de partida (formulario de referencia,
  SPs existentes). No hace falta verificar objetos que todavía no existen: van como "a definir".
- **Tipo de asignación sugerido**: 2 (Análisis I+D).
- **Mínimo obligatorio**: Resumen, Entregable y Criterio de cierre.
- No escribir la especificación dentro de la tarea: la tarea dice qué hay que especificar y qué
  falta decidir. Si ya hay una propuesta de solución (p. ej. la que se le mandó al cliente), contarla
  en Contexto como punto de partida, no como decisión tomada.

## Estructura

```markdown
## Resumen
[Qué hay que especificar y para qué, en 2-3 líneas. Aclarar que la tarea no incluye implementar.]

## Contexto
[El pedido del cliente, qué se sabe hoy del comportamiento actual, qué se le propuso o respondió
al cliente y en qué estado está esa conversación.]

## Qué hay que definir
- [Cada punto que la especificación tiene que resolver: pantalla, filtros, columnas, regla de
  cálculo, SP/webservice nuevo, permisos, etc.]

## Decisiones abiertas
1. [Preguntas pendientes, con quién hay que cerrarlas (cliente, desarrollador, otro) y si ya se
   hicieron (p. ej. "preguntado en el ticket el 08/10, sin respuesta").]

## Fuera de alcance
- [Implementación, cambios en otros formularios, etc.]

## Entregable
- [Qué documento tiene que quedar: change de OpenSpec (jkmate-propose), validación para el cliente
  (jkmate-client-validate), cotización (jkmate-client-quote), análisis del ticket
  (jkmate-ticket-validate). Si lleva SQL, dónde queda: db-scripts/<formulario>/pendientes/.]

## Criterio de cierre
- [Cuándo está terminada: p. ej. "la especificación está aprobada para pasar a desarrollo", "las
  decisiones abiertas quedaron respondidas o marcadas como supuestos", "la regla de cálculo está
  verificada contra el caso real del ticket".]

## Puntos de partida
- [Objetos JK3 existentes verificados que sirven de referencia, análisis previos en
  docs/explorations/, changes relacionados.]

## Referencias
- Ticket asociado: #[nro] (si aplica)
```
