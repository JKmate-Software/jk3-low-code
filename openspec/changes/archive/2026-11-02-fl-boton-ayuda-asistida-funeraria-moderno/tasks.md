## 1. Header estatico (plantilla.html)

- [x] 1.1 En `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.html`, grupo de "Botones desktop" (lineas
      ~49-62), agregar **antes** del `<button class="btn-icono-documentacion" ...>` existente (linea
      59) un boton cuadrado solo-icono `<button class="btn-icono-ayuda-asis" id="btn-ayuda-asis"
      onclick="ejecutarAyudaAsis()" title="Ayuda">` con `<div class="icon-circle-question-mark
      iconoBannerFun"></div>` adentro -- mismo divisor existente (`.divisor-header-funeraria`, linea
      58), sin agregar un segundo divisor.

## 2. Header dinamico (configurarHeaderFormulario)

- [x] 2.1 En `configurarHeaderFormulario()` (`plantilla.js`, linea ~1872-1876), dentro de
      `.header-right`, agregar **antes** del `<button class="boton-documentacion" ...>` existente un
      boton `<button class="boton-ayuda-asis" onclick="ejecutarAyudaAsis()"><div
      class="icon-circle-question-mark fs-6"></div> Ayuda</button>`.
- [x] 2.2 En `plantilla.css`, agregar las clases nuevas `.btn-icono-ayuda-asis` (copia de
      `.btn-icono-documentacion`, lineas ~1999-2013, incluido el `:hover`) y `.boton-ayuda-asis` (copia
      de `.boton-documentacion`, lineas ~2042-2054) -- sin modificar ni reusar las clases de
      Documentacion. Agregar tambien `gap: 0.75rem` a `.header-right` (linea ~2037-2040, hoy sin `gap`
      porque solo tenia un boton) para separar visualmente "Ayuda" de "Documentacion".

## 3. Menu mobile colapsable

- [x] 3.1 En `#mobileMenu` (`plantilla.html`, grupo `.d-flex.gap-3` de accesos, lineas ~88-97), agregar
      una fila "Ayuda" con el mismo patron que las filas de Traslados/Hornos/Documentacion existentes
      (`<div class="text-white d-flex align-items-center gap-1" role="button"
      onclick="ejecutarAyudaAsis()" title="Ayuda"><div class="icon-circle-question-mark
      iconoBannerFun"></div> <span>Ayuda</span></div>`), ubicada **antes** de la fila "Documentacion"
      (linea ~95-97).

## 4. Verificacion manual

- [x] 4.1 Verificacion manual: entrar a un formulario cuya ruta este en `rutasSinMenu` (ej.
      `/abm/consulta_serv_sepelio`), confirmar que el icono "Ayuda" aparece en el header oscuro,
      inmediatamente antes del icono "Documentacion", y que el click dispara `ejecutarAyudaAsis()` (sin
      romper el icono de Documentacion ni el resto del header).
- [x] 4.2 Verificacion manual: entrar a un servicio puntual (ruta que dispara
      `configurarHeaderFormulario()`), confirmar que el boton "Ayuda" aparece en `.header-right` antes
      de "Documentacion", es legible sobre el fondo blanco, y que ambos botones quedan separados
      visualmente (gap nuevo en `.header-right`).
- [x] 4.3 Verificacion manual: achicar el viewport (mobile), abrir `#mobileMenu` y confirmar que la
      fila "Ayuda" aparece antes de "Documentacion" y dispara `ejecutarAyudaAsis()`.
- [x] 4.4 Verificacion manual: confirmar en consola del navegador que el click en "Ayuda" ejecuta
      `ejecutarAyudaAsis()` (o, si la libreria externa que la define todavia no esta cargada en el
      entorno de prueba, que el unico error es `ejecutarAyudaAsis is not defined` y no una excepcion
      que rompa el resto del header) -- confirmar con el desarrollador si la libreria externa ya deberia
      estar disponible para esta verificacion.
- [x] 4.5 Verificacion manual: confirmar que ninguno de los elementos existentes del header (logo,
      indicadores, boton "Volver a Sepelio", badges de estado, botones de Servicios de
      Sepelio/Registrar PreServicio, accesos de Traslados/Hornos, icono/boton "Documentacion") se vio
      afectado en ninguno de los tres estados.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Correr el smoke generico sobre los formularios funerarios ya registrados en
      `playwright/formularios.json` (`npm test -- -g "sepelio"` o el filtro equivalente a los nombres
      ahi listados) para confirmar que el header sigue abriendo y sus controles responden tras el
      cambio. No cubre el click en el icono nuevo (eso queda en la Verificacion manual de la seccion 4)
      ni requiere un spec puntual en `playwright/specs/` -- el ritual smoke generico ya cubre estos
      formularios. Corrido desde el real path de DESARROLLO contra PLENITEST
      (`npm test -- -g "sepelio" --project=PLENITEST`, 30 tests): 8 passed, 22 fallas -- todas
      preexistentes y ajenas al header, misma categoria que en `fl-boton-documentacion-funeraria-moderno`
      (11 `pageerror: google is not defined` en los smokes de formularios de sepelio, 11 en
      `consulta_serv_sepelio.spec.js` por falta de datos de prueba con el codigo puntual `011011` en
      la grilla). Ninguna falla menciona el header, `.btn-icono-ayuda-asis`, `.boton-ayuda-asis` ni
      `ejecutarAyudaAsis`.
