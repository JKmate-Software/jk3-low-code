**Ticket JKmate:** #69531 -- Ajuste aplicación de pagos (Protección Plenitud)

## Why

El change `dm-ticket-69531-pagos-titulares-retirados` (archivado el 2026-11-24) reactiva por pago al día solo la
cabecera de la solicitud (`CONFIG_CUOTAS_PERIODICAS`): los integrantes (`CONFIG_CUOTA_PER_CLIENTES`) quedan con su
`FECHA_SALIDA` y su `COD_MOTIVO_SALIDA`. Para el cliente el titular no "pasó a ACTIVO": en la consulta de mostrador,
con "solo activas" marcado, la solicitud no aparece, porque el browser `CONSULTA_CO_TITULAR_FILTRO` exige
`FECHA_SALIDA IS NULL` en el integrante y descarta la fila de cabecera (`ORDEN NOT IN(0)`). Lo reportó Plenitud con la
solicitud 564602 en producción (cabecera reactivada a mano, sus 4 integrantes siguen con salida el 19/11/2026).

## What Changes

- `PRV_REACTIVAR_CONFIG_AL_DIA` (misma firma): cuando reactiva la solicitud, en la misma transacción limpia
  `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`, `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA` de los integrantes que salieron junto con
  la baja, es decir, los que tienen `CAST(FECHA_SALIDA AS DATE)` igual a la `FECHA_BAJA` de la solicitud (leída antes
  de limpiarla). Es el mismo criterio que la reactivación masiva (`PROC_SET_REACTIVACION_MASIVA`).
- Los integrantes que salieron en otra fecha (bajas individuales anteriores: fallecimiento, exclusión, etc.) no se
  tocan.
- Sin historial propio de valores previos (decisión del desarrollador, coherente con el change anterior). El trigger
  existente `TR_CONFIG_CUOTA_PER_CLIENTES` ya deja la fila anterior en `HIST_CONFIG_CUOTA_PER_CLI` al cambiar
  `FECHA_SALIDA`.
- `PROC_PROCESAR_PAGOS_YF`, el webservice `setProcesarPagosYF` y el JS del formulario no cambian.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `imputyfacturacion/reactivacion-por-pago-al-dia`: la reactivación del titular que queda al día también reactiva a
  los integrantes que salieron con la baja de la solicitud.

## Impact

- **Formulario afectado**: `abm/imputyfacturacion` (`JK3-ADA/Forms/1111111704-imputyfacturacion/`, no montado en
  esta instancia). Sin cambios de controles ni eventos: no hace falta ninguna tool MCP de estructura ni compilar.
- **Cambios de BD** (`db-scripts/imputyfacturacion/pendientes/`):
  - `CREATE OR ALTER PROCEDURE PRV_REACTIVAR_CONFIG_AL_DIA` (modificado, misma firma):
    `01-PRV_REACTIVAR_CONFIG_AL_DIA-integrantes.sql`. Sin cambios de esquema.
- **Consumidores (`JKMT_DONDE_SE_USA`)**: no devuelve consumidores directos (es privado; no lo llama ningún webservice
  ni evento). Su único llamador es `PROC_PROCESAR_PAGOS_YF` → webservice `setProcesarPagosYF` →
  `abm/imputyfacturacion` (riesgo MEDIO: cambia la lógica interna, misma firma). En Plenitud el llamador es la versión
  propia de `PROC_PROCESAR_PAGOS_YF` (`docs/despliegues/plenitud/`), que no se toca.
- **Efecto visible fuera del formulario**: las búsquedas con "solo activas" (browser `CONSULTA_CO_TITULAR_FILTRO`,
  `CONSULTA_CO_TITULAR_FILTRO_JK3`, Mostrador de Servicios Sociales) vuelven a encontrar a los integrantes
  reactivados. No se modifican.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Fuera de alcance**: corregir los integrantes de la solicitud 564602 (y de otras reactivadas solo en cabecera)
  en producción. Es una corrección de datos aparte, con el ok del desarrollador.
