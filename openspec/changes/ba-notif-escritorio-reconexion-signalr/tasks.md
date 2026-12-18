## 1. Reconexión automática en los 10 `api/cControlesChat.js`

Mismo cambio mecánico en cada archivo (ver `design.md` - Decisions): agregar `.withAutomaticReconnect()`
al `HubConnectionBuilder`, una lista `identidadesRegistradas` que registra cada `usuario` pasado a
`Conectar(usuario)`, y un handler `connection.onreconnected(...)` que vuelve a invocar `SetUsers` para
cada identidad ya registrada.

- [ ] 1.1 `JK3-ADA/Forms/170421174-dashboardTicketsInterno/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.2 `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/api/cControlesChat.js` — aplicar el
      cambio.
- [ ] 1.3 `JK3-ADA/Forms/170421171-emisionreclamo/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.4 `JK3-ADA/Forms/1111111644-procesos_proyectos/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.5 `JK3-ADA/Forms/1111111525-areas_proyectos/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.6 `JK3-ADA/Forms/170421172-misTickets/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.7 `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/api/cControlesChat.js` — aplicar el
      cambio.
- [ ] 1.8 `JK3-ADA/Forms/1111210178-sprints_tareas_actividades/api/cControlesChat.js` — aplicar el
      cambio.
- [ ] 1.9 `JK3-ADA/Forms/170771188-proyectos/api/cControlesChat.js` — aplicar el cambio.
- [ ] 1.10 `JK3-ADA/Forms/170421179-misTicketsInterno/api/cControlesChat.js` — aplicar el cambio.

## 2. Verificación de consistencia

- [ ] 2.1 Correr `diff` entre las 10 copias ya editadas y confirmar que siguen siendo idénticas entre
      sí (mismo criterio con el que se detectó el bug — evita que una quede distinta de las otras por
      error de tipeo).

## 3. Verificación funcional

- [ ] 3.1 Verificación manual (con confirmación del desarrollador, preferentemente con captura o
      grabación): en uno de los formularios afectados (sugerido: `dashboardTicketsInterno`, donde se
      reprodujo el bug original), minimizar el navegador o cambiar a otra aplicación por más tiempo del
      que tardaba en caerse la conexión antes del fix, generar un evento que dispare notificación
      (mensaje nuevo en un ticket, cambio de estado), y confirmar en la consola del navegador
      (`connection.state`, o un log temporal en `onreconnected`) que la conexión se recuperó sola y que
      la notificación de escritorio llegó sin necesidad de volver a foco la pestaña.
- [ ] 3.2 Confirmar que el caso de múltiples pestañas sigue funcionando igual que antes (la pestaña que
      se trae a foco sigue siendo la que recibe las notificaciones en vivo, vía el `visibilitychange`
      existente de `plantilla.js`, sin cambios de este change).

## Testing automatizado (Playwright)

8 de los 10 formularios afectados ya están en `playwright/formularios.json`
(`dashboardTicketsInterno`, `emisionreclamo`, `procesos_proyectos`, `areas_proyectos`, `misTickets`,
`sprints_tareas_actividades`, `proyectos`, `misTicketsInterno`): el ritual smoke genérico
(`playwright/specs/_smoke.spec.js`) los cubre (abren y sus controles responden) — no hace falta un spec
puntual, porque este change no agrega ni modifica controles ni eventos de formulario, solo el cliente
de SignalR de cada uno. Correr con
`npm test -- -g "dashboardTicketsInterno|emisionreclamo|procesos_proyectos|areas_proyectos|misTickets|sprints_tareas_actividades|proyectos|misTicketsInterno"`.
`dashboardDocumentacionProcesos` y `dashboardDetallexDesarrollador` no están en el manifiesto — su
smoke queda fuera de alcance de este change (agregarlos sería un change aparte).

El circuito real de este bug (conexión que se cae estando oculta, reconexión en vivo) queda fuera de
lo que el smoke puede detectar, de ahí la verificación manual (task 3.1).
