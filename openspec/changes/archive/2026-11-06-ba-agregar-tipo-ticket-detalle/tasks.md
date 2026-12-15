## 1. Base de datos (requiere confirmación del desarrollador antes de aplicarse)

- [x] 1.1 Escribir el script `ALTER TABLE RECLAMOS ADD COD_TIPO_TICKET SMALLINT DEFAULT 9` (tipo
  `SMALLINT` para que coincida con `TIPOS_TICKET.COD_TIPO_TICKET`; default
  "OTRO / SIN DETERMINAR" a nivel de columna, para que cualquier INSERT futuro que no lo
  especifique caiga automáticamente en 9) + constraint `FK_RECLAMOS_TIPO_TICKET` (FK a
  `TIPOS_TICKET.COD_TIPO_TICKET`) + `UPDATE RECLAMOS SET COD_TIPO_TICKET = 9 WHERE
  COD_TIPO_TICKET IS NULL` (completa el histórico ya existente) en
  `db-scripts/detalleTicket/pendientes/<fecha>-agregar-cod-tipo-ticket-reclamos.sql` (no ejecutar
  directo contra la base). Verificar completitud leyendo el script escrito.
- [x] 1.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de
  ejecutarlo. Si el agente puede ejecutarlo (`query_database`), hacerlo recién tras la
  confirmación y mover el archivo a `db-scripts/detalleTicket/aplicados/<AAAAMMDD>-agregar-cod-tipo-ticket-reclamos.sql`.
  Si no puede, esperar a que el desarrollador confirme que lo aplicó él mismo antes de mover el
  archivo.

## 2. Procedure PROC_GET_INFO_TICKET_PORTAL (modificación, no creación)

- [x] 2.1 Escribir el script de modificación del cuerpo de `PROC_GET_INFO_TICKET_PORTAL` (agregar
  `JOIN`/subselect contra `TIPOS_TICKET` por `RECLAMOS.COD_TIPO_TICKET` para completar el
  parámetro de salida `TIPO_TICKET` ya declarado) en
  `db-scripts/detalleTicket/pendientes/<fecha>-completar-tipo-ticket-proc-get-info-ticket-portal.sql`.
  No se agrega ni renombra ningún parámetro (riesgo BAJO confirmado en proposal.md/Impact).
  Verificar que el script no agregue ningún parámetro nuevo al `RETURNS`.
- [x] 2.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de
  ejecutarlo; aplicar y mover a `aplicados/` con el mismo protocolo que la tarea 1.2.
- [x] 2.3 Tras aplicar, verificar con `query_database` (SELECT de prueba contra el procedure, o vía
  un webservice existente) que `TIPO_TICKET` devuelve el valor esperado para un ticket con
  `COD_TIPO_TICKET` cargado, y `"OTRO / SIN DETERMINAR"` para uno migrado por el default.

## 3. Formulario detalleTicketInterno (170421176)

- [x] 3.1 Crear el combo "Tipo Ticket" con `crear_control` (tipo `SELECT AJAX`, id sugerido
  `select-tipo-ticket`), cargado contra `TIPOS_TICKET` filtrando `ACTIVO = 1`, ubicado junto al
  combo existente `#select-tipo` ("Tipo Sistema") en el panel de edición. Verificar en
  `form.json` (tras compilar) que el control aparece con el `ID` esperado.
- [x] 3.2 Agregar una fila nueva "Tipo Ticket" al bloque HTML del panel "Información" (el mismo
  control que hoy tiene `<span id="tipo-ticket">`) con `modificar_control` sobre la propiedad
  `TEXTO`, usando un `id` nuevo que **no** colisione con `tipo-ticket` (ej.
  `tipo-ticket-catalogo`). Verificar en `form.html` (tras compilar) que el nuevo `<span>` aparece.
- [x] 3.3 En `170421176-FORM_ONLOAD.js`, agregar la precarga de `select-tipo-ticket` análoga a la
  de `select-tipo` (`JKSelectInstances['select-tipo-ticket'].selectItem(datos.COD_TIPO_TICKET,
  datos.TIPO_TICKET)`), usando el nuevo campo `COD_TIPO_TICKET`/`TIPO_TICKET` que devuelve
  `PROC_GET_INFO_TICKET_PORTAL`. NOTA: el procedure aplicado originalmente (tarea 2) no devolvía
  `COD_TIPO_TICKET` -- se detectó el gap al implementar esta tarea y se agregó con un script
  adicional confirmado por el desarrollador
  (`db-scripts/detalleTicket/aplicados/20261106-agregar-cod-tipo-ticket-returns-proc-get-info-ticket-portal.sql`).
- [x] 3.4 En `170421176-FORM_SCRIPTS.js` (`cargarInformacionTicket`), setear el nuevo `span` con
  `$("#tipo-ticket-catalogo").text(datos.TIPO_TICKET ?? "Sin tipo")`, igual patrón que el existente
  para `TIPO_SISTEMA`.
- [x] 3.5 En `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`, agregar la validación obligatoria de
  `#select-tipo-ticket` (mismo patrón que la validación existente de `#select-tipo`: `BSNotify`
  + focus + `return false`) y agregar `P_NUEVO_COD_TIPO_TICKET` a los parámetros enviados al
  webservice de guardado.
- [x] 3.6 Modificar el SP/webservice que invoca `BTN_GUARDAR_INFO_CLICK` para que reciba
  `P_NUEVO_COD_TIPO_TICKET` y actualice `RECLAMOS.COD_TIPO_TICKET` (vía script en
  `db-scripts/detalleTicket/pendientes/`, mismo protocolo de confirmación que las tareas 1 y 2 --
  no ejecutar DDL/UPDATE directo). El webservice real es `PROC_INS_MEN_TICKET_PORTAL` (no un SP
  nuevo), aplicado y confirmado por el desarrollador
  (`db-scripts/detalleTicket/aplicados/20261106-agregar-cod-tipo-ticket-proc-ins-men-ticket-portal.sql`).
  NOTA: el `ALTER PROCEDURE` dejó desactualizada la metadata del webservice JK3 del mismo nombre
  (`SSQL` y lista de parámetros no incluían `@P_NUEVO_COD_TIPO_TICKET`), causando
  `Dynamic SQL Error: Input parameter mismatch` al guardar -- se corrigió con `modificar_webservice`
  + `agregar_parametro_webservice` (ver design.md, "Webservice de guardado: sincronización de
  metadata tras ALTER PROCEDURE"). El desarrollador tuvo que tomar el webservice manualmente en el
  IDE JK3 antes de poder modificarlo (no hay tool MCP de checkout para webservices).
- [x] 3.7 Compilar con `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`)
  que el combo y el span nuevos están presentes con los IDs esperados. NOTA: el `DATASET` del combo
  quedó doble-codificado en base64 en el primer intento (pasé el SQL ya en base64 a `crear_control`,
  que lo vuelve a codificar) -- se corrigió pasando el SQL en texto plano vía `modificar_control`
  (ver design.md, nota en "Nuevo control de edición").

## 4. Formulario detalleTicket (170421168) -- REVERTIDO: Tipo de Ticket es información interna

**Decisión revisada en vivo con el desarrollador** (ver proposal.md): el Tipo de Ticket NO debe
mostrarse en `detalleTicket` (vista cliente) de ninguna forma. Las tasks 4.1-4.3 originales
(agregar visualización de solo lectura) se implementaron y luego se revirtieron -- se dejan
tachadas abajo con lo que se hizo en cada una, a modo de historial, y se agregan las tasks 4.4-4.6
que documentan la reversión real.

- [x] ~~4.1 Agregar una fila nueva "Tipo Ticket" al bloque HTML del panel "Información"~~ --
  implementado y revertido (ver 4.4).
- [x] ~~4.2 En `FORM_ONLOAD`/`FORM_SCRIPTS` de `170421168-detalleTicket`, setear el nuevo `span`~~ --
  implementado y revertido (ver 4.5).
- [x] ~~4.3 Compilar y verificar que el nuevo `span` de solo lectura está presente~~ -- se verificó
  en su momento; luego se recompiló tras revertir (ver 4.6).
- [x] 4.4 Revertir `modificar_control` sobre el control `1704235` (panel "Información"): quitar la
  fila "Tipo Ticket"/`span#tipo-ticket-catalogo` agregada en 4.1, dejando el bloque HTML igual al
  original (sin esa fila).
- [x] 4.5 Revertir la línea `$("#tipo-ticket-catalogo").text(...)` agregada en
  `170421168-FORM_SCRIPTS.js` (`cargarInformacionTicket`).
- [x] 4.6 Compilar con `compilar_y_previsualizar` y verificar en frío (`form.html`) que
  `#tipo-ticket-catalogo` ya no existe en este formulario.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `playwright/specs/detalleTicket.spec.js`: se escribieron primero 3 tests cubriendo
  visualización de solo lectura (alineados con las tasks 4.1-4.3 originales), y tras la reversión
  de la sección 4 se reemplazaron por un único test
  (`test.describe('Tipo Ticket: no se muestra en la vista cliente (información interna)')`) que
  confirma que ni el `span` ni ningún combo existen en este formulario. Corrido con el toolchain
  externo (`--grep "Tipo Ticket"`, 1 test, pasa).
- [x] 5.2 Actualizar/crear `playwright/specs/detalleTicketInterno.spec.js` cubriendo los mismos
  casos que 5.1 para `BTN_GUARDAR_INFO_CLICK`, más el caso de guardado exitoso verificando que
  `COD_TIPO_TICKET` persiste. Se ajustaron además los dos tests de regresión preexistentes que
  hacían click en `#btn-guardar-info` (líneas ~1029 y ~1067) agregando `COD_TIPO_TICKET`/
  `TIPO_TICKET` al mock de `PROC_GET_INFO_TICKET_PORTAL`, porque la nueva validación obligatoria
  los hubiera roto. Corrido con el toolchain externo (`--grep "Tipo Ticket"`, 6 tests, todos pasan
  tras corregir dos mocks propios que usaban `COD_ESTADO` en vez de `RESULTADO`/
  `COD_RESULTADO_RECLAMO_VIGENTE` para precargar `#select-estado`).

NOTA sobre flake de entorno detectada durante 5.1: al correr `detalleTicket.spec.js` aparece de
forma intermitente una navegación espuria a `/abm/agendaEventoTickets` que rompe cualquier
aserción que tarde ~5s en resolver. Se confirmó que es un problema de entorno preexistente, no
introducido por este change, reproduciéndolo con un test ya existente y no tocado
(`el badge de estado y el de prioridad resuelven...`, línea ~350) -- queda fuera de alcance de este
change arreglarlo.

## 6. Verificación manual

- [x] 6.1 Con el desarrollador: confirmar visualmente (captura o descripción) que
  `detalleTicketInterno` muestra correctamente "Tipo Sistema" y "Tipo Ticket" sin solaparse ni
  confundirse visualmente, que el combo nuevo no rompe el layout existente
  (`RESPONSIVE`/Bootstrap), y que `detalleTicket` (vista cliente) NO muestra el Tipo de Ticket en
  ninguna forma. Confirmado por el desarrollador.
