**Tarea JKmate:** #6052 -- Modal 'Novedades' de bienvenida en dashboardTicketsCliente (primera vez tras login)

## Why

Los clientes que ingresan al portal no tienen ninguna guía de onboarding sobre cómo usar el dashboard,
cargar un ticket o consultar el estado de sus solicitudes. Se necesita un mecanismo de bienvenida que
se muestre automáticamente la primera vez que el cliente entra al dashboard tras loguearse, sin
interrumpir sesiones posteriores del mismo login.

## What Changes

- Nuevo control `MODAL` "Novedades" en `dashboardTicketsCliente`, con un carrusel de 3 slides
  (video de YouTube embebido en `HTMLBOX` + título + descripción + indicador de 3 dots).
- La modal se abre automáticamente en el evento `onLoad` del formulario, solo si todavía no fue vista
  en el login actual.
- Navegación entre slides con botón primario "Siguiente" (slides 1 y 2) que pasa a "Finalizar" en el
  slide 3; botón secundario "Omitir" visible en cualquier slide, ambos cierran/avanzan sin llamada a
  servidor (contenido 100% estático del lado cliente).
- Una vez cerrada (Omitir o Finalizar), se marca como "vista" con una clave client-side atada al login
  actual, de forma que no vuelva a abrirse hasta el próximo login (ver Impact para el mecanismo
  elegido).
- Los 3 slides usan, por ahora, el mismo link de YouTube hardcodeado
  (`https://youtu.be/jER88ZDGqvw?si=fG9PBnQpki3DQRZb`) -- los links definitivos de los slides 2 y 3
  quedan fuera de alcance de este change.
- No se modifica el bloque existente "Novedades y noticias" (`CONTROL_FORM_1704231`, capability
  `dashboardTicketsCliente/accesos-rapidos`).

## Capabilities

### New Capabilities
- `dashboardTicketsCliente/modal-novedades-bienvenida`: modal de bienvenida con carrusel de 3 slides
  que se muestra una única vez por login en el dashboard del cliente.

### Modified Capabilities
(ninguna -- no se altera el comportamiento de `accesos-rapidos` ni de
`estado-cuenta-presupuestos-aprobados`, ambas capabilities existentes de este formulario)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421167-dashboardTicketsCliente/` (ruta completa).
- **Controles nuevos** (tools MCP `crear_control`, en el root del formulario, sin tab envolvente):
  - `MODAL` "Novedades" (contenedor).
  - Dentro del modal: `HTMLBOX` (iframe YouTube 100% ancho, bordes redondeados), control de texto
    para título (negrita), control de texto para descripción, indicador visual de 3 dots (p.ej. un
    `HTMLBOX`/`PANEL` con 3 elementos, el activo con estilo visualmente distinto), botón "Omitir"
    (secundario) y botón "Siguiente"/"Finalizar" (primario, cambia de texto según el slide).
- **Eventos nuevos** (tools MCP `crear_evento_formulario`/`crear_evento_control`): `onLoad` del
  formulario (decide si abrir la modal), `onClick` de "Siguiente"/"Finalizar" (avanza slide o cierra
  y marca como vista) y `onClick` de "Omitir" (cierra y marca como vista).
- **Mecanismo de "primera vez tras login"**: sin cambios de esquema de BD. Se resuelve 100%
  client-side, marcando la modal como vista con una clave que se invalida en cada login nuevo (ej.
  `sessionStorage` con clave derivada de un identificador de sesión/token ya disponible en el cliente
  JK3, en vez de una clave fija). El mecanismo concreto (qué identificador de sesión usar) se termina
  de confirmar en `design.md`/durante la implementación, revisando qué variable de sesión expone hoy
  el framework cliente de JK3 al formulario -- decisión delegada explícitamente al desarrollador por
  la tarea de origen (#6052).
- **Base de datos**: sin cambios de esquema (no se crea/altera tabla, procedure, vista, trigger ni
  índice; no aplica `db-scripts/`).
- **Dependencias nuevas**: ninguna (no se linkea webservice/browser/reporte nuevo; el video se
  embebe como iframe de YouTube directo en el `HTMLBOX`, sin llamada a `WebapiJKMT`/`WebserviceJKMT`).
- **Layout**: anchos vía `RESPONSIVE` (`col-12`/`col-md-12` para el modal y su contenido), sin estilos
  en línea ni anchos fijos.
