## 1. Exponer el procedure como webservice del formulario

- [x] 1.1 Ejecutar `crear_webservice_desde_procedure` con `nombreProcedure: "HD_GET_ARTICULOS_XPROCESO"`
  sobre el formulario `helpDesk` (1125813947) — idempotente, linkea en la misma llamada.
- [x] 1.2 Verificar en `dependencias/dependencias.json` del formulario `helpDesk` que
  `HD_GET_ARTICULOS_XPROCESO` quedó declarado junto a los demás webservices `HD_GET_*` ya listados.

## 2. Router: resolución por codProcesoSistema

- [x] 2.1 En `initRouter` (`eventos/1125813947-FORM_SCRIPTS.js`), leer `codProcesoSistema` de la
  querystring al inicio de la función, antes de resolver `view`; si está presente, llamar a una nueva
  función `resolverPorProceso(codProcesoSistema)` y retornar sin entrar al `switch(view)` existente
  (ver design.md - Decisión 1).
- [x] 2.2 Implementar `resolverPorProceso(codProcesoSistema)`: invocar
  `WebserviceJKMT.Ejecutar("HD_GET_ARTICULOS_XPROCESO", { I_COD_PROCESO_SISTEMA: codProcesoSistema,
  I_AUDIENCIA: usuarioAudiencia }, ...)` (llamar `resolverAudienciaSegura()` antes, igual que hace
  `initRouter` hoy para los demás casos).
- [x] 2.3 Caso de un solo resultado: `history.replaceState` a `construirUrl('articulo', { slug })` y
  mostrar `articuloView` + `cargarArticulo(slug)`, reusando el código ya existente para esa vista (ver
  design.md - Decisión 2).
- [x] 2.4 Caso de múltiples resultados: mostrar `categoriaView`, ocultar `subcategoriasList`, fijar
  `catTitle` a "Artículos relacionados", limpiar/fijar `catBreadcrumb` a solo "Inicio", y volcar los
  artículos devueltos en `articulosList` con el mismo markup `.articulo-item` (icono, título, fecha)
  que usa `cargarArticulosDeCategoria` (ver design.md - Decisión 3).
- [x] 2.5 Caso de cero resultados: mostrar `categoriaView` con el mismo mensaje de estado vacío
  (`.alert.alert-info`) que usa hoy `cargarArticulosDeCategoria` cuando una categoría no tiene
  artículos, adaptando el texto a "No hay artículos de ayuda para este proceso todavía" (ver
  design.md - Decisión 4).
- [x] 2.6 Manejar el callback de error de `HD_GET_ARTICULOS_XPROCESO` mostrando el mismo patrón de
  error (`.alert.alert-danger`) que usan los demás `WebserviceJKMT.Ejecutar` del archivo.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre el formulario `helpDesk` y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` del formulario `helpDesk` (lectura fresca, no
  confiar en el estado previo) para confirmar que la compilación no alteró estructura de controles
  fuera de lo esperado (este change no agrega/modifica controles, solo JS de evento ya existente).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/` con un spec (o agregar casos a uno existente del portal
  `helpDesk`, si ya hay uno) cubriendo:
  - abrir el portal con `?codProcesoSistema=<cod>` de un proceso con un solo artículo publicado →
    termina mostrando `articuloView` con ese artículo, sin pasar por un listado intermedio.
  - abrir el portal con `?codProcesoSistema=<cod>` de un proceso con más de un artículo publicado →
    `categoriaView` muestra una tarjeta por artículo devuelto.
  - abrir el portal con `?codProcesoSistema=<cod>` de un proceso sin artículos asociados → mensaje de
    estado vacío, sin error de consola ni vista en blanco.

## 5. Verificación manual

- [x] 5.1 Confirmar visualmente (captura o descripción explícita) que el listado por proceso
  (`categoriaView` reutilizada) no deja residuos visuales del layout de subcategorías (grid oculto
  por completo, no solo vacío) — requiere confirmación del desarrollador.
