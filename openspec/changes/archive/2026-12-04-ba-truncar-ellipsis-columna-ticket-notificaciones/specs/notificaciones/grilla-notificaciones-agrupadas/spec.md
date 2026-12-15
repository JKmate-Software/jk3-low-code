## MODIFIED Requirements

### Requirement: Columna "Ticket" muestra el título del ticket
La grilla SHALL tener una columna "Ticket" que muestre el título/asunto del ticket
(`RECLAMOS.TITULO`), no su número. Cuando ese título no entre en el ancho disponible de la celda, la
columna SHALL truncarlo visualmente con ellipsis (`...`) en vez de desbordar la celda o forzar scroll
horizontal en la grilla, y SHALL exponer el título completo vía `title`/tooltip nativo sobre la
celda.

#### Scenario: Ticket con título cargado
- **WHEN** el ticket #456 tiene `TITULO = "Falla en impresora"`
- **THEN** la columna "Ticket" de esa fila muestra "Falla en impresora"

#### Scenario: Ticket con título largo se trunca con ellipsis
- **WHEN** el ticket #789 tiene un `TITULO` que no entra en el ancho disponible de la columna
  "Ticket" (`CONTROL_GRID_170772737_3`, campo `_HTML_TICKET`)
- **THEN** la celda muestra el título cortado visualmente con "..." al final, sin generar scroll
  horizontal en la grilla, y el título completo queda disponible vía `title`/tooltip al pasar el
  mouse sobre la celda
