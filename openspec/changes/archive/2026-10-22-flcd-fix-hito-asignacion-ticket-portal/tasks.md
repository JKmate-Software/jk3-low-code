## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/detalleTicketInterno/pendientes/flcd-fix-hito-asignacion-alter-tabla.sql`
      (`ALTER TABLE DET_RECLAMOS_CLIENTES ADD TIPO_HITO VARCHAR(30)`): columna nueva, aditiva y
      nullable. Sin rollback aparte (el `DROP` inverso está en el encabezado del propio script). Debe
      aplicarse antes que 1.2 y 1.3, que ya la usan.
- [x] 1.2 Aplicar `db-scripts/detalleTicketInterno/pendientes/flcd-fix-hito-asignacion-proc-ins-men.sql`
      (`CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL`): graba `TIPO_HITO` explícito
      (`CAMBIO_PRIORIDAD`, `CAMBIO_TIPO_SISTEMA`) en los hitos sintéticos existentes, y agrega el hito
      propio de reasignación de responsable ("Ticket asignado a X", `TIPO_HITO = 'ASIGNACION'"),
      comparando contra el destino vigente antes de la acción. Rollback en
      `db-scripts/detalleTicketInterno/rollback/flcd-fix-hito-asignacion-proc-ins-men-rollback.sql`.
- [x] 1.3 Aplicar `db-scripts/detalleTicketInterno/pendientes/flcd-fix-hito-asignacion-proc-get-hitos.sql`
      (`CREATE OR ALTER PROCEDURE PROC_GET_HITOS_TICKET_PORTAL`): reemplaza la heurística de comparar
      `COD_USUARIO_DESTINO` entre filas y el parseo de texto (`MENSAJE STARTING WITH`) por una lectura
      directa de `DET_RECLAMOS_CLIENTES.TIPO_HITO`. Rollback en
      `db-scripts/detalleTicketInterno/rollback/flcd-fix-hito-asignacion-proc-get-hitos-rollback.sql`.

## 2. Frontend

- [x] 2.1 Editar `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
      (evento ya existente, edición directa del `.js`, sin tool MCP de creación): en
      `construirElementosHito`, reemplazar
      `hito.TIPO_HITO === 'ASIGNACION' || hito.TIPO_HITO === 'CAMBIO_ESTADO'` por
      `hito.ES_HITO_SISTEMA === 1`. Releer el archivo en frío contra el original para confirmar que no
      se perdió código.
- [x] 2.2 Mismo cambio en
      `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`.
- [x] 2.3 `compilar_y_previsualizar` en `abm/detalleTicketInterno` y en `abm/detalleTicket`, y
      verificación en frío de `form.json`/`form.html` de cada uno (buscar el `COD_PROCESO_SISTEMA`
      puntual, no listar el árbol completo).

## 3. Verificación

- [x] 3.1 Verificación manual: reproducir en DESARROLLO el caso del reclamo 74824 (cambiar prioridad
      y reasignar responsable en la misma acción vía `PROC_INS_MEN_TICKET_PORTAL`, con y sin
      `P_MENSAJE`) y confirmar con `PROC_GET_HITOS_TICKET_PORTAL` que cada hito queda clasificado por
      separado (`CAMBIO_PRIORIDAD` y `ASIGNACION` en filas distintas, sin perder ninguna). Requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto).
- [x] 3.2 Verificación manual: repetir el caso con `P_ES_COTIZACION_INTERNA = 1` y confirmar que NO
      se genera ninguna fila con `TIPO_HITO = 'ASIGNACION'`.
- [x] 3.3 Testing con Claude in Chrome: abrir `abm/detalleTicketInterno` sobre el reclamo 74824 (o un
      ticket de prueba equivalente nuevo) y verificar visualmente en el hilo principal que: (a) el
      cambio de prioridad ya no aparece como "Ticket asignado a...", (b) el cambio de prioridad y el
      de tipo de sistema (si se prueba) ahora sí aparecen como hito de sistema en el hilo principal
      (antes no aparecían en absoluto).
- [x] 3.4 Repetir 3.3 en `abm/detalleTicket`.

## 4. Testing automatizado (Playwright)

`abm/detalleTicketInterno` y `abm/detalleTicket` están cubiertos por el ritual smoke genérico
(`playwright/formularios.json` + `playwright/specs/_smoke.spec.js`): no hace falta un spec nuevo, ya
que este change no toca estructura del formulario (controles/columnas/eventos nuevos), solo lógica
interna de los dos procedures y el contenido de un evento JS ya existente en cada formulario. Correr
`npm test -- -g "detalleTicketInterno"` (y `-g "detalleTicket"`) para confirmar que ambos formularios
siguen abriendo y respondiendo después de aplicar los cambios.
