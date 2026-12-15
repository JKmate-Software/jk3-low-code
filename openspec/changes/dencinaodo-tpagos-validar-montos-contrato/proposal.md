# Proposal

## Why

Cuando sube el precio de un contrato (`CONFIG_CUOTAS_PERIODICAS.IMPORTE`), la suscripción de TPago (Bancard) sigue cobrando el monto con el que se generó el link (`LINKS_TPAGOS.MONTO`). `TPAGO_EVENTO` busca el contrato por `F.IMPORTE = :AMOUNT`, así que el cobro con el monto viejo no coincide: queda como pago parcial o como `SALDOS_A_FAVOR`. Hoy esas diferencias se detectan a mano con una consulta (cuotas imputadas con comprobante `TPAGO` en los últimos 30 días) y no hay forma de corregir el monto en Bancard desde el sistema. En DESARROLLO, esa consulta ya muestra 24 contratos con diferencia (ampliando la ventana a 365 días, porque los datos terminan en abril de 2026), la mayoría por aumentos (105.000 contra 115.000, 135.000 contra 145.000).

## What Changes

- **Solapa nueva "Diferencias de monto" en el formulario existente `abm/LINKS_TPAGOS`** (1119813980). No se crea un formulario nuevo: el formulario pasa a tener dos solapas, "Links", con todo lo que tiene hoy y sin cambios de comportamiento, y "Diferencias de monto". La solapa nueva:
  - lista en una grilla solo los contratos cobrados por TPago en los últimos N días (30 por defecto) cuyo importe difiere del monto de la suscripción vigente del cliente;
  - permite seleccionar varias filas y actualizar el monto en Bancard, confirmando en una barra dentro de la misma solapa, sin modal.
- **El monto de referencia es el que Bancard debita, no el del sistema.** `LINKS_TPAGOS.MONTO` no está bien actualizado, así que al buscar la solapa consulta automáticamente a Bancard (`GET subscribers_report/{link_alias}`), en segundo plano, y guarda el resultado en una tabla nueva `BANCARD_MONTOS_TPAGOS`. La grilla muestra monto del sistema, monto real de Bancard, importe del contrato y la diferencia contra Bancard. El cruce es solo contra Bancard, nunca contra el monto del sistema: una suscripción sin monto de Bancard (sin consultar o con error) se lista bloqueada y sin diferencia.
- **Casos ambiguos**: si el cliente tiene más de un link de suscripción vigente, o un número de contratos activos distinto de uno, la fila se lista con el motivo y no se puede actualizar.
- **Acción nueva `ACTUALIZAR_MONTO` en la función externa `LINKS_TPAGOS`**:
  - usa `PUT .../links/update-subscription-link` de la API TPago v3.14, con `subscription_link_alias` y `attrs.amount`;
  - procesa un lote de ítems y devuelve el resultado de cada uno;
  - la generación de links y la reversa (`ACCION = "REVERSAR"`) no cambian.
- **Auditoría** de cada intento de actualización (quién, cuándo, monto anterior y nuevo, respuesta de Bancard) en una tabla nueva. Con éxito, `LINKS_TPAGOS.MONTO` queda con el monto nuevo.
- **Modo simulación** por macro, para probar en DESARROLLO sin llamar a Bancard.

## Capabilities

### New Capabilities

- `LINKS_TPAGOS/diferencias-monto-suscripcion`: listado de contratos cobrados por TPago cuyo importe no coincide con el monto de la suscripción vigente, con la marca de los casos que no se pueden actualizar y su motivo.
- `LINKS_TPAGOS/actualizacion-monto-suscripcion`: actualización en Bancard, por lote, del monto de las suscripciones seleccionadas. Incluye la revalidación en el servidor, el registro de auditoría de cada intento y el modo simulación.

### Modified Capabilities

(ninguna: `LINKS_TPAGOS/reversa-pagos` e `identificador-pago-callback`, del change `dencinaodo-links-tpagos-reversa-pagos`, todavía no están archivadas, y este change no cambia sus requisitos. La acción nueva y la solapa se agregan aparte de la generación, el detalle, la reversa y los reintentos)

## Impact

- **Código y formulario afectado**:
  - Formulario existente `abm/LINKS_TPAGOS` (1119813980, `JK3-ADA/Forms/1119813980-LINKS_TPAGOS/`):
    - un `TABCONTAINER` con dos `TABPANEL`;
    - los controles raíz visibles de hoy (filtros, botones `BTNBUSCAR` / Reintentar / Agregar, `GRILLALINK` y el DIV de Exportar) se mueven a la solapa "Links", sin cambiar sus IDs ni sus eventos. Los cuatro modales (`MODALAGREGAR`, `MODAL_DETALLE`, `MODAL_REINTENTOS`, `MODAL_REVERSA`) quedan en la raíz;
    - controles nuevos en la solapa "Diferencias de monto";
    - funciones nuevas en `FORM_SCRIPTS`. Se edita con el código completo y se relee contra el original, porque ya contiene la generación, el detalle, la reversa y los reintentos.
  - Función externa `LINKS_TPAGOS` (`FUNCIONES_EXTERNAS`): agrega la acción `ACTUALIZAR_MONTO`. La trabaja y versiona el change en `openspec/changes/dencinaodo-tpagos-validar-montos-contrato/codigo/LINKS_TPAGOS.cs` y la publica el desarrollador desde el IDE JK3.
  - Lo que ya hace `abm/LINKS_TPAGOS` (generar links, detalle, reversa, reintentos, exportar) no debe notar ningún cambio, ni en la función externa (diff contra la versión base) ni en la pantalla (regresión manual después de mover los controles).
- **Tools MCP para el cambio estructural**:
  - formulario: `crear_control` (`TABCONTAINER` 12, `TABPANEL` 13, controles de la solapa nueva), `mover_control` (controles existentes a la solapa "Links"), `modificar_control`, `agregar_columna_grilla`, `crear_evento_control`, `compilar_y_previsualizar`. `FORM_SCRIPTS` y `ONPINTARCELDA` se editan sobre el `.js` existente;
  - webservice: `crear_webservice_desde_procedure`, que también lo linkea a 1119813980.
- **Monto real de Bancard (design.md D10):** tabla nueva `BANCARD_MONTOS_TPAGOS`, SPs nuevos `PROC_LIST_CAND_BANCARD_TPAGO` y `PROC_SET_MONTO_BANCARD_TPAGO`, y se modifican (con respaldo en `rollback/`) `PRV_GET_CTX_MONTO_TPAGO`, `PROC_VAL_ACT_MONTO_TPAGO`, `PROC_LIST_DIF_MONTOS_TPAGO` y `PROC_SET_ACT_MONTO_TPAGO_FIN`, todos de este mismo change. La función externa `LINKS_TPAGOS` suma la acción `CONSULTAR_BANCARD`.
- **Cambios de BD** (todos objetos nuevos, ya aplicados en DESARROLLO el 2026-11-24, en `db-scripts/validar_montos_tpago/aplicados/`):
  - tabla `ACT_MONTOS_TPAGOS`, con `GEN_ACT_MONTOS_TPAGOS` y `TR_ACT_MONTOS_TPAGOS_BI`;
  - macro `TPAGACTSIM` en `CONFIGURACION_GENERAL`;
  - SPs `PROC_LIST_DIF_MONTOS_TPAGO`, `PROC_VAL_ACT_MONTO_TPAGO` y `PROC_INS_ACT_MONTO_TPAGO`.

  No se modifica ningún objeto existente. El único efecto sobre datos existentes es el `UPDATE` de `LINKS_TPAGOS.MONTO` que hace `PROC_INS_ACT_MONTO_TPAGO` tras una actualización exitosa.
- **Dependencias a declarar en `dependencias.json`** de `abm/LINKS_TPAGOS`: el webservice `PROC_LIST_DIF_MONTOS_TPAGO`, que lo linkea `crear_webservice_desde_procedure`. La función externa `LINKS_TPAGOS` ya se invoca desde ese formulario con `WebserviceJKMT.FuncionExterna`.
- **Sistema externo**: Bancard/TPago. Una actualización exitosa cambia lo que se le cobra al cliente desde el próximo débito. No hay callback: el resultado llega solo en la respuesta del `PUT`.
- **Testing**: `abm/LINKS_TPAGOS` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre sin cambios en el manifiesto.
- **Carpeta de scripts**: los scripts quedan en `db-scripts/validar_montos_tpago/`, porque se aplicaron antes de mover la pantalla. No se renombra para no perder la trazabilidad de `aplicados/`.
