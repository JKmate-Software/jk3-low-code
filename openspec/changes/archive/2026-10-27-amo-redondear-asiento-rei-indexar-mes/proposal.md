**Tarea JKmate:** #6429 -- Redondear a 2 decimales los importes del asiento R.E.I. en PROC_INDEXAR_MES

## Why

`PROC_INDEXAR_MES` (R.E.I. / ajuste por inflación) calcula cada renglón del asiento como
`SALDO_CUENTA * INDICE` en `DOUBLE PRECISION` y lo inserta sin redondear en `DET_ASIENTOS.DEBE`/`HABER`;
la contrapartida (`INDICES.COD_CUENTA_IMPUTA`) se graba con `SALDO_CUENTA_TOTAL`, que acumula esos
mismos `DOUBLE` sin redondear. Como el motor recorta/redondea cada renglón y el total por separado al
grabarlos, el asiento queda con importes de 3 decimales (en bases con `DEBE`/`HABER` de escala 3) o
desbalanceado por 0,001-0,01. En Casanovas Gisbert (tarea #6424) cinco asientos "R.E.I. MES: x/aaaa"
no balanceaban y el asiento de cierre quedó con $0,04 de diferencia, frenando el cierre patrimonial. Los
datos ya se corrigieron a mano; falta corregir el origen para que no se repita en el próximo R.E.I.

## What Changes

- `PROC_INDEXAR_MES` calcula cada `AJUSTE` redondeado a 2 decimales antes de acumularlo, insertarlo o
  devolverlo.
- `SALDO_CUENTA_TOTAL` (contrapartida en `COD_CUENTA_IMPUTA`) pasa a ser la suma exacta de los renglones
  ya redondeados, así el asiento balancea siempre (`SUM(DEBE) = SUM(HABER)`).
- La vista previa (`GRABA = 0`) devuelve los mismos importes redondeados que se grabarían.
- Un renglón cuyo ajuste redondeado da 0 deja de generarse (hoy podía grabarse un renglón de 0,00x).
- Se agrega el encabezado de comentario obligatorio (Nombre / Descripción / Última modificación).
- Sin cambios de firma: mismos parámetros de entrada y mismas columnas de salida, con sus tipos.
- Sin cambios en cuentas, leyendas, fecha, descripción, cálculo del coeficiente ni de los saldos.

## Capabilities

### New Capabilities
- `correcion_monetaria/asiento-rei-redondeo`: importes del asiento R.E.I. redondeados a 2 decimales y
  asiento balanceado exacto, tanto al grabar como en la vista previa.

### Modified Capabilities
<!-- ninguna: no hay spec previa de correcion_monetaria en openspec/specs/ -->

## Impact

- **Código/formulario afectado:** ningún formulario cambia. El cambio es solo en el SP
  `PROC_INDEXAR_MES`, que consumen (según `JKMT_DONDE_SE_USA`):
  - `abm/correcion_monetaria` (riesgo MEDIO): webservices `Indexar_Mes` e `Insertar_Indexar_Mes`,
    desde `FORM_SCRIPTS` y `CONTROL_FORM_10038878_CLICK` (GENERAR). Cambia solo la lógica interna con la
    misma firma: los importes que ve/graba salen redondeados a 2 decimales.
  - `abm/no_usar_ajustes_monetarios` (riesgo MEDIO): webservice `Indexar_Mes` desde
    `CONTROL_FORM_100843218_CLICK`. Mismo efecto.
  - Change abierto `amo-correcion-monetaria-abrir-imprimir-asiento` (tarea #6233): consume `ERROR` y
    `COD_ASIENTO` de este SP vía `Insertar_Indexar_Mes` y deja `PROC_INDEXAR_MES` fuera de su alcance. No
    se solapa: esas columnas no cambian.
- **Tools MCP para el cambio estructural:** ninguna (sin cambios de controles ni eventos).
- **Cambios de BD:** sin cambios de esquema. `CREATE OR ALTER PROCEDURE PROC_INDEXAR_MES` con la misma
  firma, en `db-scripts/correcion_monetaria/aplicados/20261027-proc-indexar-mes-redondeo-2-decimales.sql`, con
  respaldo previo en `db-scripts/correcion_monetaria/rollback/20261027-proc-indexar-mes-redondeo-2-decimales-rollback.sql`.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Publicación en clientes:** la versión de DESARROLLO es la base del cambio; antes de publicarlo en un
  cliente hay que compararla con la del cliente (fuera de este change, que solo aplica en DESARROLLO).
