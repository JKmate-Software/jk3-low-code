## Context

`PROC_GET_TICKETS_ADMIN_PORTAL` ya resuelve, para cada ticket, las columnas `AGENDA_EVENTO` /
`AGENDA_FECHA` / `AGENDA_COD_USUARIO` tomando la ÚLTIMA agenda (`FIRST 1` sobre `EVENTOS` ordenado
por fecha descendente, vía `EVENTOS.COD_AGENDA -> AGENDA_EVENTOS.COD_USUARIO`) — ver
`ba-agenda-mis-tickets-interno`. Este filtro nuevo necesita el criterio opuesto: "¿existe alguna
agenda del ticket asignada a este desarrollador?", sin importar si es la última o una histórica. Ver
`proposal.md` para el detalle completo del pedido.

## Goals / Non-Goals

**Goals:**
- Filtrar por CUALQUIER agenda del ticket asignada a un desarrollador, vía `EXISTS`, sin tocar el
  criterio `FIRST 1` ya usado para `AGENDA_EVENTO`/`AGENDA_FECHA`/el resaltado.
- Un parámetro de entrada opcional nuevo, con default que no cambia el comportamiento actual para
  los 4 consumidores que no lo usan.

**Non-Goals:**
- No se reutiliza ni se modifica la subquery `FIRST 1` existente — son dos necesidades de negocio
  distintas (última agenda vs. cualquier agenda) y mezclarlas complicaría ambas.
- No se permite selección múltiple de desarrolladores (un solo `P_AGENDADO_A`, igual que el resto de
  los filtros del formulario).

## Decisions

- **Nuevo parámetro `P_AGENDADO_A INTEGER` (default `NULL`)** en `PROC_GET_TICKETS_ADMIN_PORTAL`,
  aplicado en el `WHERE` como:
  ```sql
  AND (
    :P_AGENDADO_A IS NULL
    OR EXISTS (
      SELECT 1 FROM EVENTOS E
      JOIN AGENDA_EVENTOS AE ON AE.COD_AGENDA = E.COD_AGENDA
      WHERE E.EVENTO = R.COD_RECLAMO
        AND AE.COD_USUARIO = :P_AGENDADO_A
    )
  )
  ```
  Alternativa descartada: extender el `FIRST 1` existente para que además exponga "tiene alguna
  agenda de X" — se descarta porque cambiaría la semántica de columnas ya usadas por 4 consumidores
  externos para mostrar la ÚLTIMA agenda, y porque un ticket puede calzar con el filtro por una
  agenda que NO es la última (el `FIRST 1` no la vería).
- **Control nuevo con el mismo patrón que `select-responsable`** (SELECT AJAX tipo 17,
  `PROC_GET_USUARIOS_CREAR`, `COD_USUARIO`/`NOMBRE`) en vez de un control distinto — reutiliza un
  patrón ya validado en el mismo formulario y no requiere un nuevo procedure de catálogo.
- **Parámetro opcional con default `NULL`** en vez de exigirlo siempre — preserva el contrato actual
  para los 4 consumidores que no lo pasan (todos invocan por nombre vía `WebserviceJKMT.Ejecutar`,
  no posicional, así que agregar un parámetro con default no los rompe).

## Risks / Trade-offs

- **Riesgo ALTO declarado en proposal.md** por la regla de este repo (agregar parámetro de entrada),
  aunque el default preserve el comportamiento actual → Mitigación: verificar en tasks.md que ningún
  consumidor pase parámetros posicionalmente antes de aplicar el script de BD.
- **Costo de un `EXISTS` adicional por fila** sobre `EVENTOS`/`AGENDA_EVENTOS` cuando el filtro está
  activo → Mitigación: el filtro es opcional (solo se evalúa el `EXISTS` cuando `P_AGENDADO_A` no es
  `NULL`, gracias al `OR` de cortocircuito), y ambas tablas ya se consultan en el mismo procedure
  para `AGENDA_EVENTO`/`AGENDA_FECHA`, por lo que ya deberían tener los índices necesarios
  (`EVENTOS.EVENTO`, `AGENDA_EVENTOS.COD_AGENDA`) — no se espera necesidad de índices nuevos, pero se
  confirma con `get_indices` durante el apply.
