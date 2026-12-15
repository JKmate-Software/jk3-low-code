# plantilla_funeraria_moderno/boton-documentacion Specification

## Purpose

Permitir que, desde cualquier pantalla que use la plantilla "Funeraria Moderno", el usuario abra en
un click la documentacion de HelpDesk del proceso que esta usando, igual que ya puede hacerlo desde
la plantilla "JKMTWEB3 BS5".

## Requirements

### Requirement: Acceso a documentacion del proceso desde el header de Funeraria Moderno

La plantilla "Funeraria Moderno" SHALL exponer un icono/boton "Documentacion" que, al hacer click,
ejecute `ejecutarAyudaDocumentacion()` en `plantilla.js`. Esa funcion SHALL invocar
`WebserviceJKMT.FuncionExterna('ArticuloDocXProceso', { CodProcesoSistema: ABMForm.COD_PROCESO_SISTEMA }, ...)`
y SHALL resolver tres casos, igual que la implementacion ya existente en
`JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.js`:

- Si la respuesta trae `error`: mostrar `BSNotify` de tipo error con el mensaje devuelto (o uno
  generico si no viene mensaje).
- Si `tieneDocumentacion` es falso: mostrar `BSNotify` de tipo info indicando que la documentacion de
  ese proceso aun no esta disponible.
- Si `tieneDocumentacion` es verdadero: abrir en una pestana nueva
  `https://ticket.jakemate.net/abm/helpDesk?codProcesoSistema=<COD_PROCESO_SISTEMA>` con el codigo de
  proceso de la pagina actual.

#### Scenario: El proceso tiene documentacion cargada

- **WHEN** el usuario hace click en el icono "Documentacion" estando en una pagina cuyo
  `ABMForm.COD_PROCESO_SISTEMA` tiene un articulo de HelpDesk asociado
- **THEN** se abre una pestana nueva con
  `https://ticket.jakemate.net/abm/helpDesk?codProcesoSistema=<COD_PROCESO_SISTEMA>`

#### Scenario: El proceso no tiene documentacion cargada todavia

- **WHEN** el usuario hace click en el icono "Documentacion" y `ArticuloDocXProceso` responde
  `tieneDocumentacion: false`
- **THEN** se muestra un `BSNotify` de tipo info avisando que la documentacion de ese proceso aun no
  esta disponible, y no se abre ninguna pestana

#### Scenario: Falla la validacion de documentacion disponible

- **WHEN** `WebserviceJKMT.FuncionExterna('ArticuloDocXProceso', ...)` devuelve `error` o la llamada
  falla
- **THEN** se muestra un `BSNotify` de tipo error y no se abre ninguna pestana

### Requirement: El acceso a documentacion esta visible en cualquier estado del header

El header de "Funeraria Moderno" (`.banner-moderno`) cambia de markup segun la ruta: en las rutas de
`rutasSinMenu` conserva el header estatico de `plantilla.html`; en el resto (dentro de un servicio
puntual) `configurarHeaderFormulario()` reemplaza `header.innerHTML` por un layout distinto
(`.modo-formulario`, fondo blanco). El icono/boton "Documentacion" SHALL estar presente y funcional
en ambos estados, y tambien en el menu mobile colapsable (`#mobileMenu`), sin romper ningun elemento
existente de esos markups (indicadores, boton "Volver a Sepelio", badges de estado, accesos de
Traslados/Hornos, botones de Servicios de Sepelio / Registrar nuevo PreServicio).

#### Scenario: Header estatico (ruta de rutasSinMenu)

- **WHEN** `initFormulario()` determina que `window.location.pathname` matchea alguna ruta de
  `rutasSinMenu` (por ejemplo `/abm/consulta_serv_sepelio`)
- **THEN** el boton "Documentacion" esta visible en el header oscuro, en el grupo de botones de
  accion (junto a "Servicios de Sepelio"/"Registrar nuevo PreServicio", no en el grupo de Logistica de
  Traslados/Hornos), y dispara `ejecutarAyudaDocumentacion()` al hacer click

#### Scenario: Header dinamico dentro de un servicio

- **WHEN** `initFormulario()` llama a `configurarHeaderFormulario()` porque la ruta actual no esta en
  `rutasSinMenu`
- **THEN** el boton "Documentacion" (texto + icono) esta visible dentro de `.header-right` en
  `.header-formulario-wrap` (fondo blanco, `.modo-formulario`), es legible sobre ese fondo, y dispara
  `ejecutarAyudaDocumentacion()` al hacer click

#### Scenario: Menu mobile colapsable

- **WHEN** el usuario abre el menu mobile (`#mobileMenu`) en una pantalla angosta
- **THEN** el menu incluye un acceso "Documentacion" equivalente, que dispara
  `ejecutarAyudaDocumentacion()` al hacer click
