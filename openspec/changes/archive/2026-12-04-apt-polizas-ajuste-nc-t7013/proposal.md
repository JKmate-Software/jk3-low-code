# Proposal

## Why

Los 19 asientos de ajuste de la T7013 (NC dobles #6957 y NC por descuento #6979) se cargaron en tepic-prod
el 2026-11-27 como asientos manuales sueltos, directo en `ASIENTOS`. No tienen el comprobante que respalda
los asientos manuales en Tepic: la **póliza contable manual** (talonario 10707, tipo 10897 "Polizas
Contables Manuales", numeración `P-CM00-xxxxxxxx`). Las 348 pólizas que hay hoy se cargan así. Sin la
póliza, esos asientos no aparecen como movimiento ni comprobante y quedan fuera de la numeración de
pólizas.

## What Changes

- **Una póliza por asiento de ajuste**, 19 en total. Cada una usa la estructura de las pólizas existentes:
  - `COMPROBANTES` + `DET_COMPROBANTES` (una línea): talonario 10707, tipo 10897, número siguiente del
    talonario, fecha y total del asiento;
  - `MOVIMIENTOS_FONDOS` (`MOD_FONDOS`) con `COD_ASIENTO_CONTABLE` igual al asiento de ajuste ya cargado;
  - `DET_MOVIMIENTOS_FONDOS`: una línea por cada línea de `DET_ASIENTOS`, con la cuenta de fondos
    asociada a la cuenta contable (relación 1:1, verificada para las 50 cuentas);
  - `IMPUTACIONES_DET_FONDOS`: una por cada imputación de `IMPUTACIONES_DET_ASIENTOS`.
- **No se crea asiento de módulo** (`ASIENTOS_MODULOS`), por decisión del desarrollador: las pólizas de
  fondos se vinculan al asiento contable directamente, por `MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`.
- **Los 19 asientos no se modifican.** `PROC_IMPORTAR_ASIENTOS_FONDOS` no vuelve a contabilizar la póliza,
  porque solo toma movimientos con `COD_ASIENTO_CONTABLE IS NULL`.
- **SP de un solo uso:** `TMP_T7013_CREAR_POLIZA`, una póliza por llamada, con controles y sin `WHEN`.
  Usa la excepción `TMP_EX_T7013_CONTROL`, que ya existe.
- **Controles y rollback por script:**
  - antes: los asientos siguen como se cargaron y no tienen póliza;
  - después: la póliza cuadra con su asiento por cuenta, línea y centro de costo, y los números son
    correlativos.

## Capabilities

### New Capabilities

Ninguna. Es una carga de datos puntual: no cambia el comportamiento del sistema (`skip_specs: true`, igual
que la T7013).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno se modifica. Las pólizas se ven en "Ver Movimientos de Fondos" y en la consulta
  de comprobantes como cualquier póliza manual.
- **Tools MCP de estructura:** no aplica.
- **Base de datos:** tepic-prod, por `firebird-clientes`, con ok puntual. Es una base de cliente, así que
  queda fuera del flujo de `pendientes/`, igual que la T7013.
  - **Objeto nuevo descartable:** `TMP_T7013_CREAR_POLIZA`. Se anota en
    `apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md` y se borra antes que
    `TMP_EX_T7013_CONTROL`, que depende de él.
  - **Datos, sin cambios de esquema:**
    - 19 filas en `COMPROBANTES`, `DET_COMPROBANTES` y `MOVIMIENTOS_FONDOS`;
    - 596 líneas de `DET_MOVIMIENTOS_FONDOS` y 1.165 imputaciones;
    - `GEN_TALONARIO_10707` avanza de 410 a 429. Las pólizas quedan de `P-CM00-00000411` a
      `P-CM00-00000429`, si nadie carga otra póliza mientras tanto.
- **Dependencias (`dependencias.json`):** ninguna.
- **Scripts:** `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`: `tepic-prod-07` (SP), `tepic-prod-08`
  (controles) y `tepic-prod-09` (rollback).
- **Riesgos:**
  - **Fechas fuera de orden:** los números de póliza son actuales, pero las fechas son de enero a
    noviembre de 2026. Es el mismo criterio que la contadora aceptó para el `CODIGO` de los asientos.
  - **Saldos por cuenta de fondos:** los listados de movimientos por cuenta de fondos (por ejemplo, la
    cuenta de fondos de 4104 CLIENTES CONTADO) van a mostrar estos importes. Todas son cuentas `Otras`;
    ninguna es de caja ni de bancos.
  - **Si la contadora edita un asiento de ajuste después,** la póliza no se actualiza sola.
