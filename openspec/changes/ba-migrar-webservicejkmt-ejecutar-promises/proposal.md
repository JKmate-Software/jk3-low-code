**Tarea JKmate:** #6977 -- Migrar llamadas a WebserviceJKMT.Ejecutar a la nueva firma con Promises (async/await)

## Why

La librería `WebserviceJKMT` publicó (10/9/2026) soporte de Promises en `Ejecutar`: invocada con
solo 2 parámetros (`nombreMetodo`, `params`) devuelve una Promise, habilitando `async/await` y
`try/catch` en vez de callbacks `onSuccess`/`onError` anidados. El código JS de eventos ya montado
en esta instancia sigue usando la firma clásica, incluyendo al menos dos casos de
`asincrono: false` (llamada síncrona que bloquea el hilo principal y congela la UI) y callbacks
anidados (una llamada a `Ejecutar` dentro del callback de otra). El cambio de librería es
retrocompatible, así que la migración puede hacerse de forma progresiva, formulario por
formulario.

## What Changes

- Migrar, en los formularios ya tomados (montados) en esta instancia de desarrollo, el código JS
  de eventos (`eventos/*.js`) que invoca `WebserviceJKMT.Ejecutar` con la firma clásica
  (`onSuccess`/`onError` y/o `asincrono=false`) a la nueva firma basada en Promises
  (`await WebserviceJKMT.Ejecutar(metodo, params)` dentro de una función `async` propia,
  invocada desde el evento no-async).
- Eliminar específicamente los usos de `asincrono: false` (llamada síncrona bloqueante) detectados.
- Aplanar los callbacks anidados (una llamada a `Ejecutar` dentro del callback de otra) a
  `await` secuencial.
- Centralizar el manejo de errores de cada llamada migrada en un único `try/catch`, con
  `BSAlert`/`BSNotify` según corresponda.
- No se migra código que ya use la firma clásica con `asincrono` por defecto (asíncrono real)
  salvo que forme parte de una cadena de callbacks anidados que también se esté aplanando.

## Capabilities

Refactor puro de implementación: no cambia ningún comportamiento observable del sistema (mismos
resultados, mismos datos mostrados, mismo flujo para el usuario) -- solo el mecanismo interno con
el que el JS de eventos invoca el webservice. No se declara ninguna capability nueva ni modificada
(`skip_specs: true` en `.openspec.yaml` de este change).

### New Capabilities
(ninguna)

### Modified Capabilities
(ninguna -- sin cambios de requirements/comportamiento observable)

## Impact

**Alcance:** únicamente los formularios ya tomados (checkout) en esta instancia de desarrollo
(`JK3-ADA/Forms/`) -- no se tocan formularios no montados. El catálogo completo de la plataforma
no es listable desde acá (`listar_webservices`/`listar_browsers`/`listar_reportes` exigen filtro,
máx. 20 resultados), así que este change se limita a lo que ya existe en disco.

**Código/formulario afectado** (relevado con búsqueda de texto sobre `eventos/*.js` de los
formularios montados -- lista de candidatos, a confirmar/completar por formulario al implementar,
ya que el filesystem virtual de este repo puede dar resultados parciales en búsquedas de árbol
completo):

- `misTickets` -- `eventos/170421172-FORM_SCRIPTS.js`, `eventos/170421172-FORM_ONLOAD.js`
- `detalleTicket` -- `eventos/170421168-FORM_SCRIPTS.js` (incluye un `asincrono: false` detectado,
  línea ~2032), `eventos/170421168-FORM_ONLOAD.js`
- `detalleTicketInterno` -- `eventos/170421176-FORM_SCRIPTS.js` (uso extensivo de la firma
  clásica, incluye un `asincrono: false` detectado -- función `generarFiltro`, línea ~376-382 -- y
  un callback anidado -- `insertTablaTempFiltroCompAdicional` -> `PROC_GET_FORMATO_COMPROBANTE`,
  línea ~402-416), `eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`,
  `eventos/170421176-17042329-CONTROL_FORM_17042329_CLICK.js`
- `dashboardTicketsCliente` -- `eventos/170421167-FORM_SCRIPTS.js`,
  `eventos/170421167-FORM_ONLOAD.js`
- `dashboardTicketsInterno` -- `eventos/170421174-FORM_ONLOAD.js`
- `emisionreclamo` -- `eventos/170421171-FORM_SCRIPTS.js`
- `notificaciones` -- `eventos/170771189-FORM_SCRIPTS.js`
- `agendaEventoTickets`, `misTicketsInterno` -- detectados con usos de `WebserviceJKMT.Ejecutar`
  en una corrida de búsqueda previa; confirmar al implementar (no reproducido en la última
  corrida, posible intermitencia del filesystem virtual).

Formularios montados sin evidencia de uso de `WebserviceJKMT.Ejecutar` en `eventos/` (no
requieren cambios salvo que aparezca evidencia nueva al revisar): `dashboardDocumentacionProcesos`,
`dashboardDetallexDesarrollador`, `misTareas`, `dashboardDesarrollo`.

**Excluidos explícitamente del alcance de este change** (a pedido del desarrollador, aunque
tuvieran o no evidencia de uso de `WebserviceJKMT.Ejecutar`): `pruebaAdjuntos`, `proyectos`,
`administrador_proyectos`, `sprints_tareas_actividades`, `control_horarios_desarrolladores`.

**Tools MCP:** ninguna estructural -- es edición directa de código JS de eventos ya existentes
(permitido por `CLAUDE.md`: "modificar el código de un evento ya existente" se edita directo en
`eventos/`). Tras cada tanda de ediciones por formulario corresponde `compilar_y_previsualizar`
igual (protocolo de compilación del repo).

**Cambios de BD:** sin cambios de esquema -- no se crean ni modifican stored procedures,
webservices, tablas ni índices.

**Dependencias nuevas:** ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
`dependencias/dependencias.json` de ningún formulario.
