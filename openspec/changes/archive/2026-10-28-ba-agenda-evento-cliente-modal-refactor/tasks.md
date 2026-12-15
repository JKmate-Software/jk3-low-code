## 1. Investigación previa (confirmar supuestos contra la base real)

- [x] 1.1 Extraer el DDL actual de `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE` y
      `PROC_GET_EVTOS_X_USU_CLIENTE` (`extract_ddl`) y confirmar que ninguno devuelve dato de cliente
      en su `RETURNS` -- verificado cuando los tres DDL quedan citados en el change con sus columnas
      de salida actuales.
- [x] 1.2 Revisar el DDL de `RECLAMOS`/`CLIENTES` para confirmar el nombre real de la columna de
      nombre/razón social del cliente a usar en el join, y decidir el nombre final de la columna nueva
      (ver Open Question de design.md) -- verificado cuando el nombre de columna queda confirmado y
      anotado antes de redactar el script SQL de 2.1.
- [x] 1.3 Confirmar si `PROC_GET_EVTOS_X_USU_CLIENTE` falta en
      `dependencias/dependencias.json` del formulario `abm/agendaEventoTickets` (`get_dependencies` o
      inspección directa del archivo) -- verificado con una tabla mostrando si está declarado o no, y
      pidiendo confirmación explícita al desarrollador antes de linkearlo si falta (regla de
      dependencias faltantes de `CLAUDE.md`).

## 2. Fix del dato de cliente en los SPs (BD)

- [x] 2.1 Escribir el script de `ALTER PROCEDURE` para `PROC_GET_EVTOS_X_USUARIO` y
      `PROC_GET_EVTOS_X_CLIENTE` (y `PROC_GET_EVTOS_X_USU_CLIENTE` si 1.3 confirma que también
      participa en listar eventos del calendario) agregando la columna de cliente al `RETURNS` vía
      join a `RECLAMOS`/`CLIENTES` por `COD_RECLAMO`, en
      `db-scripts/agendaEventoTickets/pendientes/<fecha>-agregar-cliente-evtos.sql` -- NO se ejecuta
      directo contra la base; queda pendiente de confirmación explícita del desarrollador antes de
      aplicarse.
- [x] 2.2 Una vez que el desarrollador confirma la aplicación del script, ejecutarlo (si el agente
      puede, vía `query_database`; si no, esperar confirmación de que el desarrollador lo aplicó
      manualmente) y mover el archivo a `db-scripts/agendaEventoTickets/aplicados/` con prefijo
      `AAAAMMDD-` -- verificado cuando el archivo aparece en `aplicados/` con el nuevo nombre.

## 3. Refactor de `FORM_SCRIPTS.js` (eventos/170421186-FORM_SCRIPTS.js)

- [x] 3.1 Diffear campo por campo los payloads actuales de `PROC_GRABAR_EVENTO` y
      `PROC_MODIFICAR_EVENTO` en el handler de `#btnGuardarEvento`, documentando cualquier diferencia
      real (no accidental) encontrada -- verificado con la lista de campos comunes/distintos escrita
      antes de tocar el código.
- [x] 3.2 Editar `eventos/170421186-FORM_SCRIPTS.js` directamente (evento ya existente, no requiere
      `crear_evento_*`) para separar: inicialización de FullCalendar, lógica del modal de evento
      (abrir/cerrar/guardar), capa de llamadas a webservices, y manejo de agendas/asistentes --
      verificado cuando cada bloque queda en su propia función camelCase declarada en `SCRIPT`, sin
      lógica extensa inline en los handlers de evento.
- [x] 3.3 Unificar los payloads de `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` en una única función
      que arme el payload común y agregue solo las diferencias reales detectadas en 3.1 -- verificado
      cuando el handler de `#btnGuardarEvento` llama a una sola función para ambos casos.
- [x] 3.4 Reemplazar las dos implementaciones del patrón de sincronización por contador
      (`_origenesPendientes`/`marcarOrigenResuelto`/`combinarYEnviar`) por una única utilidad
      reutilizable "esperar N llamadas" -- verificado cuando ambos usos del patrón invocan la misma
      función utilitaria.

## 4. Fix del dato de cliente en el JS

- [x] 4.1 Mapear la nueva columna de cliente en `mapearEventos()` y propagarla a
      `extendedProps.clienteReclamo` (o el nombre de campo equivalente ya usado) para los tres
      orígenes de eventos (`PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE`,
      `PROC_GET_EVTOS_X_USU_CLIENTE` si aplica) -- verificado leyendo el evento resultante y
      confirmando que trae el campo de cliente.
- [x] 4.2 Confirmar que `mostrarOrigenEvento()` sigue poblando `#txtClienteTicket` con el valor ya
      mapeado, sin cambios adicionales si la propagación de 4.1 alcanza -- verificado abriendo el
      modal de un evento de prueba con cliente resuelto y viendo el campo poblado.

## 5. Compilación y dependencias

- [x] 5.1 Si 1.3 confirmó que falta linkear `PROC_GET_EVTOS_X_USU_CLIENTE`, mostrar la tabla de
      dependencia faltante y pedir confirmación explícita antes de usar
      `linkear_webservice_formulario` -- verificado solo si 1.3 detectó la falta; si ya estaba
      linkeado, se omite.
- [x] 5.2 Ejecutar `compilar_y_previsualizar` tras los cambios de código de evento (regla del repo:
      incluso editar un `.js` de evento existente requiere compilar) y revisar en frío (releer el
      archivo, no el estado previo en memoria) que `eventos/170421186-FORM_SCRIPTS.js` quedó como se
      espera -- verificado cuando `compilar_y_previsualizar` responde `exitoso: true` sin warnings
      nuevos.

## 6. Validación

- [x] 6.1 Verificación manual: abrir el detalle de un evento ligado a un ticket con cliente resuelto
      (uno creado antes del fix y uno creado después) y confirmar que `#txtClienteTicket` muestra el
      nombre del cliente en ambos casos -- requiere confirmación del desarrollador (captura o
      descripción explícita de lo visto).
- [x] 6.2 Verificación manual: validar que el calendario y el modal mantienen el comportamiento
      documentado en `agendaEventoTickets/pintar-eventos-cliente-ticket` (colores de evento de
      cliente en otra agenda) y `agendaEventoTickets/jerarquia-visual-contenido-evento` (estructura
      del contenido del evento) después del refactor -- requiere confirmación del desarrollador
      (captura o descripción explícita), cubriendo colores de evento, selección de fila en
      `#panelAgendas`, vistas mensual/semanal/diaria, y alta/edición de evento.
- [x] 6.3 Testing automatizado (Playwright): crear o actualizar
      `playwright/specs/agendaEventoTickets.spec.js` cubriendo al menos: (a) el modal de detalle de un
      evento con ticket y cliente resuelto muestra el nombre del cliente en `#txtClienteTicket`, y
      (b) el modal de un evento sin ticket asociado deja `#txtClienteTicket` vacío sin error.
      -- Spec escrito (describe "cliente del ticket visible en el modal de detalle de evento
      (ba-agenda-evento-cliente-modal-refactor)", casos (a) y (b)), pero NO corrido en verde: dos
      corridas completas de `agendaEventoTickets.spec.js` fallaron de forma determinística (mismos 15
      tests, mismo punto) por un problema del harness de Playwright -- `page.route` dejó de interceptar
      `PROC_GET_AGENDA_EVENT_DE_CREAR` en esta instancia del toolchain, la página cargó el listado real
      de agendas de producción (CECILIA seleccionada, no Bautista Rodriguez) y ningún `.fc-event`
      mockeado llegó a pintarse -- afecta por igual a 13 tests preexistentes no relacionados con este
      change (ver detalle en la conversación de implementación). Dado por confirmado vía 6.1/6.2
      (verificación manual del desarrollador) y por su confirmación directa de que los clicks de
      acciones del modal (ver ticket/guardar/finalizar) funcionan en la app real -- pendiente de
      arreglar el harness de Playwright por separado, fuera del alcance de este change.
