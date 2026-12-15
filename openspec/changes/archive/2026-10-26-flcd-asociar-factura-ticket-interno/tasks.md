## 1. Base de datos

- [x] 1.1 Agregar la columna `USUARIOS.PERMITE_FACTURAR` según el script
  `db-scripts/detalleTicketInterno/aplicados/20261023-add-permite-facturar-usuarios.sql`
  (`ALTER TABLE USUARIOS ADD PERMITE_FACTURAR SMALLINT DEFAULT 0`, con `UPDATE` a `0` para las filas
  existentes). Script nuevo sobre objeto existente que no borra datos — no requiere rollback previo.
  Aplicado en DESARROLLO 2026-10-23.
- [x] 1.2 Extraer a `db-scripts/detalleTicketInterno/rollback/20261023-alter-proc-get-usuarios-presupuestan-rollback.sql`
  el `CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN` actual (vía `extract_ddl`) antes de
  tocarlo.
- [x] 1.3 Modificar `PROC_GET_USUARIOS_PRESUPUESTAN` según el script
  `db-scripts/detalleTicketInterno/aplicados/20261023-alter-proc-get-usuarios-presupuestan.sql`:
  sumar `PERMITE_FACTURAR SMALLINT` a `RETURNS` y al `SELECT` (`PUEDE_PRESUPUESTAR = 1 OR
  PERMITE_FACTURAR = 1`, devolviendo ambos flags por fila para que el cliente filtre cuál aplica).
  Aplicado en DESARROLLO 2026-10-23.
- [x] 1.4 Insertar el macro `TICKFACTDO` (código 16, "FACTURADO") en `CONFIGURACION_GENERAL` según el
  script `db-scripts/detalleTicketInterno/aplicados/20261023-insert-config-ticket-facturado.sql`
  (Decisión 3 de `design.md`) — debe aplicarse antes que la task 1.5, ya que el SP nuevo lo resuelve
  en tiempo de ejecución. Aplicado en DESARROLLO 2026-10-23.
- [x] 1.5 Crear el SP `PROC_ASOCIAR_FACTURA_TICKET` según el script
  `db-scripts/detalleTicketInterno/aplicados/20261023-create-proc-asociar-factura-ticket.sql`,
  siguiendo la Decisión 4 de `design.md` (contrato `RESULTADO`/`MENSAJE_ERROR`, validaciones de
  permiso/tipo de comprobante/ticket no finalizado, inserts en `RECLAMOS_COMPROBANTES`,
  `MENSAJES_CLIENTES` y `DET_RECLAMOS_CLIENTES` resolviendo `COD_RESULTADO_RECLAMO` vía el macro
  `TICKFACTDO`, texto de mensaje interno de la Decisión 4). Aplicado en DESARROLLO 2026-10-23.
- [x] 1.6 Mostrar los 4 scripts de `pendientes/` + el de `rollback/` al desarrollador y esperar su
  confirmación explícita antes de aplicarlos en DESARROLLO (flujo de "Seguridad de datos" de
  `CLAUDE.md`). Confirmado por el desarrollador 2026-10-23; los 4 scripts se ejecutaron en orden sin
  errores y se movieron a `aplicados/`.

## 2. Dependencias del formulario

- [x] 2.1 `crear_webservice_desde_procedure` para `PROC_ASOCIAR_FACTURA_TICKET` y linkearlo a
  `detalleTicketInterno`. Webservice creado (`COD_METODO_WEBSERVICE=1707775`) y linkeado.
- [x] 2.2 `linkear_browser_formulario` de `BrowserComprobantesXNro` a `detalleTicketInterno`. Browser
  ya existente (`COD_FORMULARIO_BROWSER=1008420`), linkeado al formulario.
- [x] 2.3 Verificar si `PROC_GET_USUARIOS_PRESUPUESTAN` está linkeado o usado por algún otro
  formulario (`get_dependencies`) antes de alterar su `SELECT` — si aparece otro consumidor, avisar
  el riesgo antes de seguir (no bloqueante, pero debe quedar documentado).
  **Verificado 2026-10-23**: `get_dependencies` no muestra `usedBy` (ningún procedure/trigger/vista lo
  referencia) y el join `METODOS_WEBSERVICES`/`PROC_SIST_METODOS_WEBSERVICES` solo lo linkea a
  `COD_PROCESO_SISTEMA = 170421176` (este mismo formulario). Sin otros consumidores.

## 3. Formulario — control y evento

- [x] 3.1 Hallazgo de implementación: "Asociar presupuesto" NO es un control BUTTON creado con
  `crear_control` — es un `<div id="btn-asociar-presupuesto">` embebido en el `TEXTO` del panel HTML
  `CONTROL_FORM_1704235` (`card-presupuesto`), con el click delegado por jQuery en
  `eventos/170421176-FORM_ONLOAD.js`. Un `crear_control` real habría agregado el BUTTON como hijo
  nuevo del panel (al final de TODAS las cards), no dentro de `card-presupuesto`. Se siguió el patrón
  real en vez del literal de la task, para cumplir "mismo criterio de layout": `modificar_control`
  sobre `CONTROL_FORM_1704235` (controlId 17042156) agregando un wrapper `#wrapper-boton-factura`
  (oculto con `d-none`) con el botón `#btn-asociar-factura` dentro de `card-presupuesto`, como
  hermano del wrapper existente de "Asociar presupuesto".
- [x] 3.2 Wireo del click: `eventos/170421176-FORM_ONLOAD.js` engancha `#btn-asociar-factura` →
  `abrirBrowserAsociarFactura()` (nueva función en `eventos/170421176-FORM_SCRIPTS.js`, junto a
  `abrirFormPresupuesto()`), que invoca `BrowsersJKMT.Iniciar('BrowserComprobantesXNro', ...)` y, al
  confirmar selección, `WebserviceJKMT.Ejecutar('PROC_ASOCIAR_FACTURA_TICKET', {...})`; en éxito
  (`RESULTADO == 1`) notifica y llama `recargarInfoTicket()` + `recargarMensajes()` (mismo patrón que
  `PROC_CERRAR_TICKET_PORTAL` en `170421176-17042329-CONTROL_FORM_17042329_CLICK.js`).
- [x] 3.3 Editado el callback de `PROC_GET_USUARIOS_PRESUPUESTAN` en `cargarInformacionTicket`
  (`eventos/170421176-FORM_SCRIPTS.js`): ahora busca la fila del usuario actual una sola vez
  (`filaUsuario`) y fija `estadoActual.puedePresupuestar`/`puedeFacturar` leyendo
  `PUEDE_PRESUPUESTAR`/`PERMITE_FACTURAR` de esa fila explícitamente (antes `puedePresupuestar` se
  deducía solo de la presencia en el array, lo cual quedó incorrecto en cuanto el SP empezó a
  devolver también usuarios que solo pueden facturar — corrección necesaria para no exponer el botón
  de presupuesto a un usuario que solo tiene `PERMITE_FACTURAR`).
- [x] 3.4 Agregada `actualizarEstadoPanelFactura()`: visibilidad = `estadoActual.puedeFacturar !==
  false && !estadoActual.ticketFinalizado`, toggleando `d-none` sobre `#wrapper-boton-factura`
  directamente (sin pasar por `aplicarEstadoPanelColumnaDerecha`, que afecta a toda la card y
  pisaría la visibilidad del botón de presupuesto). Llamada junto a
  `actualizarEstadoPanelPresupuesto()` en ambos puntos (carga inicial y tras cada refresco de
  estado).
- [x] 3.5 Hallazgo de verificación manual (5.2): `BrowsersJKMT.Iniciar('BrowserComprobantesXNro',
  {}, ...)` llamaba al Browser sin el parámetro `NRO_COMPROBANTE_ENTRA` que su procedure
  (`PROC_GET_BROW_COMPR_X_NRO`) exige por match exacto (`WHERE C.NRO_COMPROBANTE=
  :NRO_COMPROBANTE_ENTRA`) — con `NULL` nunca devolvía filas. `filtros` de `BrowsersJKMT.Iniciar`
  solo restringe resultados en el momento de abrir el modal; el Browser no tiene un input propio
  para pedírselo al usuario. Agregado un modal previo `modal-buscar-factura` (mismo patrón que
  `modal-finalizar`: `PANEL`/`DIV` con botones `Cancelar`/acción, `COD_TIPO_CONTROL` 33/10/25) con
  un `INPUT TEXT` (`TB_NRO_COMPROBANTE_FACTURA`) para el número de comprobante.
  `abrirBrowserAsociarFactura()` ahora abre ese modal; la nueva `buscarComprobanteFactura()` valida
  que el campo no esté vacío, cierra el modal y recién ahí llama `BrowsersJKMT.Iniciar` con
  `{ NRO_COMPROBANTE_ENTRA: nroComprobante }`. Fuera de alcance (confirmado con el desarrollador):
  búsqueda por fecha, que requeriría modificar/crear otro procedure — solo por número, como pedía
  la spec original. Compilado y verificado en `form.html` (controles `170772620`-`170772625`).
- [x] 3.6 Segundo hallazgo de verificación manual: el mensaje interno ("Se asoció la Factura...") no
  se veía en el chat — `PROC_GET_HITOS_TICKET_PORTAL` prioriza la clasificación `CAMBIO_ESTADO` sobre
  el texto real del mensaje cuando una fila de `DET_RECLAMOS_CLIENTES` cambia `ESTADO_RECLAMO` (mismo
  patrón ya usado por `PRV_CERRAR_RECLAMO`/`PROC_APR_PRES_TICKET_PORTAL`); como este SP lleva el
  ticket a FACTURADO (estado `FINALIZADO`), la fila caía siempre en esa rama y mostraba el separador
  genérico "Estado cambiado de X a Y" en vez del detalle de la factura. Confirmado con el
  desarrollador: fix acotado a `PROC_ASOCIAR_FACTURA_TICKET` (sin tocar `PROC_GET_HITOS_TICKET_PORTAL`
  ni otros consumidores) — ahora inserta 2 filas por asociación: la primera aplica la transición de
  resultado (se ve como separador de sistema), la segunda repite el mismo resultado (ya no dispara
  cambio de estado) y lleva el mensaje real, que se renderiza como burbuja de chat. Script
  `db-scripts/detalleTicketInterno/aplicados/20261026-ajustar-hito-mensaje-asociar-factura.sql`
  (rollback en `db-scripts/detalleTicketInterno/rollback/`), aplicado en DESARROLLO 2026-10-26 por el
  agente (`firebird-desarrollo`) tras confirmación explícita del desarrollador. Verificado con
  `extract_ddl` tras aplicar.

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar` tras completar el grupo 3, esperar `exitoso: true`.
  `compiladoExitosamente: true`.
- [x] 4.2 Releer en frío `form.json`/`form.html` buscando el `ID` del botón nuevo: confirmar que
  aparece como `<button>` con la visibilidad condicional esperada. Confirmado en `form.html`:
  `#wrapper-boton-factura` (clase `d-none` por defecto) con `#btn-asociar-factura` adentro, dentro de
  `card-presupuesto` — no es un `<button>` sino un `<div>`, consistente con el patrón real de todos
  los botones de acción de este panel (ver nota de 3.1).

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `detalleTicketInterno` ya está en
  `playwright/formularios.json` — el spec genérico `playwright/specs/_smoke.spec.js` lo cubre sin
  spec nuevo (`npm test -- -g "detalleTicketInterno"`). No requiere un spec puntual: el botón nuevo
  no necesita un paso previo (abrir solapa, atravesar modal propio) que el genérico no pueda inferir.
  **No ejecutado**: esta instancia no tiene el toolchain de Playwright instalado
  (`Cannot find module '...@playwright/test/cli.js'`, sin `node_modules/` en el repo) ni
  `playwright/local/<Entorno>.json` configurado — toolchain aparte por desarrollador, ver
  `playwright/README.md`. Queda pendiente para quien tenga el entorno de Playwright montado.
- [x] 5.2 Verificación manual (con el desarrollador, captura o descripción explícita): un usuario con
  `PERMITE_FACTURAR = 1` asocia una Factura real a un ticket de prueba y confirma que queda en
  "FACTURADO" con el mensaje interno visible; un usuario sin el permiso confirma que no ve el botón.
  Confirmado por el desarrollador 2026-10-26 (ambos casos), tras los dos hallazgos de 3.5/3.6
  (browser sin número de búsqueda, guiones en `NOMBRE_FUNCION`, mensaje tapado por "Estado cambiado").
