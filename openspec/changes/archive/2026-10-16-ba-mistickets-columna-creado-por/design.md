## Context

Ver `proposal.md` - Why. La grilla de la vista cliente de `170421172-misTickets` se llena vía un
webservice `DATASET_SQL` que ejecuta `PROC_GET_TICKETS_CLIENTE_PORTAL`; hoy ese procedure no
expone `RECLAMOS.CONTACTO` en su `RETURNS`.

## Goals / Non-Goals

**Goals:**
- Agregar el contacto creador del ticket al contrato de salida de
  `PROC_GET_TICKETS_CLIENTE_PORTAL` y mostrarlo en la grilla, sin romper el resto de columnas.

**Non-Goals:**
- No se toca la vista interna (`dashboardTicketsInterno`/`detalleTicketInterno`).
- No se agrega filtro ni edición sobre esta columna, solo lectura.
- No se cambia el contrato `RESULTADO`/`MENSAJE_ERROR` del procedure: al ser un SP de tipo
  consulta/listado (`PROC_GET_...`) invocado desde un webservice `DATASET_SQL`, no sigue ese
  contrato de acción -- se mantiene como está.

## Decisions

- **Nombre de la columna nueva en el `RETURNS`:** `CONTACTO` (ya es el nombre de la columna en
  `RECLAMOS`, cumple `UPPER_SNAKE_CASE` y el límite de 31 caracteres). Se descarta un nombre más
  largo tipo `CONTACTO_CREADOR_TICKET` por no aportar claridad adicional sobre `RECLAMOS.CONTACTO`
  y por mantener consistencia con el nombre de columna de origen.
- **Cómo se agrega:** `ALTER PROCEDURE PROC_GET_TICKETS_CLIENTE_PORTAL` agregando `CONTACTO
  VARCHAR(...)` (mismo tipo/longitud que `RECLAMOS.CONTACTO`) al final del `RETURNS`, y
  seleccionando ese campo desde `RECLAMOS` en el cuerpo del SP -- sin tocar los campos ya
  existentes ni su orden relativo entre sí (se agrega al final para no romper ningún consumidor
  posicional).
- **Mapeo en el webservice/grilla:** agregar la columna de salida al webservice `DATASET_SQL`
  (tool MCP `agregar_columna_salida_browser` o la equivalente para este tipo de webservice) y una
  columna de grilla nueva en el formulario (`agregar_columna_grilla`) con título "Responsable",
  solo lectura (sin handler de edición ni `onBefore*Update`).
- **Alcance del `ALTER PROCEDURE`:** sigue el flujo de scripts pendientes del repo (ver
  `CLAUDE.md` - Seguridad de datos): el script se escribe en
  `db-scripts/misTickets/pendientes/<nombre>.sql`, nunca se ejecuta directo.

## Risks / Trade-offs

- [Riesgo] `JKMT_DONDE_SE_USA('PROC_GET_TICKETS_CLIENTE_PORTAL', NULL, NULL, NULL)` puede
  encontrar otros consumidores del mismo procedure además de `misTickets` → Mitigación: correr esa
  consulta antes de aplicar el script y, si aparece algún consumidor adicional, agregarlo al
  `Impact` de `proposal.md` con su riesgo (ver tabla de riesgos de `jkmate-propose`) antes de
  tocar el `RETURNS`.
- [Riesgo] Agregar una columna al final del `RETURNS` de un SP es de riesgo BAJO según la
  convención del repo, pero si algún consumidor lee el resultado por posición en vez de por
  nombre de columna, podría romperse igual → Mitigación: verificar en los consumidores
  encontrados por `JKMT_DONDE_SE_USA` si acceden por nombre o por índice antes de dar el cambio
  por seguro.
