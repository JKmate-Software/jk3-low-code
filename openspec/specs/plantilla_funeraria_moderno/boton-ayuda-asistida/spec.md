# plantilla_funeraria_moderno/boton-ayuda-asistida Specification

## Purpose

Permitir que, desde cualquier pantalla que use la plantilla "Funeraria Moderno", el usuario dispare la
Ayuda Asistida del proceso que esta usando con un click, igual que ya puede hacerlo desde la plantilla
"JKMTWEB3 BS5".

## Requirements

### Requirement: Acceso a Ayuda Asistida desde el header de Funeraria Moderno

La plantilla "Funeraria Moderno" SHALL exponer un icono/boton "Ayuda" que, al hacer click, ejecute
`ejecutarAyudaAsis()`, la misma funcion ya referenciada en el header de
`JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.html` (linea 77). Esta capability solo agrega el punto de
entrada (markup + `onclick`) en los tres estados de header: la implementacion de `ejecutarAyudaAsis()`
SHALL seguir siendo provista por una libreria externa al checkout de este repositorio, fuera del
alcance de esta capability.

#### Scenario: El usuario hace click en el icono "Ayuda"

- **WHEN** el usuario hace click en el icono "Ayuda" en cualquiera de los tres estados de header
- **THEN** se ejecuta `ejecutarAyudaAsis()`

### Requirement: El acceso a Ayuda Asistida esta visible en cualquier estado del header, antes del acceso a Documentacion

El header de "Funeraria Moderno" (`.banner-moderno`) cambia de markup segun la ruta: en las rutas de
`rutasSinMenu` conserva el header estatico de `plantilla.html`; en el resto (dentro de un servicio
puntual) `configurarHeaderFormulario()` reemplaza `header.innerHTML` por un layout distinto
(`.modo-formulario`, fondo blanco). El icono/boton "Ayuda" SHALL estar presente y funcional en ambos
estados, y tambien en el menu mobile colapsable (`#mobileMenu`), ubicado inmediatamente antes del
icono/boton "Documentacion" ya existente (`plantilla_funeraria_moderno/boton-documentacion`) en cada
uno de los tres estados -- mismo orden que en el header de "JKMTWEB3 BS5" -- sin romper ningun
elemento existente de esos markups (indicadores, boton "Volver a Sepelio", badges de estado, accesos
de Traslados/Hornos, botones de Servicios de Sepelio / Registrar nuevo PreServicio, boton
"Documentacion").

#### Scenario: Header estatico (ruta de rutasSinMenu)

- **WHEN** `initFormulario()` determina que `window.location.pathname` matchea alguna ruta de
  `rutasSinMenu` (por ejemplo `/abm/consulta_serv_sepelio`)
- **THEN** el icono "Ayuda" esta visible en el header oscuro, en el mismo grupo de botones de accion
  que el icono "Documentacion" (divisor + iconos solo, con tooltip `title="Ayuda"`), inmediatamente
  antes del icono "Documentacion", y dispara `ejecutarAyudaAsis()` al hacer click

#### Scenario: Header dinamico dentro de un servicio

- **WHEN** `initFormulario()` llama a `configurarHeaderFormulario()` porque la ruta actual no esta en
  `rutasSinMenu`
- **THEN** el boton "Ayuda" (texto + icono) esta visible dentro de `.header-right` en
  `.header-formulario-wrap` (fondo blanco, `.modo-formulario`), es legible sobre ese fondo, aparece
  inmediatamente antes del boton "Documentacion", y dispara `ejecutarAyudaAsis()` al hacer click

#### Scenario: Menu mobile colapsable

- **WHEN** el usuario abre el menu mobile (`#mobileMenu`) en una pantalla angosta
- **THEN** el menu incluye un acceso "Ayuda" equivalente, ubicado inmediatamente antes del acceso
  "Documentacion", que dispara `ejecutarAyudaAsis()` al hacer click
