**Tarea JKmate:** #7160 -- Analizar y corregir saldos del leasing Bancolombia en Pagos Pasivos Financieros (Plenitud)
**Ticket JKmate:** #75629 -- ERROR EN SALDOS LEASING BANCOLOMBIA-PASIVOS

# Proposal

## Why

En Plenitud, la contadora (Sandra) necesita cruzar mes a mes la contabilidad con los pasivos financieros de
Pagos Pasivos Financieros. Hoy cada descuadre se resuelve con un análisis manual: dividendos 23600501
(tarea #6896) y leasing Bancolombia 21200501/21200502 (ticket #75629). En el leasing, la cuenta de fondos
13710 de Bancolombia S.A. está deudora en 167.842.057, mientras Pagos Pasivos mostraba un pendiente ficticio.
El formulario `abm/control_informes_contable` ya cruza, por tercero y para una cuenta contable, el
operativo, el balance de terceros y cuentas por cobrar/pagar, pero no ve los pasivos.

## What Changes

- Nuevo botón `btnControlPasivos` ("Control pasivos") en `abm/control_informes_contable`, junto a
  `btnControlClientes`/`btnControlProveedores`, que usa la cuenta contable elegida en `selCuentaControl` (se
  mantiene una cuenta por vez) y `dteFechaHasta` como fecha de corte.
- Por tercero (`NRO_DOC_TERCERO`), además de `OPERATIVO` y `SALDOS_3RO`, el control calcula:
  - `FONDOS_NETO`: saldo de los movimientos de fondos hasta el corte en las cuentas de fondos con
    `GENERA_PAGO_PASIVO = 1` cuya `COD_CUENTA_CONTABLE` es la cuenta elegida.
  - `PASIVOS`: suma con signo del saldo al corte de los pasivos de esas cuentas, **incluidos** los
    cancelados (0) y los sobrepagados (negativos), con el mismo neteo y exclusión de revertidos que Pagos
    Pasivos Financieros.
  - `DIFERENCIA_FONDOS` (fondos vs contable) y `DIFERENCIA_PASIVOS` (pasivos vs fondos). La primera la
    corrige contabilidad (asientos sin fondos); la segunda, tesorería (pagos sin aplicar o mal aplicados).
- Nuevo check `chkDiferenciaPasivos` para ver solo los terceros con alguna de esas diferencias.
- "Ver detalles" sobre un tercero de un control de pasivos muestra, en una grilla nueva, sus pasivos (alta,
  monto neto, pagado al corte, saldo con signo) y los débitos de la cuenta sin aplicar a un pasivo vigente.
- Los controles de clientes y proveedores no cambian de comportamiento.
- Prerrequisito en DESARROLLO: hoy no existen ahí los objetos de base del formulario (solo en Plenitud). Se
  crean tal como están en plenitud-prod, antes de modificarlos, para que el cambio se arme y se suba por
  migraciones desde DESARROLLO.

## Capabilities

### New Capabilities

- `control_informes_contable/control-pasivos-contable`: cruce por tercero, para una cuenta contable de
  pasivos, entre saldo contable, saldo de fondos y saldo de pasivos financieros a una fecha de corte, con su
  detalle por tercero.

### Modified Capabilities

(ninguna: el formulario no tiene specs previas y los controles existentes no cambian)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/111741629-control_informes_contable/` (hoy en
  SOLICITUD APROBADA, sin tomar; se toma con `jkmate-form-checkout` antes de implementar). Eventos:
  `FORM_SCRIPTS` (generarInforme, mostrarDiferencias, mostrarDetallesTodos), `BTNVERDETALLES_CLICK`,
  `FORM_ONLOAD`, nuevos `BTNCONTROLPASIVOS_CLICK` y `CHKDIFERENCIAPASIVOS_CLICK`.
- **Consumidores** (`JKMT_DONDE_SE_USA` en DESARROLLO): el único consumidor de los cuatro SPs y webservices
  es el propio `abm/control_informes_contable` (`FORM_SCRIPTS`, `btnVerDetalles`). Sin consumidores Delphi
  (búsqueda directa en `.pas`/`.dfm`; el índice es del 2026-12-03).
  - `PROC_GEN_CONTROL_INFORMES` (riesgo MEDIO): misma firma; `P_ES_CLIENTE = 2` activa el modo pasivos.
  - `PROC_GET_CONTROL_INFORMES` (riesgo ALTO): agrega el parámetro `P_VER_DIFERENCIA_PASIVOS` y cuatro
    columnas de salida. El webservice y la llamada en `FORM_SCRIPTS` se actualizan en este change.
  - `PROC_GEN_CONTROL_INFORMES_DET` (riesgo MEDIO): misma firma; en modo pasivos arma los informes
    `PASIVOS` y `DEBITOS SIN APLICAR`.
  - `PROC_GET_CONTROL_INFORMES_DET` (riesgo BAJO): agrega columnas de salida.
- **Tools MCP estructurales**: `crear_control` (`btnControlPasivos`, `chkDiferenciaPasivos`,
  `grillaPasivos`), `modificar_control` (`RESPONSIVE` de los botones y checks existentes),
  `agregar_columna_grilla` (cuatro columnas en `grillaDiferencias` y las de `grillaPasivos`),
  `crear_evento_control`, `agregar_parametro_webservice` (`P_VER_DIFERENCIA_PASIVOS` en
  `PROC_GET_CONTROL_INFORMES`), `compilar_y_previsualizar`.
- **Cambios de BD** (DESARROLLO, `db-scripts/control_informes_contable/`):
  - creación en DESARROLLO, desde plenitud-prod: `SEMI_CONTROL_INFORMES`, `SEMI_CONTROL_INFORMES_DETALLE`,
    `PRV_AJUSTAR_FECHA_PAGO_CU_PROV`, `PRV_CTA_CTE_PROVEEDOR_FECHA` y los cuatro `PROC_*_CONTROL_INFORMES*`;
  - `ALTER TABLE` de las dos `SEMI_` (columnas nuevas);
  - nuevo `PRV_GET_PASIVOS_CONTROL_CORTE`;
  - `CREATE OR ALTER` de los cuatro `PROC_*_CONTROL_INFORMES*`.
  - Requiere el script de migración #51 (`PRV_GET_NETEO_PASIVO_MOV`), pendiente en la base local.
- **Dependencias nuevas** en `dependencias.json`: ninguna (los cuatro webservices ya están linkeados).
- **Sin cambios** en `abm/consulta_saldos_pasivos` ni en `abm/pagos_pasivos_financieros`.
