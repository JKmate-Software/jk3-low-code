## 1. Base de datos

- [x] 1.1 Extraer el estado actual de `PROC_GET_INFO_TICKET_PORTAL` a
      `db-scripts/detalleTicketInterno/rollback/20261026-agregar-resultado-info-ticket-rollback.sql`
      (DDL completo previo, ya relevado en `design.md`/`proposal.md`).
- [x] 1.2 Escribir `db-scripts/detalleTicketInterno/pendientes/20261026-agregar-resultado-info-ticket.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL`: agregar `RESULTADO VARCHAR(100)`
      a `RETURNS`, agregar `RR.DESCRIPCION` al `SELECT FIRST 1` y `:RESULTADO` al `INTO`, sin tocar
      ninguna columna/campo existente del SP.

## 2. Formulario — panel Información

- [x] 2.1 Con `modificar_control` sobre `CONTROL_FORM_1704235` (panel info,
      `abm/detalleTicketInterno`): en la fila de estado (sin crear un `<div>` nuevo), reemplazar el
      único label+valor por dos pares `<span>` con `justify-content-between` entre ellos —
      `<span class="text-secondary">Estado: <span class="badge" id="estado-ticket">-</span></span>`
      a la izquierda y `<span class="text-secondary">Accion: <span id="accion-ticket"></span></span>`
      a la derecha (ajustado tras validación visual del desarrollador, ver `design.md`). No tocar las
      demás filas de la card.
- [x] 2.2 En `eventos/170421176-FORM_SCRIPTS.js`, junto a
      `aplicarBadgeEstado("#estado-ticket", datos.ESTADO);` (~línea 135), agregar el seteo del nuevo
      span a partir de `datos.RESULTADO`: `$("#accion-ticket").text(datos.RESULTADO || "");`,
      tratando `null`/ausente como cadena vacía. No modificar `aplicarBadgeEstado`.
- [x] 2.3 `compilar_y_previsualizar(170421176)`, esperar `exitoso: true`, y verificar en frío
      (releyendo `form.json`/`form.html`) que el control `CONTROL_FORM_1704235` tiene el HTML nuevo
      y que el resto de las filas del panel no cambiaron.

## 3. Aplicación del script de BD

- [x] 3.1 Mostrar al programador el contenido de
      `db-scripts/detalleTicketInterno/pendientes/20261026-agregar-resultado-info-ticket.sql` y
      esperar confirmación explícita antes de aplicarlo en DESARROLLO (flujo estándar de
      `db-scripts/README.md`).
- [x] 3.2 Tras aplicarse (por el agente vía `firebird-desarrollo` o manualmente por el
      desarrollador), mover el script a
      `db-scripts/detalleTicketInterno/aplicados/20261026-agregar-resultado-info-ticket.sql` con
      encabezado de trazabilidad.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 `abm/detalleTicketInterno` ya figura en `playwright/formularios.json` — el smoke genérico
      (`playwright/specs/_smoke.spec.js`) ya cubre que el formulario abre y sus controles responden;
      no hace falta escribir un spec nuevo. Correr `npm test -- -g "detalleTicketInterno"` dentro de
      `playwright/` (sin `npm install` ahí) para confirmar que sigue en verde tras el cambio.

## 5. Verificación manual

- [x] 5.1 Abrir el detalle de un ticket con resultado vigente activo y confirmar visualmente
      (captura o descripción explícita) que el renglón muestra "Estado: " con el badge coloreado
      igual que antes y "Accion: " con el resultado vigente, en la misma fila. Confirmado por el
      desarrollador (2026-10-26, tras un ajuste de layout sobre la primera versión).
