**Ticket JKmate:** #75336 -- Causación en circuito de compras error de impuestos

## Why

En la reunión del 2026-11-26 Campos de Paz (Medellín) acordó tres ajustes para la carga de facturas de
proveedor (`abm/facturaproveedor`, alias de `abm/ordenescompra`), confirmados en el msj 24648 del
ticket. El análisis sobre `medellin-test`, copia de producción del 2026-12-16
(`docs/explorations/75336-medellin-test-analisis.md`), confirmó que ninguno está resuelto:

1. El Nro. de timbrado (`NRO_CAI`, el número de factura del proveedor) no se valida: en Colombia
   `PROC_CTRL_NRO_COMPPROV` compara proveedor + número completo + tipo, y la misma factura entra dos
   veces si cambia el segmento del medio del número o el tipo (1144/1145/1146). Ya hay duplicados reales
   en producción.
2. `limpiar()` deja cargados, después de grabar, el Nro. de timbrado, su vencimiento, el Nro. documento
   soporte y las fechas de la factura anterior.
3. Medellín graba como monto de cada alícuota el IVA de la línea aunque la alícuota sea un impuesto o
   una percepción (corregido en DESARROLLO por 75240, sin pasar a Medellín), y el JS no avisa si la
   grabación de alícuotas falla.

## What Changes

- **Nro. de timbrado único por proveedor (Colombia)**: `PROC_CTRL_NRO_COMPPROV` suma una rama
  `PRJ_COLOMBIA` que rechaza el `NRO_CAI` ya usado en otra factura no anulada del mismo proveedor (en
  cualquiera de los tipos "Factura"). `validarNroComprobante()` pasa a enviar `PNRO_CAI` también en la
  rama general (no Paraguay, no Santa Rosa, no Honduras). Se reutiliza `ValidarNroComp`: sin SP ni
  webservice nuevos y sin cambiar la firma.
- **Pantalla limpia después de grabar**: `limpiar()` vacía también `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y
  `stNroDocumentoSoporte`, y vuelve `fecha`, `fecha_recep`, `fecha_documento`, `fecha_iva_fact` y
  `fecha_contable` a la fecha de hoy. Aplica a sus tres llamadas: fin del grabado, factura existente y
  `btnReiniciar`.
- **Alícuotas**: `grabarSemiDetCompProvAlicuota()` informa con `BSAlert` cuando falla la invocación o
  cuando `insSemiDetAlicuotas` devuelve `RESULTADO = 0`, y devuelve el error. `btnCerrar` revisa ese
  retorno y no sigue si falló. En Medellín se instala la versión de 75240 de
  `PROC_INSERT_SEMI_DET_PROV_ALI`.
- **Entrega a Medellín**: solo estos cambios, aplicados sobre la versión vigente del formulario en
  Medellín (eventos del 2026-05-11). No se sincroniza el formulario completo.

Fuera de alcance: Rete IVA (hallazgo del análisis, no forma parte de los acuerdos), sincronización
completa del formulario, `modificarComprobantesProveedores` (en Colombia no envía `PNRO_CAI`) y
corrección de los duplicados ya grabados.

## Capabilities

### New Capabilities
- `ordenescompra/nro-timbrado-factura-proveedor`: control de Nro. de timbrado (`NRO_CAI`) repetido por
  proveedor al cargar una factura de proveedor en Colombia.
- `ordenescompra/limpieza-pantalla-factura-proveedor`: estado de la pantalla de factura de proveedor
  después de grabar, de reiniciar o de detectar una factura existente.

### Modified Capabilities
- `ordenescompra/alicuotas-factura-proveedor`: se agrega el aviso y el corte del grabado cuando las
  alícuotas no se graban.

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011537-ordenescompra/` (`abm/ordenescompra`; alias
  `abm/facturaproveedor` 111161068 con `MODALIDAD=FACTURACIONPROVEEDORES`). Eventos existentes:
  `FORM_SCRIPTS` (`validarNroComprobante`, `limpiar`, `grabarSemiDetCompProvAlicuota`) y `btnCerrar`
  (click). En DESARROLLO se editan los `.js` existentes del VFS; en Medellín, la versión del cliente con
  la herramienta de JK3.
- **Tools MCP**: ningún cambio estructural (sin controles, columnas ni eventos nuevos). Solo
  `compilar_y_previsualizar` tras editar los eventos.
- **BD (DESARROLLO)**: `CREATE OR ALTER` de `PROC_CTRL_NRO_COMPPROV` (misma firma, lógica nueva solo con
  `PRJ_COLOMBIA`). `db-scripts/ordenescompra/pendientes/rg-75336-proc-ctrl-nro-compprov.sql`, respaldo
  en `rollback/`.
- **BD (Medellín, a mano por el desarrollador)**: el mismo `PROC_CTRL_NRO_COMPPROV` y la versión 75240 de
  `PROC_INSERT_SEMI_DET_PROV_ALI`, en `db-scripts/ordenescompra/otras-bases/`.
- **Consumidores de `PROC_CTRL_NRO_COMPPROV`** (`JKMT_DONDE_SE_USA`, vía `ValidarNroComp`):
  - `abm/ordenescompra`, `FORM_SCRIPTS` y `btnValidarNumero` (riesgo MEDIO: lógica interna, misma
    firma). Es el formulario del change.
  - `abm/modificarComprobantesProveedores`, `FORM_SCRIPTS` (riesgo MEDIO): envía `PNRO_CAI` solo con
    `PRJ_PARAGUAY`, así que en Colombia la rama nueva no se activa.
  - Delphi: sin consumidores (índice del 2026-12-16 y búsqueda directa en `.pas`/`.dfm`).
- **Dependencias**: sin nuevas; `ValidarNroComp` e `insSemiDetAlicuotas` ya están linkeados al
  formulario.
