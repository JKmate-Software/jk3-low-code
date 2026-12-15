## Why

`PROC_ACT_CLIENTES_PRE_CONFIG` vuelca los datos de `PRE_CONFIG_CLIENTE` a `CLIENTES` al confirmar un contrato, pero nunca lee ni escribe las columnas de mascota (`COD_TIPO_MASCOTA`, `COD_RAZA_MASCOTA`, `COLOR_MASCOTA`) ni calcula `ES_MASCOTA`, a pesar de que ambas tablas ya tienen esas columnas. Como consecuencia, `CLIENTES.ES_MASCOTA` nunca queda en 1 para clientes/mascotas cargados por este flujo, y quedan invisibles para el módulo de certificados de mascota (que filtra explícitamente `WHERE ES_MASCOTA = 1`).

## What Changes

- Modificar `PROC_ACT_CLIENTES_PRE_CONFIG` para que, en ambas ramas (alta de cliente nuevo y actualización de cliente existente), lea `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA`/`COLOR_MASCOTA` desde `PRE_CONFIG_CLIENTE` y los persista en `CLIENTES`, calculando `ES_MASCOTA = 1` cuando exista tipo o raza de mascota.
- En la rama de actualización, preservar el valor ya cargado en `CLIENTES` cuando `PRE_CONFIG_CLIENTE` no trae dato nuevo (no limpiar por ausencia de dato).
- Redactar un script de backfill (`db-scripts/`) que corrija retroactivamente los clientes ya confirmados cuyo `PRE_CONFIG_CLIENTE` tiene datos de mascota que nunca se reflejaron en `CLIENTES` — a la espera de confirmación del desarrollador antes de ejecutarse.

## Capabilities

### New Capabilities
- `pre_config_cliente/sincronizacion-datos-mascota-cliente`: sincronización de los datos de mascota (tipo, raza, color, flag ES_MASCOTA) desde `PRE_CONFIG_CLIENTE` hacia `CLIENTES` al confirmar/actualizar un contrato.

### Modified Capabilities
(ninguna — no hay specs existentes sobre este flujo)

## Impact

**Código/BD afectado:**
- `PROC_ACT_CLIENTES_PRE_CONFIG` (stored procedure Firebird) — modificación de lógica interna, misma firma (mismo parámetro de entrada `COD_CONFIGURACION`, sin retorno). Se edita vía tools MCP del VFS (`extract_ddl` para el estado actual + tool de modificación de procedure), no a mano.
- Cambios de BD: sin ALTER TABLE — `CLIENTES.ES_MASCOTA/COD_TIPO_MASCOTA/COD_RAZA_MASCOTA/COLOR_MASCOTA` y `PRE_CONFIG_CLIENTE.COD_TIPO_MASCOTA/COD_RAZA_MASCOTA/COLOR_MASCOTA` ya existen. Sí hay un script de datos (UPDATE, no INSERT/DDL) para backfill de registros históricos — va a `db-scripts/` como pendiente, requiere confirmación explícita antes de ejecutarse.
- Dependencias nuevas a declarar en `dependencias/dependencias.json`: ninguna — no se crea ni linkea ningún webservice/browser/reporte nuevo.

**Consumidores indirectos (dimensionados con `JKMT_DONDE_SE_USA`, riesgo BAJO — el procedure gana columnas en el `INSERT`/`UPDATE` interno a `CLIENTES` pero no cambia su firma de entrada/salida):**
- `PROC_CONFIR_VENTA_PRE_CONFIG` (llama directo a `PROC_ACT_CLIENTES_PRE_CONFIG`), invocado desde:
  - `abm/AutorizarVentaTemporal` (control `btnAutorizar`, webservice `configVentaPreConfig`)
  - `abm/modificarcontratos` (webservice `insertarDefinitivamenteBeneficiarios`)
  - `abm/vss_paso5`, `abm/sf_paso6`, `abm/crm_paso6`, `abm/cotizador_paso_4` (webservice `ws_crm_guardar_contrato_final`)
- Downstream que hoy filtra `WHERE CLIENTES.ES_MASCOTA = 1` y por eso no encuentra estos casos: `PROC_GET_MASC_X_CERTI` y `PROC_GET_DATOS_REPORT_MASC`, usados por el reporte `ReporteAfiliacionMascotas` en `abm/config_listado_impresion_certificado` y `abm/ImpresionCertificadosCarnet`. Este cambio corrige ese gap; no se modifica ninguno de estos objetos, solo empiezan a recibir datos correctos.
