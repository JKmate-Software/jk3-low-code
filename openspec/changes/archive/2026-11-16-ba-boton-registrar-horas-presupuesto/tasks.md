## 1. Control nuevo en el panel "Presupuesto asociado"

- [x] 1.1 ~~Crear el control del botón "Registrar horas" con la tool MCP `crear_control`~~ — el
  panel "Presupuesto asociado" (junto con el resto de la columna derecha) es HTML estático dentro
  de la propiedad `TEXTO` de un único control `HTMLBOX` (`ID: CONTROL_FORM_1704235`,
  `COD_PROCESO_SISTEMA_CONTROL: 17042156`); `HTMLBOX` no es contenedor, así que `crear_control`/
  `mover_control` no aplican. Se agregó el botón editando ese `TEXTO` vía `modificar_control`,
  en su **propio wrapper independiente** `#wrapper-boton-registrar-horas` (`class="px-3 py-2
  border-top flex-column gap-2 d-none"`), hermano de `.wrapper-boton-columna-derecha` e
  inmediatamente debajo de él (no anidado adentro — ver nota de corrección abajo).
  - **Corrección en vivo** (reportada por el desarrollador: "el botón no se muestra nunca, ni con
    presupuesto aprobado"): la primera versión anidaba `#btn-registrar-horas` DENTRO de
    `.wrapper-boton-columna-derecha`. Ese wrapper tiene `display:none` por CSS y solo se muestra
    (clase `d-flex`) cuando `estadoActual.puedePresupuestar` es `true` — un permiso de usuario
    sin relación con "hay presupuesto aprobado". Un usuario sin ese permiso nunca veía el botón
    nuevo aunque hubiera un presupuesto Aprobado. Se sacó el botón a su propio wrapper (mismo
    patrón que `#wrapper-boton-factura`), con visibilidad propia vía `.toggleClass("d-none", ...)`
    en `cargarPresupuesto()` (ver 2.1), desacoplada del permiso de presupuestar.
- [x] 1.2 Corrido `compilar_y_previsualizar` (`exitoso: true`) tras la versión final y releído en
  frío `form.html`: confirmado `#wrapper-boton-registrar-horas`/`#btn-registrar-horas` en la
  posición y con las clases correctas.

## 2. Lógica de visibilidad y navegación

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js`, dentro de `cargarPresupuesto(datos)`, agregada
  la evaluación `datos.some(pres => pres && pres.ESTADO_PRESUPUESTO === "Aprobado")` y
  `$("#wrapper-boton-registrar-horas").toggleClass("d-none", !hayPresupuestoAprobado)` al final de
  la función — lógica independiente de `actualizarEstadoPanelPresupuesto()` (esa resuelve la
  visibilidad de "Asociar presupuesto"/su propio wrapper, no la de este botón). Pendiente la
  verificación manual con datos reales (ver task 4.1).
- [x] 2.2 Agregado `function registrarHoras()` en `170421176-FORM_SCRIPTS.js` y su binding
  `$("#btn-registrar-horas").on("click", ...)` en `170421176-FORM_ONLOAD.js`, junto al de
  `#btn-asociar-presupuesto`. **Corrección en vivo** (pedida por el desarrollador): la URL es
  `` `registrotrabajo?nroTicket=${codReclamo}` `` **sin** el prefijo `abm/`, y se abre con
  `window.open(..., "_blank")` (pestaña nueva), no con `window.location.href` (navegación en la
  misma pestaña) — spec.md/proposal.md ya actualizados.
- [x] 2.3 Corrido `compilar_y_previsualizar` nuevamente tras los cambios de evento y la corrección
  de estructura — `exitoso: true`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregado en `playwright/specs/detalleTicketInterno.spec.js` (ya existía) el
  `test.describe('botón "Registrar horas" (presupuesto aprobado)')` con el caso "con un
  presupuesto Aprobado, el botón ... es visible" (mock de `PROC_GET_PRES_TICKET_PORTAL` con
  `ESTADO_PRESUPUESTO: 'Aprobado'`).
- [x] 3.2 Agregados dos casos: sin presupuestos (`[]`) y con presupuestos solo "Pendiente de
  aprobacion"/"Rechazado" — ambos verifican `#btn-registrar-horas` oculto.
- [x] 3.3 Agregado el caso de click: verifica `popup` (nueva pestaña, `window.open` con `_blank`)
  en `/abm/registrotrabajo?nroTicket=<nro>` y que la pestaña original sigue en
  `detalleTicketInterno`. Corrido con el toolchain externo, acotado a estos 4 tests
  (`npm test -- specs/detalleTicketInterno.spec.js -g "Registrar horas"`, no la suite completa):
  **4 passed**. (En la primera corrida uno falló por una aserción incorrecta del test mismo
  — esperaba que la URL NO contuviera `/abm/` cuando en realidad el navegador resuelve la URL
  relativa de `registrarHoras()` contra el directorio actual, `/abm/`, terminando igual en
  `/abm/registrotrabajo` — se corrigió la aserción, no el código de producción.)

## 4. Verificación manual

- [x] 4.1 Confirmado por el desarrollador ("ya quedo", tras la corrección de visibilidad y de
  URL/target=_blank) que el botón "Registrar horas" respeta el layout esperado — debajo de
  "Asociar presupuesto", mismo ancho y color que el resto del panel.
