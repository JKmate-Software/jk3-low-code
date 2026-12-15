## 1. Scroll contenido en `#modal-etiquetas`

- [x] 1.1 Con `modificar_control`, agregar `overflow: hidden` al `.modal-body` de `#modal-etiquetas`
      y verificar el cambio releyendo el `ID` del control en `form.json` tras compilar.
- [x] 1.2 Con `modificar_control`, agregar `max-height: 50vh` y `overflow-y: auto` a
      `#CONTENEDOR_ETIQUETAS` y verificar el cambio releyendo el `ID` del control en `form.json` tras
      compilar.

## 2. Buscador client-side de etiquetas

- [x] 2.1 Con `crear_control`, agregar un input de texto con el mismo estilo de los demás buscadores
      del sistema (ícono de lupa de fondo), ubicado debajo de la línea separadora existente y arriba
      de `#CONTENEDOR_ETIQUETAS`, y verificar su posición releyendo el `ID` del control en
      `form.html` tras compilar.
- [x] 2.2 Con `crear_evento_control` (evento de tecleo/`keyup` sobre el nuevo input), implementar el
      filtrado client-side: ocultar con jQuery las etiquetas de `#CONTENEDOR_ETIQUETAS` cuyo nombre
      no coincide (case-insensitive) con el texto tipeado, sin invocar ningún webservice.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` tras la tanda de cambios de las secciones 1 y 2 y
      confirmar `exitoso: true`.
- [x] 3.2 Releer en frío (buscando el `ID` puntual, no listando el árbol completo) `#modal-etiquetas`,
      `.modal-body`, `#CONTENEDOR_ETIQUETAS` y el nuevo input en `form.json`/`form.html` para
      confirmar que los estilos y el control nuevo quedaron persistidos.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/misTareas.spec.js` (o crearlo si no existe) agregando casos
      para: (a) el scroll del listado de etiquetas queda contenido en `#CONTENEDOR_ETIQUETAS` sin
      que `#modal-etiquetas` crezca, y (b) tipear en el nuevo buscador oculta las etiquetas que no
      coinciden con el texto. Verificar con `npx playwright test misTareas` (fuera de
      `playwright/`, sin `npm install` dentro de esa carpeta).

## 5. Verificación manual

- [x] 5.1 Con el desarrollador: abrir `#modal-etiquetas` con un usuario que tenga muchas etiquetas
      cargadas, confirmar que el scroll queda contenido en `#CONTENEDOR_ETIQUETAS` (no crece el
      modal) y que tipear en el buscador filtra el listado en tiempo real — confirmación con captura
      o, si no es posible, descripción explícita de lo visto.
