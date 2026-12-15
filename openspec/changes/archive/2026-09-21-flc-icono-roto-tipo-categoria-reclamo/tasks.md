## 1. Formulario — evento FORM_SCRIPTS

- [x] 1.1 Editar directamente `eventos/1002011566-FORM_SCRIPTS.js` (evento `FORM_SCRIPTS` ya
      existente, no requiere tool de estructura) en `crearListadoTiposReclamos`: agregar un
      resguardo para que, cuando `resultados[i].ICONO` sea `null`/`undefined`/vacío, la tarjeta no
      emita un `<img>` con `src` roto — la columna `col-md-2` que lo contiene queda vacía (ver
      design.md, Decisión 1), sin quitar la columna ni su ancho.
- [x] 1.2 Mismo resguardo en `crearListadoCategoriasReclamos`, sobre su propio bloque `col-md-2
      col-2` con el `<img>` de `icono`.
- [x] 1.3 Mismo resguardo en `crearListadoSubCategoriasReclamos`, sobre su propio bloque `col-md-2
      col-2` con el `<img>` de `icono`.
- [x] 1.4 `compilar_y_previsualizar` sobre el formulario `1002011566` y verificar en frío (releyendo
      el archivo del evento, no confiando en el estado previo) que las 3 funciones quedaron con el
      resguardo aplicado.

## 2. Verificación manual

- [x] 2.1 Cargar el asistente de `abm/ingreso_reclamo` con los 3 tipos actuales (ninguno tiene
      `ICONO` cargado hoy) y confirmar que ninguna tarjeta de tipo muestra el ícono roto del
      navegador.
- [x] 2.2 Entrar a un tipo y revisar sus categorías/subcategorías (según los datos disponibles en la
      instancia) y confirmar el mismo comportamiento — ninguna tarjeta sin `ICONO` muestra el ícono
      roto.
- [x] 2.3 Con la colaboración del desarrollador, si hay algún tipo/categoría/subcategoría con
      `ICONO` cargado disponible en la instancia, confirmar que esa tarjeta sigue mostrando su
      imagen con normalidad (sin regresión).

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/ingreso_reclamo.spec.js` (ya existe, ya tiene un caso para el string
      `"undefined"` del change `flc-observaciones-tipo-reclamo`), agregar un caso que cargue el
      asistente y verifique que ninguna tarjeta de tipo contiene una etiqueta `<img>` con `src`
      vacío o terminado en `/null`/`/undefined`.
