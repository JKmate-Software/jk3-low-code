**Tarea JKmate:** #6053 -- Habilitar filtros Todos/Pendientes/Completados en misManuales

## Why

En el formulario `misManuales` (1125813953) los filtros "Todos", "Pendientes" y "Completados" ya
están dibujados (`armarHtmlFiltros`, `eventos/1125813953-FORM_SCRIPTS.js:261`) pero son `<span>`
puramente decorativos: no filtran el listado de manuales ni cambian su propio estado visual al
hacer click. El usuario no tiene forma de ver solo lo que le falta completar.

## What Changes

- Agregar un handler de click delegado sobre los tres filtros (`.mm-filtro`) que:
  - Filtre las tarjetas de manual (`.mm-manual-card`) mostrando solo las que correspondan al estado
    elegido (Todos / Pendientes / Completados).
  - Mueva la clase `mm-filtro-activo` al filtro clickeado y se la quite a los otros dos.
- Mantener los contadores de "Pendientes ([N])" / "Completados ([N])" ya calculados por el `tally`
  existente sin recalcularlos al filtrar (el filtrado es solo de visibilidad, no de datos).

## Capabilities

### New Capabilities

- `mis_manuales/filtro-listado-manuales`: filtrado del listado de manuales por estado
  (Todos/Pendientes/Completados) mediante los controles de filtro existentes.

### Modified Capabilities

(ninguna -- no hay spec previa archivada para el comportamiento de estos filtros; hoy es
puramente decorativo y sin requisitos de negocio documentados)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813953-misManuales/eventos/1125813953-FORM_SCRIPTS.js`
  -- función `armarHtmlFiltros` (línea 261, agregar `data-estado` a cada `<span>` para poder
  identificarlos al filtrar) y `cargarMisManuales` (línea 72, agregar el binding delegado de click
  siguiendo el mismo patrón que `click.mmColapsar`/`click.mmAbrirAyuda` ya usados ahí). También
  `armarHtmlManual` (línea 273) para exponer el estado (pendiente/completado) de cada tarjeta como
  atributo `data-*` filtrable.
- **Tools MCP para el cambio estructural**: ninguna -- el cambio es únicamente código JS dentro de un
  evento ya existente (`eventos/1125813953-FORM_SCRIPTS.js`), que se edita directo según
  `CLAUDE.md`. No se crean/modifican controles, columnas de grilla ni otros objetos vía MCP.
- **Cambios de BD**: sin cambios de esquema -- no se toca ningún stored procedure ni tabla; el
  filtrado es puramente de presentación sobre datos ya traídos por `PROC_GET_MANUALES_USUARIO`.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
