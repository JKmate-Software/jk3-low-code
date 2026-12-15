## 1. Relevamiento

- [x] 1.1 Leer `AGENTS.md` del formulario `170421183-misTareas` y confirmar el mecanismo correcto
      para aplicar un estilo visual (`box-shadow`) a `COLLAPSE_FILTROS` (propiedad de estilo propia
      del control, clase CSS, o ajuste vía `modificar_control`) y si el contenedor padre inmediato
      tiene `overflow` que recorte la sombra.

## 2. Implementación

- [x] 2.1 Aplicar `box-shadow: 0 .5rem 1.5rem rgba(0, 0, 0, .25)` (o equivalente visual) a
      `COLLAPSE_FILTROS` usando la tool MCP `modificar_control` (nunca editar `form.json`/`form.html`
      a mano).
- [x] 2.2 Si la sombra queda recortada por falta de margen o por `overflow: hidden` del contenedor
      padre, ajustar el margen del panel y/o el `overflow` del contenedor con `modificar_control`,
      verificando que el posicionamiento anclado a `BTN_FILTROS` y el ancho fijo (350-450px) del panel
      no cambien.
- [x] 2.3 Correr `compilar_y_previsualizar` y, con respuesta `exitoso: true`, releer en frío (no
      confiar en estado previo) el `ID` de `COLLAPSE_FILTROS` en `form.json`/`form.html` para
      confirmar que el estilo quedó aplicado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear el spec `playwright/specs/mistareas.spec.js` (o el existente que cubra
      `filtros-panel-flotante`) agregando una aserción que verifique que `COLLAPSE_FILTROS` tiene el
      `box-shadow` esperado al abrirse, sin afectar las aserciones ya existentes de posicionamiento y
      ancho del panel.

## 4. Verificación manual

- [x] 4.1 Verificación manual (con captura o descripción explícita del desarrollador): abrir el panel
      de filtros en escritorio y en una resolución angosta (mobile/tablet), y con `BTN_FILTROS` cerca
      del borde del viewport, confirmando que la sombra se ve completa, sin cortes ni scroll
      indeseado, y que el contenido del panel (campos de filtro, botones) no se desplaza ni se rompe.
