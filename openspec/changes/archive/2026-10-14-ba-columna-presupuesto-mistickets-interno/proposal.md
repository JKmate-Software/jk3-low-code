**Tarea JKmate:** #6328 -- Columna PRESUPUESTO (aprobado/pendiente/rechazado) en misTicketsInterno

## Why

Un ticket de `abm/misTicketsInterno` puede tener varios presupuestos simultáneos en distintos
estados (pendiente, aprobado, rechazado), pero hoy la grilla solo expone el estado "pendiente" de
forma implícita (pintando la fila de color crema). No hay ninguna columna que muestre de un vistazo
qué combinación de estados tiene cada ticket, y el pintado de fila tampoco distingue los casos
donde el único presupuesto es aprobado o rechazado (debería ser informativo igual, sin necesidad de
abrir el detalle del ticket).

## What Changes

- `PROC_GET_TICKETS_ADMIN_PORTAL` agrega el campo `TIENE_PRESUPUESTO_RECHAZADO` (mismo criterio de
  cálculo que los flags existentes `TIENE_PRESUPUESTO_PENDIENTE`/`TIENE_PRESUPUESTO_APROBADO`, pero
  para presupuestos en estado rechazado/cancelado).
- Columna nueva `PRESUPUESTO` en `GRID_MISTICKETS` de `abm/misTicketsInterno`, ubicada entre
  `ULTIMA AGENDA` y `ACTUALIZADO` (que pasa a ser la última columna de la grilla):
  - Vista reducida (`chk_modo_reducido` tildado): hasta 3 dots de color (amarillo=pendiente,
    verde=aprobado, rojo=rechazado), solo los que apliquen al ticket, cada uno con tooltip.
  - Vista normal: texto apilado ("Pendiente"/"Aprobado"/"Rechazado"), mismos colores, solo los
    estados presentes.
- **BREAKING (comportamiento observable)**: se extiende la lógica de pintado de fila de
  `GRID_MISTICKETS_ONPINTARCELDA` (hoy solo pinta crema si hay presupuesto pendiente). Nueva
  prioridad, evaluada por ticket:
  1. Al menos un pendiente → crema `#fffdf0` (sin cambios, máxima prioridad).
  2. Sin pendientes, con aprobado y rechazado combinados → naranja.
  3. Sin pendientes, solo aprobado → verde.
  4. Sin pendientes, solo rechazado → rojo.
  5. Sin ningún presupuesto → sin pintado especial (comportamiento actual).

## Capabilities

### New Capabilities
- `misTicketsInterno/columna-presupuesto`: columna nueva `PRESUPUESTO` en `GRID_MISTICKETS` que
  resume, por ticket, qué combinación de estados de presupuesto (pendiente/aprobado/rechazado)
  tiene asociados, con representación distinta en vista reducida (dots) y vista normal (texto
  apilado), y su ubicación en el orden de columnas.

### Modified Capabilities
- `misTicketsInterno/fila-presupuesto-pendiente`: agrega el indicador `TIENE_PRESUPUESTO_RECHAZADO`
  a `PROC_GET_TICKETS_ADMIN_PORTAL` y reemplaza la regla de pintado de fila (antes: solo crema si
  pendiente) por una prioridad de 5 niveles que contempla también aprobado, rechazado y la
  combinación aprobado+rechazado (naranja).

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`
    (editar directo, evento ya existente) — nueva lógica de prioridad de colores.
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` — bloque que arma
    `resultados` antes de `FuncionesGrillas.llenarGrillaConPost` (ver
    `misTicketsInterno/vista-reducida-grilla`), para calcular el contenido de la celda `PRESUPUESTO`
    en ambas vistas (reducida/normal).
  - Grilla `GRID_MISTICKETS` (`CONTROL_GRID_17042216`): columna nueva `PRESUPUESTO` vía tool MCP
    `agregar_columna_grilla`/`modificar_columna_grilla`, reordenando columnas vía
    `mover_columna_grilla` para que `ACTUALIZADO` (`CONTROL_GRID_17042216_6`) quede última, después
    de `ULTIMA AGENDA` (`CONTROL_GRID_17042216_12`) y de la columna nueva.
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla`, `mover_columna_grilla`,
  `compilar_y_previsualizar` (protocolo obligatorio tras los cambios de estructura).
- **Cambios de BD**: `ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` para agregar
  `TIENE_PRESUPUESTO_RECHAZADO` como columna de salida -- script a
  `db-scripts/misTicketsInterno/pendientes/` (ver `design.md` y `tasks.md`), sin ejecutar DDL
  directo contra la base.
- **Dependencias nuevas**: ninguna -- `PROC_GET_TICKETS_ADMIN_PORTAL` ya está linkeado como
  webservice del formulario (`dependencias/dependencias.json`), solo se le agrega una columna de
  salida.
- **Otros consumidores de `PROC_GET_TICKETS_ADMIN_PORTAL`** (vía `JKMT_DONDE_SE_USA`, evidencia de
  texto, no dependencia estructural garantizada) -- todos en riesgo **BAJO**, porque el único
  cambio de contrato es agregar una columna de salida (`TIENE_PRESUPUESTO_RECHAZADO`), sin tocar
  parámetros ni columnas ya devueltas:
  - `abm/dashboardTicketsCliente` (`FORM_SCRIPTS`)
  - `abm/dashboardTicketsInterno` (`FORM_SCRIPTS`)
  - `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`)
  - `abm/pruebaAdjuntos` (`FORM_SCRIPTS`)
