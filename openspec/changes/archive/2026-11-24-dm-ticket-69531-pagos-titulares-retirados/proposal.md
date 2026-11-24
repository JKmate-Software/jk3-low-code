**Ticket JKmate:** #69531 -- Ajuste aplicación de pagos (Protección Plenitud)

## Why

En Imputación y Facturación (`abm/imputyfacturacion`), un titular retirado (Plenitud: estados de deuda 2008 y 5000,
BAJA) se puede buscar, pero la grilla de cuotas sale vacía: `PROC_CONSULTA_DEUDA_CONFIG` solo deja pasar estados con
`ACTIVA = 1 AND PERMITIR_IMPUTAR = 1`. El cliente necesita cobrarle a esos titulares en todos los vencimientos y, en
Vencimiento 1 y 4, que el titular vuelva solo a ACTIVO cuando queda al día. Esto aplica solo a Imputación y
Facturación, no a pagos masivos.

## What Changes

- `PROC_CONSULTA_DEUDA_CONFIG`: además de los estados con `ACTIVA = 1 AND PERMITIR_IMPUTAR = 1`, trae la deuda de las
  configuraciones cuyo estado figura en la macro `ESTREACORI` (estados de baja reactivables, ya creada por la
  reactivación masiva del ticket 75335; en Plenitud `2008,5000`). Las cuotas anuladas, pagadas, rendidas o en
  preimpresión siguen afuera. Misma firma.
- Columna nueva `TIPOS_VENCIMIENTOS.REACTIVA_AL_DIA` (`SMALLINT DEFAULT 0`): marca los tipos de vencimiento cuyos
  titulares se reactivan al quedar al día (en Plenitud, Vencimiento 1 y 4).
- SP privado nuevo `PRV_REACTIVAR_CONFIG_AL_DIA`: si la configuración está en un estado de `ESTREACORI`, su contrato
  tiene un tipo de vencimiento con `REACTIVA_AL_DIA = 1` y no le quedan cuotas vencidas impagas a la fecha del cobro
  (incluye gastos y punitorio), la pasa al estado de la macro `ESTREACDES` (en Plenitud, 1) y limpia
  `FECHA_BAJA` y `COD_USUARIO_BAJA`.
- `PROC_PROCESAR_PAGOS_YF`: al final de una corrida exitosa (`RESULTADO = 1`) llama a `PRV_REACTIVAR_CONFIG_AL_DIA`
  por cada configuración de cuotas periódicas cobrada. Misma firma; el webservice `setProcesarPagosYF` y el JS no
  cambian.
- Sin registro de contacto en `MENSAJES_CLIENTES` (decisión del desarrollador).

## Capabilities

### New Capabilities
- `imputyfacturacion/cobro-titulares-retirados`: la consulta de deuda de Imputación y Facturación incluye las
  configuraciones en estados de baja reactivables (`ESTREACORI`).
- `imputyfacturacion/reactivacion-por-pago-al-dia`: al grabar un cobro, el titular retirado de un tipo de vencimiento
  marcado que queda al día vuelve al estado activo configurado.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `abm/imputyfacturacion` (`JK3-ADA/Forms/1111111704-imputyfacturacion/`, no montado en
  esta instancia). Sin cambios de controles ni eventos: no hace falta ninguna tool MCP de estructura ni compilar.
- **Cambios de BD** (`db-scripts/imputyfacturacion/pendientes/`):
  - `ALTER TABLE TIPOS_VENCIMIENTOS ADD REACTIVA_AL_DIA` (nuevo campo).
  - `CREATE OR ALTER PROCEDURE PRV_REACTIVAR_CONFIG_AL_DIA` (nuevo).
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_DEUDA_CONFIG` (modificado). El script 03 lo modificó sobre la versión de
    DESARROLLO; el script 06 lo reemplaza por la versión vigente en Plenitud con el mismo filtro (agrega la salida
    `TIEMPO_PERIODO_INTERES`), para no perder esa implementación al desplegar.
  - `CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF` (modificado, misma firma; parte de la versión vigente, que ya
    incluye la migración #38 `apt-movfondos-total-exacto`).
  - `CREATE OR ALTER PROCEDURE PROC_GET_DEUDAS_X_CLIE` (modificado, misma firma; agregado el 2026-11-19 durante la
    implementación: es la lista de deudas para elegir y también filtraba `ACTIVA = 1`).
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `PROC_PROCESAR_PAGOS_YF` → webservice `setProcesarPagosYF` → `abm/imputyfacturacion` (riesgo MEDIO: cambia la
    lógica interna, misma firma).
  - `PROC_CONSULTA_DEUDA_CONFIG` → lo llaman `PROC_CONSULTA_DEUDA_AGRUP` (webservice
    `WS_PROC_CONSULTA_DEUDA_AGRUPSEMJK3`) y `PROC_CONSULTA_DEUDA_AGRUP_SEMI` (webservice `consultaDeudaAgrupSemi`),
    ambos solo de `abm/imputyfacturacion` (riesgo MEDIO). En Plenitud también `PROC_CONSULTA_DEUDA_AGRUP_SEMI2`.
  - `PROC_GET_DEUDAS_X_CLIE` → browser `getDeudasXClie` → `abm/imputyfacturacion` (`FORM_SCRIPTS`) (riesgo MEDIO:
    misma firma, cambia el filtro de las ramas de cuotas periódicas).
  - Pagos masivos no usa ninguno de estos SPs: queda afuera sin agregar nada.
- **Configuración compartida**: la macro `ESTREACORI` pasa a gobernar también qué estados se pueden cobrar en
  Imputación y Facturación, además de la reactivación masiva.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Configuración por cliente** (fuera de `db-scripts/`, al desplegar): en Plenitud marcar
  `REACTIVA_AL_DIA = 1` en los tipos de vencimiento 1 y 4. `ESTREACORI` (`2008,5000`) y `ESTREACDES` (1) ya están
  configuradas en `plenitud-test`.
