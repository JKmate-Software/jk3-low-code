# Validaciones de cliente

Esta carpeta guarda documentos **para enviarle al cliente**, pensados para confirmar el alcance
exacto de un pedido antes de comprometerse a un change de OpenSpec.

## Cuándo se usa

Después de explorar un pedido (típicamente con `/openspec-explore` o `jkmate-explore`) y antes de
`openspec-propose`: cuando el pedido del cliente es ambiguo, toca un dato sensible, o el
comportamiento actual del sistema puede no coincidir con lo que el cliente imagina, conviene
mandarle un documento corto en lenguaje llano para que confirme (o corrija) el alcance antes de
empezar a especificar y desarrollar.

## Qué NO es esta carpeta

- No es para notas de exploración internas/técnicas (eso va en `docs/explorations/`, con IDs de
  control, webservices, nombres de eventos, etc.).
- No reemplaza los artefactos de OpenSpec (`proposal.md`, `specs/`, `tasks.md`) — es un paso previo,
  informal, para alinear expectativas con el cliente.

## Cómo nombrar los archivos

`<formulario-o-tema>-<breve-descripcion>.md`, todo en minúsculas y guiones. Si el pedido vino de un
ticket de soporte JKmate, anteponer el número: `<ticket>-<formulario>-<descripcion>.md`.

## Plantilla

Usar [`plantilla.md`](plantilla.md) como base para que todos los documentos de esta carpeta tengan
el mismo formato.
