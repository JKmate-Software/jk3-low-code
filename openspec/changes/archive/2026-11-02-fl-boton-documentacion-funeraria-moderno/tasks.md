## 1. Funcion de documentacion (plantilla.js)

- [x] 1.1 Agregar en `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.js` la funcion
      `ejecutarAyudaDocumentacion()`, con la misma logica que
      `JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.js` (lineas ~323-339): llamar
      `WebserviceJKMT.FuncionExterna('ArticuloDocXProceso', { CodProcesoSistema: ABMForm.COD_PROCESO_SISTEMA }, ...)`
      y resolver los tres casos (`error` -> `BSNotify` error, `!tieneDocumentacion` -> `BSNotify` info,
      caso exitoso -> `window.open` a `https://ticket.jakemate.net/abm/helpDesk?codProcesoSistema=<COD_PROCESO_SISTEMA>`
      en `_blank`).

## 2. Header estatico (plantilla.html)

- [x] 2.1 Agregar en el header estatico de `plantilla.html`, en el grupo de "Botones desktop" (lineas
      ~50-62, despues de "Servicios de Sepelio"/"Registrar nuevo PreServicio") -- no en el grupo de
      Logistica de Traslados/Hornos -- un divisor vertical (`.divisor-header-funeraria`) seguido de un
      boton cuadrado solo-icono (`.btn-icono-documentacion`, `icon-book-open-text`, sin texto, con
      `title="Documentacion"` como tooltip) y `onclick="ejecutarAyudaDocumentacion()"`. (Revisado tres
      veces tras feedback del desarrollador -- icono suelto en Logistica, despues boton con texto
      `btn-outline-light`, version final siguiendo el mockup "icono + divisor" -- ver Decision 4 de
      `design.md`.)

## 3. Header dinamico (configurarHeaderFormulario)

- [x] 3.1 En `configurarHeaderFormulario()` (`plantilla.js`, linea ~1835), agregar un `.header-right`
      dentro del template literal de `.header-formulario-wrap` (junto a `.header-left` existente), con
      un boton `.boton-documentacion` (icono `icon-book-open-text` + texto "Documentacion") y
      `onclick="ejecutarAyudaDocumentacion()"`. (Revisado tras feedback: la version original era un
      icono suelto sin texto; ver Decision 3 de `design.md`.)
- [x] 3.2 En `plantilla.css`, agregar la clase `.boton-documentacion` con el mismo estilo de chip que
      `.boton-volver` (fondo claro, borde, texto oscuro -- legible sobre el fondo blanco de
      `.modo-formulario`), sin modificar `iconoBannerFun` (sigue usandose tal cual en el header
      oscuro). Agregar tambien `width: 100%` a `.header-formulario-wrap`: sin ancho explicito el
      `justify-content: space-between` no tenia margen real para empujar `.header-right` al borde
      derecho de la pantalla, y el boton quedaba pegado al badge de estado del servicio (feedback del
      desarrollador tras ver el resultado real -- ver Decision 3 de `design.md`).

## 4. Menu mobile colapsable

- [x] 4.1 Agregar en `#mobileMenu` (`plantilla.html`, lineas ~71-99) una fila "Documentacion" con el
      mismo patron que las filas de Traslados/Hornos existentes (icono + texto, `role="button"`,
      `onclick="ejecutarAyudaDocumentacion()"`).

## 5. Verificacion manual

- [x] 5.1 Verificacion manual: entrar a un formulario cuya ruta este en `rutasSinMenu` (ej.
      `/abm/consulta_serv_sepelio`), confirmar que el icono "Documentacion" aparece en el header oscuro
      y que el click dispara la validacion esperada (con y sin documentacion cargada para ese proceso).
- [x] 5.2 Verificacion manual: entrar a un servicio puntual (ruta que dispara
      `configurarHeaderFormulario()`), confirmar que el icono aparece en `.header-right`, es legible
      sobre el fondo blanco, y que `ABMForm.COD_PROCESO_SISTEMA` resuelve al proceso correcto de esa
      pantalla (valida el supuesto de Risks en `design.md`).
- [x] 5.3 Verificacion manual: achicar el viewport (mobile), abrir `#mobileMenu` y confirmar que la
      fila "Documentacion" aparece y funciona igual que en desktop.
- [x] 5.4 Verificacion manual: confirmar que ninguno de los elementos existentes del header (logo,
      indicadores, boton "Volver a Sepelio", badges de estado, botones de Servicios de
      Sepelio/Registrar PreServicio, accesos de Traslados/Hornos) se vio afectado en ninguno de los
      tres estados.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Correr el smoke generico sobre los formularios funerarios ya registrados en
      `playwright/formularios.json` (`npm test -- -g "sepelio"` o el filtro equivalente a los nombres
      ahi listados) para confirmar que el header sigue abriendo y sus controles responden tras el
      cambio. No cubre el click en el icono nuevo (eso queda en la Verificacion manual de la seccion 5)
      ni requiere un spec puntual en `playwright/specs/` -- el ritual smoke generico ya cubre estos
      formularios. Corrido contra PLENITEST (`npm test -- -g "sepelio" --project=PLENITEST`, 19
      formularios): 8 passed, 22 fallas -- todas preexistentes y ajenas al header (11 `pageerror:
      google is not defined`, 1 timeout por un modal `#bsmsg-alert` tapando un checkbox, 10 de
      `consulta_serv_sepelio.spec.js` por falta de datos de prueba con codigos puntuales). Ninguna
      falla menciona el header ni los selectores agregados por este change.
