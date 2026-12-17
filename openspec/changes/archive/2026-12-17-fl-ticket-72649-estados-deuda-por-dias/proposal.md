**Tarea JKmate:** #7294 -- [Ticket: 72649] ESTADO DE DEUDA
**Ticket JKmate:** #72649 -- ESTADO DE DEUDA

# Proposal

## Why

En Zunda, la Consulta Mostrador Servicios Sociales muestra "AL DIA" en "Estado Deuda" a afiliados con
4-5 meses de atraso. El campo no se calcula: `CONSULTA_CO_TITULAR_CERT_WEB` lee
`CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA`, y en Zunda nada lo actualiza. `ESTADOS_DEUDAS` solo tiene
AL DIA / ANULADO / BAJA, las 486 solicitudes activas están en AL DIA (124 con deuda, 64 con 3 o más
períodos, copia local) y los SP existentes que recalculan el estado
(`PROC_ACT_EST_DEU_CUOPER_X_CODCF`, `PROC_ACT_EST_DEU_CONFIG`) tienen códigos de estado fijos de otros
clientes, que en Zunda no existen (fallarían por `FK_CONFIG_CUOTAS_PERIODICAS`). El cliente lo viene
reclamando y el problema se repite en cualquier cliente que quiera estados de mora.

## What Changes

- `ESTADOS_DEUDAS` suma un rango de días de atraso (`DIAS_VENCIDOS_DESDE`, `DIAS_VENCIDOS_HASTA`). Un
  estado con rango es **automático**; uno sin rango (ANULADO, BAJA, A CONFIRMAR, etc.) nunca se pisa.
- Un trigger valida los rangos al guardar: `HASTA` sin `DESDE` no vale, `DESDE <= HASTA`, no negativos
  y sin solaparse con el rango de otro estado.
- SP privado nuevo que recalcula el estado de una solicitud: días de atraso con
  `CANT_DIAS_VENCIDOS_CUO_PER`, estado cuyo rango los contiene, y actualiza solo si el estado actual
  de la solicitud es automático.
- SP público nuevo, sin parámetros, que recalcula todas las solicitudes vigentes con estado automático.
  Lo ejecuta una tarea programada en el server de cada cliente (paso de instalación, fuera del agente).
- `abm/estados_deudas`: dos campos enteros para cargar el rango desde la pantalla.
- Script de configuración para Zunda (fuera de `db-scripts/`, en `docs/despliegues/zunda/`) con los
  estados propuestos por nosotros: AL DIA 0-0, DEUDA 1 MES 1-30, DEUDA 2 A 3 MESES 31-90,
  MOROSO + 3 MESES 91 en adelante, y el README de la tarea programada.
- Los SP viejos (`PROC_ACT_EST_DEU_*`, `PROC_ACTUALIZAR_EDO_Y_F`) no se tocan.

## Capabilities

### New Capabilities
- `estados_deudas/estado-deuda-por-dias-vencidos`: configuración de estados de deuda automáticos por
  rango de días de atraso, su validación y el recálculo del estado de cada solicitud de cuotas
  periódicas.

### Modified Capabilities
(ninguna: `estados_deudas/colorpicker-color-web` no cambia)

## Impact

- **Código/formulario:** `abm/estados_deudas` (`COD_PROCESO_SISTEMA` 1111111479): dos controles INPUT
  INT nuevos con `CAMPO` `DIAS_VENCIDOS_DESDE` / `DIAS_VENCIDOS_HASTA`. No está montado en esta
  instancia: hay que tomarlo antes de modificarlo (`jkmate-form-checkout`). Sin eventos JS nuevos: la
  validación vive en la base.
- **Tools MCP:** `crear_control`, `modificar_control` (renumerar `ORDEN`), `compilar_y_previsualizar`.
- **Base de datos (DESARROLLO, scripts en `db-scripts/estados_deudas/pendientes/`):**
  - `ALTER TABLE ESTADOS_DEUDAS` + 2 columnas `INTEGER` nullable (sin efecto sobre filas existentes).
  - `CREATE EXCEPTION EX_ESTADO_DEUDA_RANGO_INVALIDO`.
  - `CREATE TRIGGER ESTADOS_DEUDAS_BIU_RANGO` (nuevo).
  - `CREATE PROCEDURE PRV_ACT_EST_DEU_CONFIG_DIAS` y `PROC_ACT_EST_DEU_X_DIAS` (nuevos).
  - Reutiliza sin modificar `CANT_DIAS_VENCIDOS_CUO_PER`.
- **Consumidores del estado:** todo lo que lee `CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA` (consulta
  mostrador, listados de cobranza, cartas, campañas, reparto de gestores) va a ver el estado
  recalculado. Los estados nuevos de Zunda copian los flags de AL DIA (`ACTIVA = 1`,
  `PERMITIR_IMPUTAR = 1`, `DADO_DE_BAJA = 0`) para no cambiar el comportamiento de esos procesos.
- **Clientes sin rangos cargados:** sin cambio de comportamiento; el SP batch no encuentra estados
  automáticos y no actualiza nada.
- **Zunda, primer run:** unas 124 solicitudes dejan de figurar AL DIA (copia local). Mencionarlo en el
  mensaje de cierre.
- **Dependencias nuevas a declarar:** ninguna (no hay webservice/browser/reporte nuevo en el ABM).
