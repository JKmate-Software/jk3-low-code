**Ticket JKmate:** #75132 -- Emision de Comprobantes V2 no muestra el Recibo de Caja

## Why

Al emitir una factura de contado en Emisión de Comprobante V2 (`1126613961`, `abm/emisioncomprobantev2`)
se graba el movimiento de fondos (Recibo de Caja), pero solo se muestra la factura: el recibo no aparece
nunca y no hay aviso (Campos de Paz, video del 2026-10-26). La causa está en `FORM_SCRIPTS`:
`mostrarReporteComprobante` recibe `codMovimientoFondo` y lo ignora desde la versión 22 (2025-11-21),
que dejó comentada la lógica que mostraba los dos comprobantes.

Además, Andrés (APELAEZ) pidió que la decisión de **si** se muestra un comprobante al emitirlo replique la
regla del sistema de escritorio (`CompImpresorComprobantes.pas`): depende del destino de impresión del
talonario, y aplica a todos los formularios de todos los clientes. Hoy la web no tiene esa regla: los
formularios de emisión abren el reporte siempre, aunque el talonario sea de impresora fiscal.

## What Changes

- `PROC_GET_FORMATO_COMPROBANTE` agrega una columna de salida `MOSTRAR` (`SMALLINT`, 0/1): vale 1 si el
  destino de impresión del talonario es `Pantalla`, `Impresora`, `Archivo` o vacío (vacío sigue
  equivaliendo a `Pantalla`, como hoy), y 0 en cualquier otro (impresora fiscal Epson/Hasar u otros).
  El destino se lee del talonario aunque no tenga formato web configurado. El resto de las salidas
  (`REPORTE_JK3`, `JSON_PARAMETROS`, `DESTINO_IMPRESION`, `RESULTADO`, `MENSAJE_ERROR`) no cambia.
- La regla aplica **solo al emitir**: los formularios de consulta o reimpresión (Ver Comprobantes,
  Ver Movimientos de Fondos y los botones "ver comprobante" de otros formularios) no leen `MOSTRAR` y
  siguen mostrando siempre el comprobante.
- Emisión de Comprobante V2, al terminar la emisión:
  - Muestra la factura y, si hubo cobro de contado, **también el Recibo de Caja**, cada uno según su
    propio talonario.
  - Para cada uno: si `MOSTRAR` = 0 no lo muestra y no avisa; si es 1, actúa según `DESTINO_IMPRESION`
    como ya lo hace Ver Comprobantes (`Pantalla` → abre el reporte; `Impresora` → imprime en el
    servidor; `Archivo` → genera el PDF y lo abre).
  - Si no hay formato para el recibo, lo suma al mensaje de éxito (como hacía la versión 21).
- Fuera de alcance: adaptar los demás formularios de emisión para que lean `MOSTRAR` (va en un change
  aparte); la espera de presentación electrónica DIAN/RD; copias, duplicados e impresora local del
  Delphi.

## Capabilities

### New Capabilities
- `comprobantes/visualizacion-por-destino-impresion`: regla común que decide si un comprobante se
  muestra al emitirlo, según el destino de impresión de su talonario (`PROC_GET_FORMATO_COMPROBANTE`).
- `emisioncomprobantev2/impresion-comprobantes-emitidos`: qué comprobantes muestra Emisión de
  Comprobante V2 al terminar la emisión (factura y Recibo de Caja de contado) y cómo, según su destino.

### Modified Capabilities
(ninguna)

## Impact

**Formulario afectado**
- `JK3-ADA/Forms/1126613961-emisioncomprobantev2/eventos/1126613961-FORM_SCRIPTS.js`
  (`mostrarReporteComprobante` y una función nueva de impresión en el servidor). Evento existente: se
  edita el `.js` directo, sin tools MCP de estructura. Afecta a todos los clientes que usan V2: en
  contado empiezan a ver también el recibo, y los talonarios con destino `Impresora`/`Archivo` pasan
  a imprimirse o descargarse en vez de abrirse en pantalla.

**Tools MCP**
- Ninguna de estructura (sin controles ni columnas nuevas). `compilar_y_previsualizar` después del
  cambio de JS.

**Base de datos**
- `PROC_GET_FORMATO_COMPROBANTE`: `CREATE OR ALTER` con una columna de salida nueva (`MOSTRAR`); misma
  firma de entrada. Script en `db-scripts/comprobantes/pendientes/proc-get-formato-comprobante-mostrar.sql`
  y respaldo en `db-scripts/comprobantes/rollback/proc-get-formato-comprobante-mostrar-rollback.sql`.

**Dependencias**
- Ninguna nueva: `PROC_GET_FORMATO_COMPROBANTE` y `PROC_GET_TALONARIO_X_CODIGO` ya están en
  `dependencias/dependencias.json` de V2.

**Consumidores de `PROC_GET_FORMATO_COMPROBANTE`** (`JKMT_DONDE_SE_USA`, 2026-10-30). El cambio solo
agrega un campo de resultado → riesgo **BAJO** para todos; ninguno lee `MOSTRAR` hasta que se adapte:
- `abm/emisioncomprobantev2` (`FORM_SCRIPTS`): se adapta en este change.
- Emisión/grabación (`FORM_SCRIPTS`), BAJO: `funeraria_cob_paq`, `funeraria_embalsa`,
  `asignacion_comprobantes`, `importacion_movimientos_fondos`, `devolucion_saldos_favor`,
  `ingreso_pagos`, `traslados_iva_compras`, `facturacion_cesiones`, `generar_devolucion_baja_contratos`,
  `flujosworkflow`, `recupero_saldos_favor_proveedor`, `planilla_entidades`,
  `consulta_reasignaciones_saldos`, `ConsultaMostradorServiciosSociales`, `pago_masivo_proveedores`,
  `facturacion_serv_sepelio`, `RendicionComprobantes`, `ordenescompra`, `listado_comprobantes_compra`,
  `generadorAsientosCompras`, `administradorAsientosVentas`, `movimientosfondos`, `movimientosfondosV2`,
  `mostrardatosfactura`, `GestordePedidos`, `EmisiondeComprobantes`, `imputyfacturacion`,
  `pagoaproveedores`, `RecepcionFondo`, `consulta_de_comprobantes`, `cobros_entidades`, `ficha_visaciones`,
  `IngresoStock`, `pagos_pasivos_financieros` (`BTN_PAGAR`).
- Consulta/reimpresión (exentos por diseño), BAJO: `ver_comprobantes` (`btnVerReporte`),
  `ver_movimientos_fondos` (`imprimir`), `ver_comprobantes_proveedores` (`ACEPTAR`),
  `consultageneralcliente` (`btnVerComprobante` y dos botones más), `creditos` (`BTN_VER_COMPROBANTE`,
  `btnVerMovFondo`), `consultas_reversiones` (`btnImprimirSeleccion`, `btnVerMovimientoOriginal`),
  `abm_config_cuotas_periodicas` (`btnVerCompEmision`, `btnVerCompFact`, `btnVerCompImputacion`,
  `btnVerMovFondo`).
