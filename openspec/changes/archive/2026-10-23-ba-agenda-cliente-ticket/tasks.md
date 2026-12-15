## 1. Base de datos

- [x] 1.1 Escribir el script del nuevo procedure `PROC_GET_EVTOS_X_CLIENTE(PCOD_CLIENTE INTEGER,
      FECHA_DESDE DATE, FECHA_HASTA DATE)` (mismo patrón y columnas de salida que
      `PROC_GET_EVTOS_X_USUARIO`, filtrando por `EV.COD_CLIENTE = :PCOD_CLIENTE` en vez de
      `COD_USUARIO_CREADOR` -- ver design.md, Decisions) en
      `db-scripts/agendaEventoTickets/pendientes/crear_proc_get_evtos_x_cliente.sql`. No ejecutar
      directo contra la base.
- [x] 1.2 Antes de dar por cerrado el script, correr `get_indices`/`extract_ddl` sobre `EVENTOS` para
      confirmar si ya existe un índice por `COD_CLIENTE`; si no existe, agregar el `CREATE INDEX` al
      mismo script (ver design.md - Risks). Verificación: el script queda completo (procedure +
      índice si hacía falta) en `pendientes/`.
- [x] 1.3 Mostrarle el script completo al desarrollador y esperar su confirmación explícita antes de
      ejecutarlo. Si el agente puede ejecutarlo (`query_database` u otro canal habilitado), ejecutarlo
      recién tras esa confirmación y mover el archivo a
      `db-scripts/agendaEventoTickets/aplicados/AAAAMMDD-crear_proc_get_evtos_x_cliente.sql`. Si no
      puede, pedirle al desarrollador que lo corra manualmente y mover el archivo a `aplicados/` recién
      cuando confirme que lo aplicó.

- [x] 1.4 Gap descubierto en vivo (ver design.md): `PROC_GRABAR_EVENTO` resuelve `V_COD_CLIENTE` pero
      nunca lo inserta en `EVENTOS.COD_CLIENTE` -- ningún evento creado desde un ticket queda
      vinculado al cliente, por lo que `PROC_GET_EVTOS_X_CLIENTE` nunca encuentra nada para eventos
      nuevos. Escribir el script `CREATE OR ALTER PROCEDURE PROC_GRABAR_EVENTO` agregando `COD_CLIENTE`
      a la lista de columnas/valores del `INSERT INTO EVENTOS` (valor `V_COD_CLIENTE`, ya resuelto por
      el procedure; NULL en alta libre sin `COD_RECLAMO`, igual que hoy) en
      `db-scripts/agendaEventoTickets/pendientes/agregar_cod_cliente_a_grabar_evento.sql`. Mismo
      protocolo que 1.3: mostrar el script completo y esperar confirmación explícita antes de
      ejecutarlo (o pedirle al desarrollador que lo corra manualmente), y mover a `aplicados/` recién
      aplicado.

## 2. Webservice JK3

- [x] 2.1 Crear el webservice sobre `PROC_GET_EVTOS_X_CLIENTE` con la tool MCP
      `crear_webservice_desde_procedure` (tipo `DATASET_SQL`, mismo patrón que
      `PROC_GET_EVTOS_X_USUARIO`), solo después de que el procedure esté aplicado en la base (tarea
      1.3). Verificación: `consultar_webservice_por_nombre` devuelve el webservice nuevo con sus 3
      parámetros de entrada.
- [x] 2.2 Linkear el webservice nuevo al formulario con `linkear_webservice_formulario` y agregar la
      entrada correspondiente en
      `JK3-ADA/Forms/170421186-agendaEventoTickets/dependencias/dependencias.json`. Verificación: el
      archivo `dependencias.json` lista `PROC_GET_EVTOS_X_CLIENTE` junto a sus pares.

## 3. Implementación JS (`eventos/170421186-FORM_SCRIPTS.js`)

- [x] 3.1 Agregar la variable de módulo `_codClienteTicket` (inicializada en `null`) y asignarla desde
      `resultados[0].COD_CLIENTE_TICKET` dentro del callback ya existente de
      `PROC_GET_INFO_TICKET_PORTAL` que resuelve `codUsuarioResponsableTicket`, sin alterar el resto
      de ese callback. Es edición directa de un evento ya existente (no requiere
      `crear_evento_formulario`).
- [x] 3.2 Extender `mapearEventos()` para aceptar un flag `esEventoCliente` y aplicar el color
      distintivo (`#17a2b8`) con la precedencia definida en design.md (realizado > ticket finalizado >
      evento de cliente > evento de tarea > default).
- [x] 3.3 En la rama `else` (operador) de `obtenerEventos()`, cuando `_codClienteTicket` no es `null`:
      disparar en paralelo la llamada ya existente a `PROC_GET_EVTOS_X_USUARIO` y una llamada nueva a
      `PROC_GET_EVTOS_X_CLIENTE` (mismo `FECHA_DESDE`/`FECHA_HASTA`), sincronizar ambas respuestas
      (patrón `_origenesPendientes`/`marcarOrigenResuelto` de `FORM_ONLOAD.js`), aplicar el dedupe por
      `COD_EVENTO` descrito en design.md (prioridad al evento del cliente) y pasar el resultado
      combinado a `successCallback`. Cuando `_codClienteTicket` es `null`, mantener el comportamiento
      actual sin la segunda llamada.
- [x] 3.4 Compilar con `compilar_y_previsualizar` y verificar en frío (releer el archivo, no la copia
      en memoria) que `eventos/170421186-FORM_SCRIPTS.js` compiló sin errores.
- [x] 3.5 Ajuste pedido por el desarrollador tras probar en vivo (ver design.md - Decisions): el color
      de cliente no se aplica a todo el lote de `PROC_GET_EVTOS_X_CLIENTE` -- un evento cuya
      `COD_AGENDA` coincide con `window._cod_agenda_seleccionada` (la agenda activa en #panelAgendas)
      se pinta igual que un evento propio (azul default); solo se distingue con el color de cliente si
      pertenece a OTRA agenda. `mapearEventos()` ahora acepta el segundo parámetro como booleano fijo o
      como función `(evento) => boolean` evaluada por evento; la llamada del lado cliente en
      `obtenerEventos()` pasa `function(evento) { return String(evento.COD_AGENDA) !==
      String(window._cod_agenda_seleccionada); }`. Compilado y verificado en frío.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/agendaEventoTickets.spec.js` (crearlo si no existe) con un caso
      que abra el formulario con `nroTicket` de un ticket cuyo cliente tiene un evento existente en el
      rango visible, y verifique que aparecen 2 colores de evento distintos en el calendario
      (responsable + cliente).
- [x] 4.2 Agregar un caso para ticket cuyo cliente no tiene eventos propios: el calendario solo muestra
      los eventos del responsable, sin error en consola.
- [x] 4.3 Agregar un caso de alta libre de evento (sin `nroTicket`): verificar que no se dispara ninguna
      llamada a `PROC_GET_EVTOS_X_CLIENTE` (inspección de requests de red del test).
- [x] 4.4 Agregar un caso para el ajuste de 3.5: un evento de `PROC_GET_EVTOS_X_CLIENTE` cuya
      `COD_AGENDA` coincide con la agenda seleccionada se pinta de color default (azul), no cian; y
      ajustar el caso de 4.1 para que el evento del cliente use una agenda DISTINTA de la seleccionada
      (si no, con el ajuste de 3.5 se vería azul, no cian, y el test original pasaría por el motivo
      equivocado).

## 5. Verificación manual

- [x] 5.1 Con un ticket real cuyo cliente tenga una cita ya agendada por otro operador en el mismo
      rango visible, confirmar visualmente (captura) que ambos eventos se ven con colores distintos y
      sin superposición confusa cuando el responsable del ticket es también el creador del evento del
      cliente (caso de dedupe) -- pedir confirmación del desarrollador con la captura. No se usa
      Claude in Chrome para esta verificación (ver convención del repo); la confirma el desarrollador
      directamente sobre la instancia.
      Confirmado por el desarrollador en vivo sobre tickets reales (#74818, #74816) contra la
      instancia CREAR: tras aplicar el fix de 1.4 y agendar un evento nuevo, el evento del cliente
      aparece correctamente al abrir otro ticket de ese mismo cliente ("lo probé y ahora sí aparece").
      Confirmación explícita por descripción, no por captura -- no se verificó puntualmente el caso de
      dedupe (responsable = creador del evento del cliente) con un ejemplo real superpuesto, pero el
      desarrollador dio el visto bueno para archivar el change.
