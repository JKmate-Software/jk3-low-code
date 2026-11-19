## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/detalleTicketInterno/pendientes/flcd-fix-preseleccion-estado-info-ticket.sql`
      (`CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL`): agrega el campo de salida
      `COD_RESULTADO_RECLAMO_VIGENTE` (`D.COD_RESULTADO_RECLAMO` de la última fila de
      `DET_RECLAMOS_CLIENTES`). No cambia el campo `COD_ESTADO` existente. Rollback en
      `db-scripts/detalleTicketInterno/rollback/flcd-fix-preseleccion-estado-info-ticket-rollback.sql`.

## 2. Frontend

- [x] 2.1 Editar `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js`
      (evento ya existente, edición directa del `.js`, sin tool MCP de creación): reemplazar
      `JKSelectInstances['select-estado'].selectItem(datos.COD_ESTADO, datos.ESTADO)` por
      `JKSelectInstances['select-estado'].selectItem(datos.COD_RESULTADO_RECLAMO_VIGENTE, datos.ESTADO)`.
      Releer el archivo en frío contra el original para confirmar que no se perdió código.
      `abm/detalleTicket` no se toca: no tiene `select-estado` en su modal de edición.
- [x] 2.2 `compilar_y_previsualizar` en `abm/detalleTicketInterno`, y verificación en frío de
      `form.json`/`form.html` (buscar el `COD_PROCESO_SISTEMA` puntual, no listar el árbol completo).

## 3. Verificación

- [x] 3.1 Verificación manual: reproducir en DESARROLLO el caso del reclamo 74825 (ticket con
      `COD_ESTADO_RECLAMO` vigente cuyo valor numérico coincide con un `COD_RESULTADO_RECLAMO`
      distinto al vigente real) y confirmar que `select-estado`, al abrir el modal de edición, queda
      preseleccionado en el resultado vigente real (no en el que coincide numéricamente con el
      estado). Requiere confirmación explícita del desarrollador (captura o descripción de lo visto).
- [x] 3.2 Verificación manual: guardar el modal sin tocar el campo `select-estado` y confirmar que
      `PROC_INS_MEN_TICKET_PORTAL` recibe `P_NUEVO_COD_RESULTADO_RECLAMO` igual al resultado vigente
      del ticket (no se genera ningún hito de cambio de estado).
- [x] 3.3 Testing con Claude in Chrome: abrir `abm/detalleTicketInterno` sobre un ticket de prueba con
      el mismo desfasaje numérico (estado vigente cuyo `COD_ESTADO_RECLAMO` coincida con un
      `COD_RESULTADO_RECLAMO` distinto) y verificar visualmente que el combo "Estado" del modal de
      edición muestra el resultado correcto al abrir.

## 4. Testing automatizado (Playwright)

`abm/detalleTicketInterno` está cubierto por el ritual smoke genérico (`playwright/formularios.json` +
`playwright/specs/_smoke.spec.js`): no hace falta un spec nuevo, ya que este change no toca estructura
del formulario (controles/columnas/eventos nuevos), solo un campo de salida del procedure y el
contenido de un evento JS ya existente. Correr `npm test -- -g "detalleTicketInterno"` para confirmar
que el formulario sigue abriendo y respondiendo después de aplicar los cambios.
