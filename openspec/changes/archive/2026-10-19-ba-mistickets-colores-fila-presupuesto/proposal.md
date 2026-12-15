**Tarea JKmate:** #6382 -- misTicketsInterno: variantes de color de toda la fila (badges, texto, nro ticket) segun fondo por presupuesto

## Why

En `GRID_MISTICKETS` de `abm/misTicketsInterno`, el fondo de cada fila se pinta según el estado del
presupuesto asociado al ticket (pendiente/aprobado/rechazado/combinado), pero todo el contenido con
color propio (badge de ESTADO, texto de PRIORIDAD, número de ticket, agenda, dots/texto de
PRESUPUESTO, etiquetas "SIN ASIGNAR") sigue usando siempre el mismo color fijo sin importar el fondo
de la fila, lo que pierde contraste y se ve "raro" en varias combinaciones.

## What Changes

- Para cada uno de los 4 fondos de fila ya existentes (crema `#fffdf0` pendiente, naranja `#F39C12`
  combinado, verde suave `#D7FFE5` aprobado, rojo suave `#FFE6E5` rechazado), se define una variante
  de color con buen contraste para: badge de ESTADO, texto de PRIORIDAD, número de ticket
  (`COD_RECLAMO`), texto y dot de AGENDA (incluyendo el dot de pertenencia al usuario actual), dots y
  texto de PRESUPUESTO, y las etiquetas "SIN ASIGNAR" de RESPONSABLE/CLIENTE/TIPO_SISTEMA/
  AGENDA/PRESUPUESTO.
- Se revisan visualmente las columnas sin color explícito (texto por defecto del tema) sobre los 4
  fondos y, si alguna pierde contraste, también recibe una variante.
- Se ubican los helpers globales de plataforma `getEstiloEstado`/`getEstiloPrioridad` para extenderlos
  si es viable, o se resuelven esos dos casos puntuales con un mecanismo local en `armarFilasGrilla`.
- Todos los colores nuevos quedan en hex (`#rrggbb`), documentados en comentario junto al tono del que
  se reusan (mismo criterio que ya aplica `GRID_MISTICKETS_ONPINTARCELDA.js`).
- No cambia la lógica de qué fila se pinta de qué color, ni `FuncionesGrillas.pintarFila` (función de
  plataforma compartida con otros formularios).

## Capabilities

### New Capabilities
- `misTicketsInterno/contraste-fila-presupuesto`: contrato completo de variantes de color por
  elemento de la fila de `GRID_MISTICKETS` (badge ESTADO, texto PRIORIDAD, número de ticket, botón de
  acciones) según cada uno de los 4 fondos de fila por estado de presupuesto, para mantener buen
  contraste en todas las combinaciones.

### Modified Capabilities
- `misTicketsInterno/fila-presupuesto-pendiente`: el requirement "Pintado de fila con presupuesto
  pendiente en la grilla" establece hoy que el pintado de fondo se hace "sin alterar ningún otro
  estilo (texto, otras columnas) de la fila" — ese enunciado deja de valer: ahora el fondo sí
  determina variantes de color en otros elementos de la fila (ver nueva capability y las otras dos
  modificadas).
- `misTicketsInterno/columna-presupuesto`: los colores fijos de los dots/texto de PRESUPUESTO
  (amarillo pendiente, verde aprobado, rojo rechazado, en vista normal y reducida) pasan a tener una
  variante según el fondo de la fila en la que caen, en vez de un único color fijo.
- `misTicketsInterno/listado-agenda-tickets`: el color verde/rojo del texto de AGENDA según
  vencimiento, el dot azul/morado de pertenencia al usuario actual, y el "SIN ASIGNAR" azul por
  defecto de la columna AGENDA pasan a tener una variante según el fondo de la fila.

## Impact

- **Código/formulario afectado** (edición directa de eventos ya existentes, no requiere tools MCP de
  estructura):
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`
    (pintado de fondo de fila — se lee el color ya calculado, no se modifica la lógica de qué color va
    en qué fila)
  - `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` (`armarFilasGrilla`
    ~L615-721 y `armarHtmlPresupuesto` ~L587-613 — acá se resuelven las variantes de color por
    elemento según el fondo de la fila)
- **Tools MCP**: ninguna de estructura (`crear_control`/`modificar_control`/columnas de grilla) — no
  se agregan ni quitan controles ni columnas, es JS de eventos ya existentes. Corresponde sí
  `compilar_y_previsualizar` después de cada tanda de cambios (protocolo obligatorio del repo) y
  revisión visual manual de la grilla (no hay Playwright para contraste de color).
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_TICKETS_ADMIN_PORTAL` ya expone los flags
  (`TIENE_PRESUPUESTO_PENDIENTE/APROBADO/RECHAZADO`) necesarios; no se crea ni modifica ningún SP,
  tabla, vista, trigger ni índice.
- **Dependencias nuevas**: ninguna — no se agrega webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
