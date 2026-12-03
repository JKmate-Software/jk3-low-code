**Tarea JKmate:** #7112 -- Analizar por qué la generación de asientos de NC de ventas arma mal las cuentas (casos T7013)
**Ticket JKmate:** #72215 -- Asientos de NC refacturadas

# Proposal

## Why

Los asientos de módulo regenerados en tepic-test para las NC refacturadas (#6957 y #6979) imputan 3.548,10
de IVA a las cuentas de ingreso 543 y 573 en vez de a las de IVA 235 y 225. La causa es que, en
`ARTICULOS_REGLAS_CONDICIONALES`, las reglas de IVA de bonificación de los artículos SERV-0005 y SERV-0031
apuntan a la cuenta de ingreso. Con esos asientos se calcularon los 19 asientos de ajuste de la T7013 y sus
pólizas, así que el error quedó cargado en tepic-prod. Además, la configuración sigue mal: toda NC de
bonificación nueva con esos artículos lo repite (ya hay 10 asientos en diciembre). Análisis en
`docs/explorations/tarea-7112-asientos-nc-cuentas-iva.md`.

## What Changes

- **Configuración, en tepic-test y tepic-prod:** 4 filas de `ARTICULOS_REGLAS_CONDICIONALES`, solo las de
  `ES_IVA = 1`:

  | Artículo | Regla | Cuenta actual | Cuenta nueva |
  |---|---|---|---|
  | SERV-0005 y SERV-0031 | 28 CORTO PLAZO IVA PRE BONIF | 4496 · 543 | 4188 · 235 SERVICIOS CREMACIÓN (IVA CP) |
  | SERV-0005 y SERV-0031 | 32 LARGO PLAZO IVA PRE BONIF | 4526 · 573 | 4178 · 225 SERVICIO DE CREMACIÓN (IVA LP) |

- **Asientos de ajuste T7013, solo en tepic-prod:** se corrigen los 19 asientos de `TEPIC_AJUSTES_NC_T7013`
  (795969 a 795987). En cada origen y período se resta de las líneas de 543/573 el IVA que el asiento
  regenerado imputó ahí, con sus centros de costo, y se suma a 235/225, que no tienen centro de costo.
  - Una línea que queda en cero se borra, junto con sus imputaciones.
  - Si el asiento no tenía línea de 235/225, se agrega.
  - Esto también deja en 235/225 los 84,48 de IVA que los asientos vigentes de #6957 tenían en 543/573
    (pedido del desarrollador). No hace falta un movimiento aparte: el ajuste ya anula el vigente completo
    (design D2).
- **Pólizas P-CM00-00000411 a 429:** el detalle (`DET_MOVIMIENTOS_FONDOS`) y las imputaciones
  (`IMPUTACIONES_DET_FONDOS`) de cada póliza se vuelven a copiar desde su asiento corregido. Si cambió el
  total, se actualizan `MOVIMIENTOS_FONDOS.TOTAL`, `COMPROBANTES.NETO` y `DET_COMPROBANTES`. También se
  actualiza la traza (`TEPIC_AJUSTES_NC_T7013`: `TOTAL`, `N_LINEAS`, `N_IMPUT`).
- **Respaldo y vuelta atrás:** antes de corregir, se copia el estado actual de los 19 asientos y sus pólizas a
  tablas `TMP_T7112_BKP_*`. El rollback se restaura desde ahí.
- **Fuera de alcance:**
  - los asientos vigentes de las NC, los asientos de módulo y los asientos de diciembre en adelante;
  - las otras reglas de IVA dudosas del análisis (SERV-0004, LOCAL-0044, subgrupo 11019, SERVADD-0054,
    reglas 29 y 35 de SERV-0005): van a revisión de la contadora;
  - corregir `GENERAR_ASIENTO_COMPROBANTE`: hace lo que dice la configuración.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de configuración y de datos puntuales, sin cambio de comportamiento del sistema
(`skip_specs: true`, igual que la T7013).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno se modifica. La corrección se ve en los asientos de ajuste y en "Ver Movimientos de
  Fondos". Si se edita la configuración de un artículo desde la app (reglas condicionales del artículo),
  aparece la cuenta nueva.
- **Tools MCP de estructura:** no aplica.
- **Base de datos:**
  - **Sin cambios de esquema** en objetos existentes.
  - **tepic-test:** `UPDATE` de 4 filas de `ARTICULOS_REGLAS_CONDICIONALES`. El cálculo de la corrección lee
    los asientos regenerados de test.
  - **tepic-prod**, por `firebird-clientes` y con ok puntual (es una base de cliente, fuera de `pendientes/`,
    igual que la T7013):
    - `UPDATE` de las mismas 4 filas;
    - datos de los 19 asientos de ajuste y de sus 19 pólizas;
    - **objetos descartables nuevos:** `TMP_T7112_CORR_CUENTA`, `TMP_T7112_CORR_CC`, las tablas
      `TMP_T7112_BKP_*`, `TMP_EX_T7112_CONTROL` y `TMP_T7112_CORREGIR_AJUSTE`. Se anotan en
      `apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.
- **Dependencias (`dependencias.json`):** ninguna.
- **Scripts:** `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`: `tepic-test-11` (cálculo), `config-12`
  (test y prod) y `tepic-prod-13` a `16` (estructura y respaldo, staging, controles, rollback). Detalle en
  design, Scripts.
- **Riesgos:**
  - **Si la contadora ya editó un asiento de ajuste o una póliza,** el control previo lo detecta y se para.
  - **Los totales cambian** en los ajustes donde una línea de 543/573 queda en cero: el total del asiento y
    el de su póliza bajan (design D4).
  - **Los Excel y la sección "Asientos cargados" de la T7013** quedan con los importes viejos. El documento
    de la T7013 suma una nota con la corrección.
  - **Las NC de bonificación de diciembre (10 asientos)** quedan con el error hasta que alguien las
    regenere. No entran en este change.
