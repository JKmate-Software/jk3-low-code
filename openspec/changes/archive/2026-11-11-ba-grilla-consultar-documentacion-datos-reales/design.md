## Context

`GRID_PRIORIDAD_DOC_PROC` (vista "Prioridad por tickets") ya tiene datos reales vía
`PROC_GET_PROCESOS_DASHD`, pero ese procedure hace `INNER JOIN` contra `RECLAMOS` filtrando a
`R.FECHA_HORA >= DATEADD(-30 DAY TO CURRENT_DATE)` — solo devuelve procesos que tuvieron al menos un
ticket en los últimos 30 días. La vista "Consultar documentación" es, por diseño (ver
`mock-vista-consultar-documentacion` -- stat cards sobre "TOTAL_PROCESOS_CON_ARTICULO"), una vista de
catálogo: el usuario debe poder ver el estado de documentación de cualquier proceso del sistema, tenga
o no tickets recientes. Ver proposal.md - Why / What Changes.

## Goals / Non-Goals

**Goals:**
- Listar TODOS los procesos de `PROCESOS_SISTEMAS` en `GRID_CONSULTAR_DOC_PROC`, con su módulo,
  estado de documentación y última actualización real.
- Reusar exactamente los mismos criterios de cálculo de `MODULO`, `GUIA_USUARIO`, `GUIA_TECNICA` y
  `VIDEO` que ya usa `PROC_GET_PROCESOS_DASHD`, para que ambas grillas sean consistentes entre sí.

**Non-Goals:**
- No modificar `PROC_GET_PROCESOS_DASHD` ni `GRID_PRIORIDAD_DOC_PROC`.
- No agregar paginado server-side ni filtrado por servidor (el `SELECT_FILTRO_DOC_PROC` y la
  búsqueda ya son client-side sobre el dataset completo, igual que en la grilla hermana).
- No calcular prioridad para esta vista (no tiene esa columna).

## Decisions

### Procedure nuevo en vez de extender PROC_GET_PROCESOS_DASHD
Se evaluó extender `PROC_GET_PROCESOS_DASHD` agregando `ULTIMA_ACTUALIZACION` de forma aditiva y
reusarlo también para esta grilla, pero se descarta: ese procedure filtra con `INNER JOIN RECLAMOS`
sobre los últimos 30 días, así que un proceso sin tickets recientes simplemente no aparece en su
resultado. Reusarlo dejaría fuera de "Consultar documentación" a los procesos justamente menos
consultados/con menos tickets, que es el caso de uso principal de una vista de catálogo. Se crea un
procedure nuevo, `PROC_GET_DOC_PROCESOS_DASHD` (prefijo `PROC_GET_` por ser consulta simple, 27
caracteres, dentro del límite de 31 de Firebird 3 — ver `firebird-conventions`), que recorre
`PROCESOS_SISTEMAS` completo con `LEFT JOIN RECLAMOS` para el conteo de tickets.

El script queda en `db-scripts/dashboardDocumentacionProcesos/pendientes/` (ver proposal.md -
Impact), redactado ya con el contrato `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` por ser un
SP invocado directamente por la app (`WebserviceJKMT.Ejecutar`), pendiente de confirmación del
desarrollador antes de ejecutarse.

### Cálculo de ULTIMA_ACTUALIZACION
`MAX(V.FECHA_PUBLICACION)` sobre `ARTICULOS_HELPDESK_VERSIONES V` con `V.ESTADO = 'Publicado'`,
unido a `ARTICULOS_HELPDESK A` por `COD_PROCESO_SISTEMA` (sin filtrar por `AUDIENCIA`, a diferencia de
`GUIA_USUARIO`/`GUIA_TECNICA` que sí filtran por audiencia — "última actualización" es sobre
cualquier documentación del proceso, no una guía puntual). `NULL` si no hay ninguna versión publicada
— el evento `ONPINTARCELDA` lo traduce a "-" en pantalla, mismo patrón que ya usa el mock
(`ULTIMA_ACTUALIZACION: '-'`).

### Tendencia y delta de tickets (agregado durante la implementación)
El procedure también calcula `TENDENCIA` (`'SUBE'`/`'BAJA'`/`'IGUAL'`) y `DELTA_TICKETS_30D`, con el
mismo criterio que `PROC_GET_PROCESOS_DASHD` (comparar `TICKETS_30D` contra el conteo de `RECLAMOS`
de los 30 días inmediatamente anteriores). No estaba en el alcance original de `tasks.md` 1.1, pero
el desarrollador pidió explícitamente que "Tickets 30 d" mantuviera el mismo estilo visual (ícono +
delta + mismos colores) que ya tiene `GRID_PRIORIDAD_DOC_PROC`, para consistencia entre ambas
grillas del dashboard.

### Reuso de criterios de MODULO/GUIA_USUARIO/GUIA_TECNICA/VIDEO
Mismo `CASE` de columnas booleanas `MODULO_*` de `PROCESOS_SISTEMAS`, y misma lógica de
`EXISTS`/`ESTADO = 'Publicado'` sobre `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` que ya usa
`PROC_GET_PROCESOS_DASHD`, copiada al nuevo procedure (no hay forma de compartir ese `CASE` entre dos
SPs sin crear una función/SP privado adicional solo para esto -- no se justifica el nivel extra de
indirección para 2 consumidores).

### Columna "Módulos" y reorden, vía tools MCP
`agregar_columna_grilla` para la columna nueva (`CAMPO: MODULO`, `TITULO: Módulos`) y
`modificar_columna_grilla` sobre cada columna existente de `GRID_CONSULTAR_DOC_PROC` para fijar
`ORDEN`/`POSICION` al valor final: NRO(1), Proceso(2), Módulos(3), Tickets 30 d(4), Guía usuario(5),
Guía técnica(6), Video(7), Última actualización(8) — replicando exactamente el `POSICION` de
`GRID_PRIORIDAD_DOC_PROC` salvo la columna 8.

## Risks / Trade-offs

- [Riesgo] El nuevo procedure duplica el `CASE` de `MODULO` y la lógica de `GUIA_USUARIO`/
  `GUIA_TECNICA`/`VIDEO` de `PROC_GET_PROCESOS_DASHD` → si se corrige un bug en uno, hay que
  replicarlo en el otro. **Mitigación**: dejar un comentario cruzado en ambos SPs (igual al patrón ya
  usado en el JS, ej. comentarios "ver también PROC_GET_PROCESOS_DASHD") para que quien edite uno
  recuerde revisar el otro.
- [Riesgo] Al listar TODOS los procesos (sin el filtro de `RECLAMOS` de 30 días), el dataset de
  `GRID_CONSULTAR_DOC_PROC` puede ser sensiblemente más grande que el de `GRID_PRIORIDAD_DOC_PROC` →
  posible impacto de performance en el `LEFT JOIN` contra `RECLAMOS`. **Mitigación**: es paginado
  client-side igual que la otra grilla (`grilla-paginado-integrado`), y `PROCESOS_SISTEMAS` es una
  tabla de catálogo (decenas de filas, no miles) — no se considera necesario paginado server-side en
  esta tarea.
