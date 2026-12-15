## 1. Implementación

- [x] 1.1 Inspeccionar el `border-radius` vigente del panel de `GRID_NOTIFICACIONES` en su estado
      con contenido (CSS de Bootstrap/tema aplicado a `.tabla-notificaciones`/`.contenedor-grid`) y
      anotar el valor exacto a reutilizar, en vez de inventar un número (ver design.md -
      Decisions).
- [x] 1.2 Editar directamente `eventos/170771189-FORM_SCRIPTS.js` (evento ya existente, sin tool
      MCP de estructura) agregando una regla `border-radius` sobre `.mensaje-sin-resultados` en el
      mismo bloque de estilos inyectado (`$("<style id=\"estilo-notif-flecha\">"...)`), con el valor
      detectado en 1.1, y verificar que la función `notifMostrarMensajeVacio()` no cambia en texto,
      ícono ni timing.
- [x] 1.3 Llamar a `compilar_y_previsualizar` para el formulario `notificaciones` y esperar
      `exitoso: true` antes de continuar.

## 2. Verificación

- [x] 2.1 Verificación manual: abrir el formulario `notificaciones`, filtrar por "No leídas" sin
      resultados y confirmar visualmente (captura con `capturar_vista_previa_formulario` o
      confirmación explícita del desarrollador) que el bloque `.mensaje-sin-resultados` muestra sus
      4 esquinas redondeadas, sin borde recto arriba.
- [x] 2.2 Verificación manual: repetir el mismo chequeo filtrando por "Todas" sin resultados y
      confirmar que no hay regresión en el caso con notificaciones (sin bloque
      `.mensaje-sin-resultados` visible).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar/actualizar un caso en `playwright/specs/notificaciones.spec.js` que, al filtrar
      sin resultados, verifique mediante `getComputedStyle`/bounding box del elemento
      `.mensaje-sin-resultados` que las 4 esquinas tienen el mismo `border-radius` (> 0) que el
      resto del panel, y que el caso con notificaciones sigue sin mostrar el bloque.
