## 1. dashboardDesarrollo

- [x] 1.1 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` a los 6 paneles de
  `170421184-FORM_ONLOAD.js` (`#HTMLBOX_STATS_HOY`, `#HTMLBOX_RECONOCIMIENTO_SEMANA`,
  `#HTMLBOX_TENDENCIA_7D`, `#HTMLBOX_TIEMPO_RESOLUCION`, `#HTMLBOX_SALUD_BACKLOG`,
  `#HTMLBOX_CALIDAD`), ocultando en éxito y en error de cada llamada.
- [x] 1.2 Compilar con `compilar_y_previsualizar(170421184)` y verificar `exitoso: true`.

## 2. detalleTicket

- [x] 2.1 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarMensajes()`
  (`#contenedor-mensajes`) de `170421168-FORM_SCRIPTS.js`, sin tocar la llamada paralela de
  adjuntos (ya tiene su propio loader por bloque).
- [x] 2.2 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarPresupuesto()`
  (`#contenedor-presupuesto`).
- [x] 2.3 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarInformacionAgenda()`
  (`#agenda-lista`).
- [x] 2.4 Compilar con `compilar_y_previsualizar(170421168)` y verificar `exitoso: true`.

## 3. detalleTicketInterno

- [x] 3.1 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarMensajes()`
  (`#contenedor-mensajes`) de `170421176-FORM_SCRIPTS.js`.
- [x] 3.2 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarPresupuesto()`
  (`#contenedor-presupuesto`).
- [x] 3.3 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarInformacionAgenda()`
  (`#agenda-lista`).
- [x] 3.4 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `recargarTareas()`
  (`#_GRID_GRID_TAREAS`, variante "caballo" por ser grilla).
- [x] 3.5 Compilar con `compilar_y_previsualizar(170421176)` y verificar `exitoso: true`.

## 4. agendaEventoTickets

- [x] 4.1 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `obtenerEventos()`
  (`#calendar`) de `170421186-FORM_SCRIPTS.js`, cubriendo las 3 ramas de salida (éxito, error, y
  "sin agenda seleccionada" que resuelve sin llamar al webservice).
- [x] 4.2 Agregar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en `cargarAgendasDeCrear()`
  (`#_GRID_GRIDAGENDAS`, variante "caballo" por ser grilla).
- [x] 4.3 Compilar con `compilar_y_previsualizar(170421186)` y verificar `exitoso: true`.

## 5. dashboardTicketsCliente (revisión, sin cambios)

- [x] 5.1 Revisar `170421167-FORM_ONLOAD.js` contra la spec archivada
  `dashboardTicketsCliente/overlay-carga-componentes`: confirmar que los 2 componentes activos
  (stat cards, carrusel de novedades) ya tienen overlay, y que el único call sin overlay
  (`getDashPresupuestoCliente`) pinta sobre un panel ya eliminado del DOM (código huérfano, sin
  acción a tomar en este change).

## 6. Verificación

- [x] 6.1 Verificación manual: los 4 formularios tocados compilan sin error
  (`compiladoExitosamente: true` en los 4 llamados a `compilar_y_previsualizar`).
- [ ] 6.2 Testing automatizado (Playwright): no se crearon specs nuevos en `playwright/specs/`
  para este change (fuera de alcance de esta sesión). Pendiente si se decide cubrir estos 4
  formularios: `dashboardDesarrollo.spec.js`, `detalleTicket.spec.js`,
  `detalleTicketInterno.spec.js`, `agendaEventoTickets.spec.js`, verificando que el overlay
  aparece/desaparece en cada componente listado en las specs de este change.
