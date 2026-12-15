**Tarea JKmate:** #6685 -- Limpiar estilos de .card-bandeja-trabajo y corregir hueco en grid de Mis Pendientes

## Why

En el formulario `misTicketsInterno`, la clase `.card-bandeja-trabajo` arrastra un `border`
transparente y una `transition` que no cumplen ninguna función visual (no hay cambio de color de
borde/fondo que dependa de ellos) y conviene retirarlos. Además, en la vista "Mis Pendientes" las
cards se acomodan en un grid/flex de columnas fijas que no se reacomoda cuando la cantidad no
completa una fila entera (ej. 5 cards), dejando un hueco vacío del tamaño de una card de más en vez
de que las existentes ocupen el 100% del ancho disponible.

## What Changes

- Simplificar la clase CSS `.card-bandeja-trabajo` dejando únicamente `cursor: pointer;` (se quita
  `border: 2px solid transparent;` y `transition: border-color .15s ease, background-color .15s`).
- Corregir el layout de la grilla de cards en la vista "Mis Pendientes" para que, cuando la cantidad
  de cards no complete una fila entera, las cards existentes ocupen el 100% del ancho disponible sin
  dejar hueco vacío al final de la fila.

## Capabilities

### New Capabilities

- `misTicketsInterno/grid-mis-pendientes-ancho-completo`: en la vista "Mis Pendientes", la grilla de
  cards debe ocupar el 100% del ancho disponible aunque la cantidad de cards no complete una fila
  entera (ninguna columna "fantasma" vacía).

### Modified Capabilities

(ninguna — el ajuste de `.card-bandeja-trabajo` es limpieza de CSS sin efecto visual observable, no
introduce ni modifica un requirement de comportamiento)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno/`:
  - `eventos/170421179-FORM_SCRIPTS.js`: regla `.card-bandeja-trabajo` inyectada vía
    `$('<style id="estilo-bandejas-trabajo">' ...)` (líneas ~157-164) — quitar `border` y
    `transition`, dejar solo `cursor:pointer`.
  - Contenedor `#contenedor-mis-pendientes` (HTMLBOX, control `CONTROL_FORM_170772612` /
    `COD_PROCESO_SISTEMA_CONTROL=170772612` en `form.html`), hoy con clases Bootstrap
    `row g-3 py-2 row-cols-1 row-cols-sm-2 row-cols-md-3 row-cols-xl-6` — columnas fijas que dejan
    hueco cuando la cantidad de cards (siempre 5, ver `renderizarCardsMisPendientes` en el mismo JS)
    no completa la fila en el breakpoint vigente.
  - **Es un evento JS ya existente** → el ajuste de `eventos/170421179-FORM_SCRIPTS.js` se edita
    directo (sin tool MCP de creación de evento), pero el layout/clases del HTMLBOX
    `CONTROL_FORM_170772612` se ajusta vía `modificar_control` si el fix requiere cambiar las clases
    `RESPONSIVE`/`row-cols-*` del control en vez de (o además de) lógica JS. En ambos casos, cerrar
    con `compilar_y_previsualizar` antes de dar el cambio por terminado (aplica igual a la edición de
    un evento ya existente).
- **Cambios de BD**: sin cambios de esquema (es un ajuste puramente de estilos/layout, no toca
  tablas, procedures, vistas, triggers ni índices).
- **Dependencias nuevas**: ninguna — no se agrega ni cambia ningún webservice/browser/reporte.
