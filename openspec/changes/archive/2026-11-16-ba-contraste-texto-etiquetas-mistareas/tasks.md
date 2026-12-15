## 1. Ajuste del algoritmo de derivación de color

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, modificar `derivarColorTextoEtiqueta(hexFondo)`
  para que, en vez de sumar/restar 35pp de L sobre la L real del fondo (clamp [10,90]), calcule la L
  del texto como un objetivo fijo cercano al extremo correspondiente (según diseño: L≈88-90 si el
  fondo es oscuro, L≈10-12 si el fondo es claro), manteniendo el mismo H/S del fondo. Verificar
  editando el archivo y confirmando que la función sigue devolviendo un hex válido (`#rrggbb`).
- [x] 1.2 Correr `compilar_y_previsualizar` sobre `abm/misTareas` y verificar `exitoso: true` en la
  respuesta.

## 2. Validación manual del contraste

- [x] 2.1 Verificación manual: en la consola del navegador (formulario `abm/misTareas` ya
  compilado), invocar `derivarColorTextoEtiqueta(hex)` con al menos estos hex de prueba y confirmar
  mejora de contraste percibido respecto al comportamiento previo, sin salirse del H/S del fondo:
  `#000000` (muy oscuro), `#ffffff` (muy claro), `#808080` y `#6b6b6b` (L≈50%), y un hex de color
  saturado oscuro (ej. `#1a0030`). Requiere confirmación del desarrollador (captura o descripción
  explícita de lo observado). **Confirmado por el desarrollador.**
- [x] 2.2 Verificación manual: abrir el modal "Etiquetas" de `abm/misTareas`, crear/editar una
  etiqueta con fondo `#000000` y con fondo `#ffffff` desde el picker de paleta libre, y confirmar que
  el preview y el badge resultante en el listado muestran el texto con contraste visiblemente
  mejorado. Requiere confirmación del desarrollador (captura o descripción explícita).
  **Confirmado por el desarrollador.**

## 3. Testing automatizado (Playwright)

- [x] 3.1 Si `playwright/specs/abm-mistareas.spec.js` (o el spec existente que cubra el modal de
  etiquetas) ya tiene un caso para `derivarColorTextoEtiqueta`, actualizar las aserciones de color de
  texto esperado para los hex de prueba de la tarea 2.1. Si no existe un caso para esta función,
  agregar uno nuevo que invoque la función (vía `page.evaluate`) con los hex de prueba y valide que
  el componente de luminosidad del resultado se aleja del extremo del fondo en al menos el margen
  esperado por el diseño, para los casos `#000000` y `#ffffff`. Verificar que el spec pasa.
  **No existía un caso para esta función en `playwright/specs/misTareas.spec.js`; se agregó uno
  nuevo. Por indicación explícita del desarrollador no se ejecutó el spec en esta sesión (verificación
  manual ya confirmada) — queda pendiente correrlo quien lo considere necesario.**
