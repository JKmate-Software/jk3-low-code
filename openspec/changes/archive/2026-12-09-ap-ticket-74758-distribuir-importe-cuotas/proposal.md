**Tarea JKmate:** #7144 -- Imputación y facturación: distribuir automáticamente el importe de "Cancela" entre las cuotas siguientes
**Ticket JKmate:** #74758 -- imputacion automatica o parcial en web

# Proposal

## Why

En Imputación y Facturación de Cuotas JK3 (`abm/imputyfacturacion`), el operador que recibe un pago por un
importe dado (efectivo, transferencia o un cheque cuyo importe no se puede cambiar) tiene que cuadrar cuota
por cuota a mano hasta llegar a ese importe. La versión desktop (Delphi) lo resuelve sola: el excedente
cargado en "Cancela" se reparte en las cuotas siguientes. El cliente (Inmobiliaria de Cortés, Honduras)
pide lo mismo en la web; además, cuando el importe supera la deuda seleccionable, el sobrante tiene que
quedar como saldo a favor del cliente en el mismo cobro, porque hoy la grabación lo rechaza.

## What Changes

- Nuevo control **"Importe recibido"** en el panel de totales: al cargarlo, se limpia la selección y el
  importe se reparte entre las cuotas de la grilla `GRILLACUOTAS`, de la más vieja a la más nueva por
  `FECHA_VENCIMIENTO`, cruzando créditos/configuraciones; la última cuota alcanzada puede quedar con pago
  parcial. Vacío = comportamiento actual.
- **Excedente en "Cancela"** (columna `CANCELA`, `CONTROL_GRID_11096_16`): si el operador carga en una cuota
  más que su total, la cuota queda por su total y el excedente sigue en las cuotas siguientes por
  vencimiento (mismo criterio y misma rutina).
- **Saldo a favor**: en ambos casos, lo que sobra después de cancelar todas las cuotas se muestra en un nuevo
  control "Saldo a favor" y, al grabar, queda registrado como saldo a favor del cliente asociado al
  movimiento de fondos del cobro. Con el importe cargado, cualquier cambio manual (tildar, destildar,
  editar `CANCELA`) recalcula saldo a favor = importe − total a cancelar; si da negativo no se puede grabar.
- El movimiento de fondos del cobro se abre por el importe recibido (total de cuotas + saldo a favor), no
  solo por el total de cuotas.
- No se combina con el uso de un saldo a favor existente (`BtnPagoCuenta`): si hay uno seleccionado, el
  importe recibido y el reparto quedan deshabilitados.
- `PROC_PROCESAR_PAGOS_YF` acepta un parámetro nuevo opcional `IMPORTE_SALDO_A_FAVOR` (default 0): la
  validación del total del movimiento pasa a comparar contra Σ `CANCELA` + `IMPORTE_SALDO_A_FAVOR`, y
  después de grabar el movimiento registra el saldo a favor con `PROC_INSERTA_SALDO_A_FAVOR`.
- **Requisito previo**: aplicar en la base local los scripts 32, 38, 85 y 89 del repositorio central de
  migraciones (todos tocan `PROC_PROCESAR_PAGOS_YF`) antes de aplicar el script de este change.

## Capabilities

### New Capabilities
- `imputyfacturacion/distribucion-importe-cuotas`: reparto automático de un importe (campo "Importe
  recibido" o excedente de "Cancela") entre las cuotas, de la más vieja a la más nueva, y cálculo del
  saldo a favor resultante en pantalla.
- `imputyfacturacion/saldo-favor-sobrante-cobro`: registro, al grabar el cobro, del sobrante como saldo a
  favor del cliente asociado al movimiento de fondos.

### Modified Capabilities
- `imputyfacturacion/validacion-total-movimiento-cobro`: el total del movimiento ya no debe coincidir solo
  con Σ `CANCELA`, sino con Σ `CANCELA` + saldo a favor declarado.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111704-imputyfacturacion/` (`abm/imputyfacturacion`, proceso
  1111111704).
  - Eventos existentes a modificar: `eventos/1111111704-FORM_SCRIPTS.js` (`SumaTatal`,
    `continuaGrabacionDespuesDeValidacionDescuentos`, armado de `dts` de `setProcesarPagosYF`, validación
    previa a grabar, limpieza), `eventos/1111111704-11096-16-CONTROL_GRID_11096_16_CHANGE.js` (excedente
    de `CANCELA`), `eventos/1111111704-111747416-BTNPAGOCUENTA_CLICK.js` (deshabilitar el importe si se
    elige un saldo existente).
- **Tools MCP (estructura)**: `crear_control` (dos INPUT TEXT `jk_Moneda` en `CONTROL_FORM_11055`:
  importe recibido y saldo a favor, este último solo lectura), `crear_evento_control` (`change` del
  importe recibido), `agregar_parametro_webservice` (`IMPORTE_SALDO_A_FAVOR` en `setProcesarPagosYF`),
  `compilar_y_previsualizar`.
- **BD** (`db-scripts/imputyfacturacion/`):
  - `pendientes/ap-74758-01-ex_saldo_favor_cobro.sql`: excepción nueva `EX_SALDO_FAVOR_COBRO`.
  - `pendientes/ap-74758-02-proc_procesar_pagos_yf.sql`: `CREATE OR ALTER` de `PROC_PROCESAR_PAGOS_YF`
    (parámetro nuevo al final con default; firma compatible).
  - Rollback a extraer: `rollback/ap-74758-proc_procesar_pagos_yf-rollback.sql`.
- **Consumidores de `PROC_PROCESAR_PAGOS_YF`** (riesgo por agregar parámetro de entrada: ALTO, mitigado por
  ser el último y con default 0):
  - JK3: webservice `setProcesarPagosYF` → `abm/imputyfacturacion` (este formulario, `FORM_SCRIPTS`).
    Confirmado con `JKMT_DONDE_SE_USA` en DESARROLLO (2026-12-09, task 1.3): es el único consumidor.
  - Delphi: sin consumidores (ni en el índice `sp-usos.json` ni por búsqueda directa en `.pas`/`.dfm`).
- **Dependencias**: `setProcesarPagosYF` ya lo usa el formulario; no hay dependencias nuevas a declarar en
  `dependencias.json`.
