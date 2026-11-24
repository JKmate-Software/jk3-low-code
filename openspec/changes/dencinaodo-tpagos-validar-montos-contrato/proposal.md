# Proposal

## Why

Cuando sube el precio de un contrato (`CONFIG_CUOTAS_PERIODICAS.IMPORTE`), la suscripción de TPago (Bancard) sigue cobrando el monto con el que se generó el link (`LINKS_TPAGOS.MONTO`). `TPAGO_EVENTO` busca el contrato por `F.IMPORTE = :AMOUNT`, así que el cobro con el monto viejo no coincide: queda como pago parcial o como `SALDOS_A_FAVOR`. Hoy esas diferencias se detectan a mano con una consulta (cuotas imputadas con comprobante `TPAGO` en los últimos 30 días) y no hay forma de corregir el monto en Bancard desde el sistema. En DESARROLLO, esa consulta ya muestra 24 contratos con diferencia (ampliando la ventana a 365 días, porque los datos terminan en abril de 2026), la mayoría por aumentos (105.000 contra 115.000, 135.000 contra 145.000).

## What Changes

- **Formulario nuevo `validar_montos_tpago`** (fuera de ABM):
  - lista solo los contratos cobrados por TPago en los últimos N días (30 por defecto) cuyo importe difiere del monto de la suscripción vigente del cliente;
  - permite seleccionar varias filas y actualizar el monto en Bancard.
- **Casos ambiguos**: si el cliente tiene más de un link de suscripción vigente, o un número de contratos activos distinto de uno, la fila se lista con el motivo y no se puede actualizar.
- **Acción nueva `ACTUALIZAR_MONTO` en la función externa `LINKS_TPAGOS`**:
  - usa `PUT .../links/update-subscription-link` de la API TPago v3.14, con `subscription_link_alias` y `attrs.amount`;
  - procesa un lote de ítems y devuelve el resultado de cada uno;
  - la generación de links y la reversa (`ACCION = "REVERSAR"`) no cambian.
- **Auditoría** de cada intento de actualización (quién, cuándo, monto anterior y nuevo, respuesta de Bancard) en una tabla nueva. Con éxito, `LINKS_TPAGOS.MONTO` queda con el monto nuevo.
- **Modo simulación** por macro, para probar en DESARROLLO sin llamar a Bancard.

## Capabilities

### New Capabilities

- `validar_montos_tpago/diferencias-monto-suscripcion`: listado de contratos cobrados por TPago cuyo importe no coincide con el monto de la suscripción vigente, con la marca de los casos que no se pueden actualizar y su motivo.
- `validar_montos_tpago/actualizacion-monto-suscripcion`: actualización en Bancard, por lote, del monto de las suscripciones seleccionadas. Incluye la revalidación en el servidor, el registro de auditoría de cada intento y el modo simulación.

### Modified Capabilities

(ninguna: la spec de `LINKS_TPAGOS` del change `dencinaodo-links-tpagos-reversa-pagos` todavía no está archivada, y este change no cambia sus requisitos. La acción nueva se agrega aparte de la generación y de la reversa)

## Impact

- **Código y formulario afectado**:
  - Formulario nuevo `validar_montos_tpago` (`JK3-ADA/Forms/<codProceso>-validar_montos_tpago/`), con el código de proceso que asigne `crear_formulario`.
  - Función externa `LINKS_TPAGOS` (`FUNCIONES_EXTERNAS`): agrega la acción `ACTUALIZAR_MONTO`. La trabaja y versiona el change en `openspec/changes/dencinaodo-tpagos-validar-montos-contrato/codigo/LINKS_TPAGOS.cs` y la publica el desarrollador desde el IDE JK3.
  - Cualquier pantalla que llame a `LINKS_TPAGOS` sin `ACCION` (generación) o con `"REVERSAR"` (formulario `abm/LINKS_TPAGOS`, 1119813980) no debe notar ningún cambio. Se verifica con un diff contra la versión base.
- **Tools MCP para el cambio estructural**:
  - formulario: `crear_formulario`, `crear_control`, `modificar_control`, `agregar_columna_grilla`, `crear_evento_control`, `crear_evento_columna_grilla` / `crear_evento_formulario`, `compilar_y_previsualizar`;
  - webservice: `crear_webservice_desde_procedure`, que también lo linkea.
- **Cambios de BD** (todos objetos nuevos, en `db-scripts/validar_montos_tpago/pendientes/`):
  - tabla `ACT_MONTOS_TPAGOS`, con `GEN_ACT_MONTOS_TPAGOS` y `TR_ACT_MONTOS_TPAGOS_BI`;
  - macro `TPAGACTSIM` en `CONFIGURACION_GENERAL`;
  - SPs `PROC_LIST_DIF_MONTOS_TPAGO`, `PROC_VAL_ACT_MONTO_TPAGO` y `PROC_INS_ACT_MONTO_TPAGO`.

  No se modifica ningún objeto existente. El único efecto sobre datos existentes es el `UPDATE` de `LINKS_TPAGOS.MONTO` que hace `PROC_INS_ACT_MONTO_TPAGO` tras una actualización exitosa.
- **Dependencias a declarar en `dependencias.json`** del formulario nuevo: el webservice `PROC_LIST_DIF_MONTOS_TPAGO`, que lo linkea `crear_webservice_desde_procedure`. La función externa `LINKS_TPAGOS` se invoca con `WebserviceJKMT.FuncionExterna`, igual que en `abm/LINKS_TPAGOS`.
- **Sistema externo**: Bancard/TPago. Una actualización exitosa cambia lo que se le cobra al cliente desde el próximo débito. No hay callback: el resultado llega solo en la respuesta del `PUT`.
- **Testing**: el formulario nuevo se agrega a `playwright/formularios.json` para el smoke genérico.
