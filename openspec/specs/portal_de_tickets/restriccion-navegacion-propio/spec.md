# restriccion-navegacion-propio Specification

## Purpose

Limita la navegación de usuarios internos tercerizados/externos (`_usuario.PROPIO === 0`) del
Portal de Tickets a solo "Mi agenda", "Mis Tareas", "Notificaciones" y "Guías y ayuda", tanto en el
sidebar como por acceso directo a una URL no permitida.

## Requirements

### Requirement: Sidebar reducido para usuario interno con PROPIO=0
Cuando `esAdmin` (`_usuario.DE_CREAR === 1`) es `true` y `_usuario.PROPIO === 0`,
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar dentro de
`#sidebar-nav` únicamente cinco ítems, en este orden: "Mi agenda" (href a la ruta de agenda
vigente), "Mis Tareas" (`href="/abm/misTareas"`), "Guías y ayuda" (link a helpDesk), "Perfil"
(`href="/abm/perfil_usuario_tickets"`) y "Notificaciones" (`href="/abm/notificaciones"`). Ningún
otro ítem ni sección ("Panel principal", "Nuevo ticket", "Mis tickets", "Factura proveedor", la
sección "Dashboards" ni la sección "Administración") debe aparecer en el HTML generado para este
caso.

#### Scenario: Usuario interno con PROPIO=0 ve el sidebar reducido
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 0`
- **THEN** el HTML de `#sidebar-nav` contiene exactamente los ítems "Mi agenda", "Mis Tareas",
  "Guías y ayuda", "Perfil" y "Notificaciones", en ese orden, y no contiene "Panel principal",
  "Nuevo ticket", "Mis tickets", "Factura proveedor", "Dashboards" ni "Administración"

#### Scenario: Usuario interno con PROPIO=1 no se ve afectado
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 1`
- **THEN** el sidebar se renderiza igual que antes de este cambio (sin la reducción a 5 ítems)

#### Scenario: Usuario cliente no se ve afectado
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
  (`esAdmin=false`)
- **THEN** el valor de `_usuario.PROPIO` no influye en el sidebar renderizado

### Requirement: Guard de navegación por URL directa
Cuando `esAdmin` es `true` y `_usuario.PROPIO === 0`, plantilla.js SHALL verificar, en cada carga
de página del Portal de Tickets, si la ruta actual (`window.location.pathname`) corresponde a la
ruta de agenda, a la de "Mis Tareas", a `/abm/notificaciones` o a `/abm/perfil_usuario_tickets` --
las cuatro rutas propias de este portal entre los 5 ítems permitidos ("Guías y ayuda" abre en
pestaña nueva hacia otro host y nunca es la `pathname` de una página del portal, por lo que queda
fuera de este chequeo). Si la ruta actual no es ninguna de esas cuatro, SHALL redirigir al usuario a
la ruta de "Mi agenda" antes de que el contenido de la página no permitida quede visible.

#### Scenario: Acceso directo a una ruta no permitida
- **WHEN** un usuario con `esAdmin=1` y `_usuario.PROPIO=0` navega manualmente a una URL no
  permitida (ej. `/abm/dashboardTicketsInterno`, `/abm/misTicketsInterno`, `/abm/clientes`,
  `/abm/usuarios`, `/abm/dashboardDesarrollo`)
- **THEN** es redirigido a la ruta de "Mi agenda" y no llega a ver el contenido de la página
  solicitada

#### Scenario: Acceso a una ruta permitida
- **WHEN** un usuario con `esAdmin=1` y `_usuario.PROPIO=0` navega a la ruta de agenda, a la de
  "Mis Tareas", a `/abm/notificaciones` o a `/abm/perfil_usuario_tickets`
- **THEN** no es redirigido y la página solicitada se muestra normalmente

#### Scenario: El guard no aplica a otros usuarios
- **WHEN** un usuario con `_usuario.PROPIO !== 0`, o con `esAdmin=0`, navega a cualquier ruta del
  portal
- **THEN** no se produce ninguna redirección originada por este guard
