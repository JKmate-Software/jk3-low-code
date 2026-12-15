**Tarea JKmate:** #7024 -- Corregir superposición de cards de recaudación en tablet - funeraria_calendario_cierre

# Proposal

## Why

Un usuario de FUTURO S.A. que usa `abm/funeraria_calendario_cierre` desde una tablet ve el recuadro
"RECAUDACIÓN TOTAL DEL MES" tapado por "RECAUDACIÓN DEL DÍA": solo asoma el borde y el título
cortado, así que no puede leer el importe del mes. Cuando los recuadros se apilan (pantallas por
debajo de `md`), el contenedor del recuadro verde no toma el alto de su contenido y el siguiente
recuadro se dibuja encima.

## What Changes

- Los tres recuadros de recaudación (HTMLBOX `11258235` `recaudacionTotalMes`, `11258236`
  `recaudacionDia`, `11258265` `pendienteCobroBox`) se ven completos y separados en tablet (vertical y
  horizontal) y en celular. En escritorio siguen en una fila de 3.
- Se corrige el markup estático del `TEXTO` de los recuadros clickeables (`recaudacionTotalMes` y
  `pendienteCobroBox`, que hoy envuelven la tarjeta en un `<button>`) para que su contenedor tome el
  alto real de la tarjeta. Se mantienen los `id` (`recaudacionTotalMesBtn`, `pendienteCobroBtn`) que
  usan los binds de click existentes.
- Los clicks que abren `modalDetalleRecaudMes` y la modal de pendientes no cambian.
- Sin cambios en importes, webservices ni modales.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `funeraria_calendario_cierre/recaudacion-servicios-sepelio`: se agrega el requisito de que los 3
  indicadores se vean completos y sin superponerse en cualquier ancho de pantalla.
- `funeraria_calendario_cierre/detalle-recaudacion-mes`: el requisito del click deja de fijar que el
  recuadro sea un `<button>`; exige un elemento clickeable con `id="recaudacionTotalMesBtn"`.
- `funeraria_calendario_cierre/detalle-pendiente-cobro`: idem con `id="pendienteCobroBtn"`.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813940-funeraria_calendario_cierre/`
  (`abm/funeraria_calendario_cierre`), controles HTMLBOX `11258235`, `11258265` (y `11258236` solo si
  el diagnóstico lo pide). Eventos que dependen de los `id`: `FORM_ONLOAD` (binds jQuery de
  `#pendienteCobroBtn` y `#recaudacionTotalMesBtn`, por `id`; solo se actualizan sus comentarios, que
  nombran el `<button>`) y `FORM_SCRIPTS` (`pintarRecaudacionServSep`, que solo escribe
  `#recaudacionTotalMesValor`, `#recaudacionDiaValor` y `#pendienteCobroValor`; no se toca).
- **Tools MCP**: `modificar_control` (propiedad `TEXTO` y, si hiciera falta, `RESPONSIVE`) +
  `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema. Sin scripts en `db-scripts/`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
