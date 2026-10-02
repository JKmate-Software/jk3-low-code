**Ticket JKmate:** #74710 -- FILTRO EN MAPAS MANZANA

## Why

En la vista de detalle de una manzana de `abm/mapaManzanas`, en los 7 jardines "Jardin …" del parque
JARDINES DE PAZ CEIBEÑOS (`COD_ZONA_PARQUE = 1000000001`, manzanas `1000000001`..`1000000007`) el
LEGAJO y el nombre del inhumado de cada parcela se ven cortados por la izquierda (reportado por el
cliente con captura en el ticket #74710). Es una regresión del change archivado
`2026-09-22-rg-mapamanzanas-fondo-blanco-ancho-legajo`: para que el LEGAJO entre, ese change ensancha
el rectángulo de la parcela sobre las vecinas, que en esos jardines están contiguas y lo tapan.
Datos de producción del cliente: parcelas de 120×220 (→ `font-size` 19), legajos de 12 a 20
caracteres (≈145–236 unidades de ancho contra 120 disponibles), `GAP_DERECHA = 0` entre vecinas.

## What Changes

- **BREAKING (comportamiento visual, revierte la decisión del change del 22/09):** el rectángulo
  `class='Parcela'` deja de ensancharse; se dibuja siempre con sus puntos reales. En su lugar, el
  `font-size` del LEGAJO se reduce desde el tope actual hasta que el texto entre en el ancho real de
  la parcela.
- Los textos de LEGAJO y nombre del inhumado pasan a dibujarse por encima de todos los rectángulos
  de parcela, de modo que ninguna parcela tape el texto de otra, independientemente del orden en que
  `datosMapaPacXMan` devuelva las parcelas.
- El nombre del inhumado se ajusta (wrap/reducción de fuente, lógica ya existente) al ancho real de
  la parcela, no a un ancho ensanchado.
- Se mantienen sin cambios: tooltip y doble click de cada parcela, hover amarillo, resaltado de
  `Alerta()`, los tres modos de coloreado y la leyenda.
- **Fuera de alcance:** vista "Todas las Manzanas" (`<svg id='SvgManzana2'>`); el stored procedure
  `PROC_DATOS_MAPA_PARC_X_MAN2` y su orden de salida; cualquier cambio de BD; las 6 parcelas
  `CEC-x-01-001/002` (`COD_PARCELA` 93241700–93241705) de la manzana CEC con coordenadas superpuestas
  ~5 unidades respecto a su vecina (es un tema de carga de datos, a tratar aparte).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `mapa_manzanas/estilo-visual-svg-detalle`: el requisito "Ancho de parcela suficiente para el
  LEGAJO completo" se reemplaza por "Fuente del LEGAJO ajustada al ancho real de la parcela" (el
  rectángulo ya no se ensancha, se reduce la fuente) y se agrega un requisito de textos siempre
  visibles por encima de las parcelas vecinas.

## Impact

- **Código/formulario:** `abm/mapaManzanas` (`JK3-ADA/Forms/1002011517-mapaManzanas`), solo el evento
  ya existente `eventos/1002011517-FORM_SCRIPTS.js`: `DibujarManzana` (armado de
  `plantillaParcela` y regla fija de `fuente` 14/19), `ensancharParcelasParaLegajo` (deja de
  invocarse/se elimina), `ajustarNombresParcela` (vinculación texto↔polígono) y una función nueva de
  ajuste de fuente del LEGAJO. Se edita directamente el `.js`.
- **Tools MCP:** ninguna de estructura (no hay controles, columnas ni eventos nuevos). Solo
  `compilar_y_previsualizar` para validar el formulario tras editar el evento.
- **Base de datos:** sin cambios de esquema ni de datos.
- **Dependencias nuevas a declarar:** ninguna.
- **Testing:** `playwright/specs/mapa-manzanas.spec.js` — se reemplaza el test del 22/09 "el
  rectangulo de cada parcela es igual o mas ancho que su LEGAJO renderizado".
- **Parques afectados:** todos los que usan el mapa (mejora también JARDINES DEL RECUERDO, donde hoy
  el ensanchado es de ~5 unidades por lado y queda disimulado por el borde).
