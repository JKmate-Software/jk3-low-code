## Context

`PROC_GET_CONTROL_TRABAJO(FECHA_DESDE, FECHA_HASTA, PCOD_USUARIO,
COD_NOVEDAD_DIA_REPOSO, PCOD_EMPLEADO)` ya calcula `MINUTOS_TRABAJADOS`,
`MINUTOS_A_TRABAJAR` y `MINUTOS_DIF` por fila, sin aplicar ningún filtro de
incumplimiento -- eso lo hace cada webservice consumidor en su propio SSQL. Dos
webservices ya lo consumen: `DiasNoTrabajadosEmpleados` (1125058, con
`WHERE MINUTOS_TRABAJADOS = 0`) y `ControlTrabajoEmpleados` (1125059, sin filtro). Ver
proposal.md - Why para el problema que esto genera.

## Goals / Non-Goals

**Goals:**
- Elegir dónde aplicar el nuevo filtro de incumplimiento (`MINUTOS_TRABAJADOS <
  MINUTOS_A_TRABAJAR`) entre las dos alternativas disponibles: el SSQL del webservice
  o el cuerpo de `PROC_GET_CONTROL_TRABAJO`.

**Non-Goals:**
- No se rediseña el cálculo de `MINUTOS_TRABAJADOS`/`MINUTOS_A_TRABAJAR` en el
  procedure -- ya es correcto, solo falta filtrar sobre esas columnas.
- No se toca `ControlTrabajoEmpleados` (1125059): seguir sin filtro es el
  comportamiento esperado para ese webservice.

## Decisions

**Aplicar el filtro en el SSQL de `DiasNoTrabajadosEmpleados`, no en
`PROC_GET_CONTROL_TRABAJO`.**

- El procedure es compartido por dos webservices con necesidades de filtrado
  distintas (uno sin filtro, uno con). Filtrar dentro del procedure obligaría a
  agregar un parámetro nuevo (p.ej. `SOLO_INCUMPLIMIENTOS`) solo para que
  `ControlTrabajoEmpleados` lo pase en `NULL`/`false` -- una modificación de firma de
  un SP compartido, con el riesgo de romper cualquier otro consumidor no
  identificado.
- Cambiar únicamente el `WHERE` del SSQL del webservice es un cambio de un solo
  objeto, acotado al único consumidor que necesita este filtro, sin tocar la firma
  del procedure ni requerir script de BD (el SSQL de un webservice se edita con la
  tool MCP `modificar_webservice`, no es DDL).
- Alternativa descartada: agregar el filtro como parámetro de
  `PROC_GET_CONTROL_TRABAJO`. Se descarta por el riesgo de romper la firma de un SP
  compartido para un beneficio equivalente al de la opción elegida.

## Risks / Trade-offs

- [El filtro `MINUTOS_TRABAJADOS < MINUTOS_A_TRABAJAR` queda duplicado como lógica de
  negocio en el SSQL en vez de centralizado en el procedure] → Aceptable: es una
  condición de una sola columna, ya expuesta como columna de salida del procedure: no
  hay lógica de cálculo duplicada, solo un filtro sobre un valor ya calculado.
