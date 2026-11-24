**Ticket JKmate:** #75335 -- Crear formulario alta masiva de solicitudes

## Why

Plenitud necesita reactivar en bloque solicitudes de servicio social (`CONFIG_CUOTAS_PERIODICAS`) que están dadas de
baja dentro de un contrato empresarial, a partir de un archivo plano que le envía la empresa (por cédula del titular o
por número de solicitud). Hoy no existe ningún proceso de reactivación, ni individual ni masivo: no hay SP que revierta
una baja y la única vía es tocar cada solicitud a mano. El formulario `ImportacionMasivaSS` (100841145) importa CSV por
contrato pero **crea** solicitudes nuevas; no sirve para volver a activar las existentes.

## What Changes

- **Formulario nuevo `abm/reactivacion_masiva_ss`** ("Reactivación masiva de solicitudes"), con el mismo patrón que
  `ImportacionMasivaSS`: se elige el contrato (`COD_CONTRATO_SS`, mismo dataset `PROC_GET_CONTRATOS_MASIVO_IMP`), el tipo
  de identificación (cédula o número de solicitud = `COD_CONFIGURACION`) y se sube un CSV de una columna. El archivo se
  analiza en una tabla semi temporal y se muestra en una grilla con las filas con error resaltadas; "Procesar" reactiva
  solo las filas válidas.
- **Validaciones por fila** (en SP): la solicitud no existe o no pertenece al contrato elegido; la cédula no corresponde a
  ningún titular del contrato; la solicitud no está en un estado de baja reactivable; la cédula tiene más de una solicitud
  en baja en el contrato ("hay N solicitudes, cargar por número de solicitud"); la cédula ya tiene una solicitud activa en
  el contrato; la solicitud no tiene integrantes que hayan salido junto con ella; alguna cuota del período de baja tiene
  factura, comprobante de emisión o de imputación, o movimiento de fondos; fila repetida en el archivo.
- **Reactivación**: la solicitud pasa al estado destino configurado (en Plenitud, 1 ACTIVO), se vacían `FECHA_BAJA` y
  `COD_USUARIO_BAJA`, y `SUSPENDIDO_HASTA` pasa a la fecha del día (o se mantiene si ya era posterior) para que la
  generación de cuotas no cobre el período de baja. Además se **anulan las cuotas impagas del período de baja** (sin
  anular, sin pago ni rendición, con `FECHA_BAJA <= FECHA_CUOTA < fecha de reactivación`) con `PROC_ANULAR_CUOTA_PER`, el
  SP de anulación que ya usa Plenitud; las cuotas posteriores a la reactivación no se tocan (en `plenitud-test`, 31.203
  solicitudes en estado 5000 tienen cuotas impagas generadas después de su baja). Se reactivan solo los integrantes (`CONFIG_CUOTA_PER_CLIENTES`) cuya
  `FECHA_SALIDA` coincide con la `FECHA_BAJA` de la solicitud: se vacían `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`,
  `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA`.
- **Historial de reactivaciones** (tablas nuevas): un lote por proceso (usuario, fecha-hora, contrato, tipo de
  identificación, archivo) con el detalle por solicitud y por integrante de los valores anteriores a la reactivación, y
  por cuota anulada.
  La fecha de reactivación es la fecha del día.
- **Macros nuevas** en `CONFIGURACION_GENERAL`: `ESTREACORI` (estados de baja reactivables, lista separada por comas; en
  Plenitud `2008,5000`) y `ESTREACDES` (estado destino; en Plenitud `1`). Sin configurar, el análisis no se ejecuta y avisa.
- **Nivelación de DESARROLLO**: se agregan `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA` a `CONFIG_CUOTA_PER_CLIENTES` (ya
  existen en Plenitud) para que el SP compile igual en ambas bases; y se crea `PROC_ANULAR_CUOTA_PER` en DESARROLLO
  copiado de `plenitud-test` (no existe en DESARROLLO).

## Capabilities

### New Capabilities
- `reactivacion_masiva_ss/reactivacion-masiva-solicitudes`: reactivación en bloque, desde un CSV y dentro de un
  contrato, de solicitudes de servicio social dadas de baja y de sus integrantes, con validación previa por fila e
  historial de lo reactivado.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado**: nuevo, `JK3-ADA/Forms/<cod>-reactivacion_masiva_ss/` (proceso `abm/reactivacion_masiva_ss`,
  módulo Servicios Sociales). `ImportacionMasivaSS` (100841145) no se toca: solo se reutiliza su patrón y el dataset
  `PROC_GET_CONTRATOS_MASIVO_IMP`.
- **Tools MCP**: `crear_formulario`, `crear_control`, `agregar_columna_grilla`, `crear_evento_formulario`,
  `crear_evento_control`, `crear_evento_columna_grilla`, `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **Cambios de BD** (scripts en `db-scripts/reactivacion_masiva_ss/pendientes/`):
  - `ALTER TABLE CONFIG_CUOTA_PER_CLIENTES` (agrega 2 columnas, solo DESARROLLO; con rollback).
  - Macros `ESTREACORI` y `ESTREACDES`.
  - Tablas nuevas `SEMI_REACTIVACION_MASIVA`, `REACTIVACIONES_SOLICITUDES`, `REACTIVACIONES_SOL_DETALLES`,
    `REACTIVACIONES_SOL_INTEGRANTES` y generador `GEN_REACTIVACIONES_SOLICITUDES`.
  - SPs nuevos `PRV_DEL_SEMI_REACT_MASIVA`, `PRV_VAL_SEMI_REACT_MASIVA`, `PROC_IMP_CSV_SEMI_REACT_MASIVA`,
    `PROC_GET_SEMI_REACT_MASIVA`, `PROC_SET_REACTIVACION_MASIVA`.
  - Anulación de cuotas del período de baja (agregado después de aplicar 01 a 08): tabla nueva
    `REACTIVACIONES_SOL_CUOTAS`, columna `CANT_CUOTAS_ANULAR` en `SEMI_REACTIVACION_MASIVA`, `PROC_ANULAR_CUOTA_PER`
    nuevo en DESARROLLO (nivelación desde Plenitud) y nuevas versiones de `PRV_VAL_SEMI_REACT_MASIVA`,
    `PROC_GET_SEMI_REACT_MASIVA` y `PROC_SET_REACTIVACION_MASIVA` (con respaldo en `rollback/`).
  - No se modifica ningún SP, webservice, browser ni reporte existente ajeno al change: `PROC_ANULAR_CUOTA_PER` solo se
    invoca, no se modifica.
- **Datos que cambia en producción**: `CONFIG_CUOTAS_PERIODICAS` (estado, `FECHA_BAJA`, `COD_USUARIO_BAJA`,
  `SUSPENDIDO_HASTA`), `CONFIG_CUOTA_PER_CLIENTES` (datos de salida) y `CUOTAS_PERIODICAS.ANULADO` (cuotas impagas del
  período de baja). En Plenitud (no en DESARROLLO) el trigger `TR_CONFIG_CUOTA_PER_CLIENTES` registra en
  `HIST_CONFIG_CUOTA_PER_CLI` cada cambio de `FECHA_SALIDA`/`COD_MOTIVO_SALIDA`.
- **Dependencias a declarar** en `dependencias/dependencias.json` del formulario nuevo (las linkea
  `crear_webservice_desde_procedure`): `PROC_IMP_CSV_SEMI_REACT_MASIVA`, `PROC_GET_SEMI_REACT_MASIVA`,
  `PROC_SET_REACTIVACION_MASIVA`.
- **Relación con `dm-ticket-73413-baja-solicitud-sin-integrantes`**: ese change da de baja la solicitud cuando se queda
  sin integrantes activos; este la reactiva junto con sus integrantes. No comparten objetos.
