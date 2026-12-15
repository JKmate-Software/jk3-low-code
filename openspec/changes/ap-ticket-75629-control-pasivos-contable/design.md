# Design

## Context

Ver proposal.md (Why). `abm/control_informes_contable` (111741629) arma un control con
`PROC_GEN_CONTROL_INFORMES(P_FILTRO, P_COD_DATO_EJERCICIO, P_FECHA_DESDE, P_FECHA_HASTA, P_COD_CUENTA,
P_ES_CLIENTE)`: carga `SEMI_CONTROL_INFORMES` por `TRANSACCION` (= `FILTRO`, de `GEN_TABLA_FILTRO`) y
`NRO_DOC_TERCERO`, con `OPERATIVO` (`PROC_LIST_CONTROL_ASI_CONTABLE`, debe - haber), `SALDOS_3RO`
(`LIST_BALANCE_PRUEBA_3RO_CONTAB`) y CxC o CxP según `P_ES_CLIENTE` (1/0). La cuenta se pasa a esos
listados por `TABLA_TEMPORAL_FILTRO` (`CLAVE_UNICA = P_COD_CUENTA`). `PROC_GET_CONTROL_INFORMES` filtra por
los checks; `PROC_GEN/GET_CONTROL_INFORMES_DET` arman y leen `SEMI_CONTROL_INFORMES_DETALLE` por
`NOMBRE_INFORME` para las grillas de detalle.

Estado de las bases (consultado el 2026-12-10):
- plenitud-prod tiene todos esos objetos. DESARROLLO tiene el formulario y sus cuatro webservices, pero no
  las dos tablas `SEMI_`, los cuatro SPs, `PRV_AJUSTAR_FECHA_PAGO_CU_PROV` ni `PRV_CTA_CTE_PROVEEDOR_FECHA`.
  Sí tiene `PROC_LIST_CONTROL_ASI_CONTABLE`, `LIST_BALANCE_PRUEBA_3RO_CONTAB`,
  `PROC_CUENTAS_X_COBRAR_PLENITUD`, `PROC_CUENTAS_X_PAGAR_PLENITUD` y `PROC_GET_CUENTAS`.
- DESARROLLO no tiene `PRV_GET_NETEO_PASIVO_MOV` y su `PRV_GET_SALDOS_PASIVOS_CORTE` es la versión del
  2026-10-19 (sin neteo): falta el script de migración #51 (`apt-pagos-pasivos-revertidos-neteo-debitos`).
- En Plenitud las 20 cuentas de fondos con `GENERA_PAGO_PASIVO = 1` apuntan cada una a una cuenta contable
  distinta, todas con `ASIGNA_TERCEROS = 1`.

## Goals / Non-Goals

**Goals:**
- Que `DIFERENCIA_PASIVOS` de un tercero se explique entera por los débitos sin aplicar de su detalle.
- Reusar el cálculo de pasivos de Pagos Pasivos Financieros (revertidos, reversiones, neteo, pagos
  revertidos) sin tocar `abm/consulta_saldos_pasivos` ni `abm/pagos_pasivos_financieros`.

**Non-Goals:**
- Controlar todas las cuentas de pasivo en una sola corrida (se mantiene una cuenta por vez).
- Grilla de meses x cuentas: el control "mes a mes" se corre con `dteFechaHasta` en cada fin de mes.
- Corregir datos de Plenitud (pagos mal aplicados, pasivos ficticios): el control los muestra.
- Cambiar los controles de clientes y proveedores, o pasar sus columnas existentes a `jk_Numero` (se
  señala aparte, GRID-02).

## Decisions

1. **Modo pasivos con `P_ES_CLIENTE = 2`.** Mantiene la firma de `PROC_GEN_CONTROL_INFORMES` y su
   webservice. Con 2, el SP valida cuenta, fecha hasta y que existan cuentas de fondos de pasivos para esa
   cuenta, calcula `OPERATIVO` y `SALDOS_3RO` igual que hoy y, en lugar de CxC/CxP, suma fondos y pasivos.
   - Alternativa: un SP `PROC_GEN_CONTROL_PASIVOS` aparte. Se descarta porque duplicaría el armado de
     `OPERATIVO`/`SALDOS_3RO` y el manejo del filtro.
2. **`SEMI_CONTROL_INFORMES` guarda el modo y la cuenta**: columnas nuevas `TIPO_CONTROL SMALLINT`
   (0 proveedores, 1 clientes, 2 pasivos) y `COD_CUENTA_CONTROL INTEGER`, más `FONDOS_NETO`, `PASIVOS`,
   `DIFERENCIA_FONDOS` y `DIFERENCIA_PASIVOS DECIMAL(18,3) DEFAULT 0`. Así
   `PROC_GEN_CONTROL_INFORMES_DET` sabe qué detalle armar sin cambiar su firma (`P_FILTRO`,
   `P_NRO_DOCUMENTO`).
3. **Cálculo en privados nuevos, sin modificar `PRV_GET_SALDOS_PASIVOS_CORTE`.**
   - `PRV_GET_TERCERO_DOC(P_COD_CLIENTE, P_COD_PROVEEDOR, P_COD_EMPLEADO)` devuelve `TERCERO` y
     `NRO_DOCUMENTO` con la misma precedencia que Pagos Pasivos (gana cliente, después empleado, después
     proveedor).
   - `PRV_GET_PASIVOS_CONTROL_CORTE(P_COD_CUENTA_CONTABLE, P_FECHA_CORTE)` es selectable y devuelve una fila
     por pasivo (`TIPO = 'Pasivo'`: monto neto, pagado al corte y saldo, también los de saldo <= 0) y una
     por débito sin aplicar (`TIPO = 'Débito sin aplicar'`), con tercero, comprobante, fecha y leyenda.
     Repite el `FOR SELECT` de `PRV_GET_SALDOS_PASIVOS_CORTE`, sin fecha desde ni filtro de saldo, y llama a
     `PRV_GET_NETEO_PASIVO_MOV`.
   - Débito sin aplicar, por movimiento (no revertido, no "Reversión de fondos", fecha <= corte) + cuenta +
     tercero: `SUM(DEBE)` menos lo aplicado en `PAGOS_PASIVOS` con ese movimiento como pago a pasivos
     vigentes (alta no revertida y <= corte) **del mismo tercero**, menos lo neteado en el mismo movimiento (suma de
     `PRV_GET_NETEO_PASIVO_MOV` de sus renglones al haber de ese tercero). Se lista si da > 0.
   - `PRV_GET_FONDOS_CONTROL_CORTE(P_COD_CUENTA_CONTABLE, P_FECHA_CORTE)` devuelve `NRO_DOCUMENTO`,
     `TERCERO` y `SALDO` (debe - haber) agrupado por tercero.
   - Con estas definiciones, `PASIVOS - FONDOS_NETO = -(débitos sin aplicar)` por tercero. Los revertidos y
     sus reversiones se compensan en fondos y quedan fuera de pasivos y débitos.
   - Alternativa: un parámetro `P_INCLUIR_SIN_SALDO` en `PRV_GET_SALDOS_PASIVOS_CORTE`. Se descarta porque
     cambia la firma de un objeto ya en producción, que consume `PROC_LIST_SALDOS_PASIVOS_CORTE`. La
     duplicación del `FOR SELECT` queda documentada en el encabezado de ambos.
4. **Signo.** `FONDOS_NETO` y `PASIVOS` se guardan como debe - haber, igual que `OPERATIVO` (CxP ya se
   invierte con `0 -`). `DIFERENCIA_FONDOS = FONDOS_NETO - SALDOS_3RO` y
   `DIFERENCIA_PASIVOS = PASIVOS - FONDOS_NETO`.
5. **Clave de tercero = `NRO_DOC_TERCERO`**, con `MERGE` como hoy. Un cliente y un proveedor con el mismo
   documento quedan en una sola fila (pasa también con el balance de terceros). Los renglones sin tercero se
   agrupan en documento `''` con nombre `(sin tercero)`: no se descartan, porque también descuadran.
6. **Detalle.** En modo 2, `PROC_GEN_CONTROL_INFORMES_DET` arma `OPERATIVO` (igual que hoy) y el nuevo
   informe `PASIVOS` desde `PRV_GET_PASIVOS_CONTROL_CORTE` filtrado por documento. No arma `CUENTA X` ni
   `CUENTA CORRIENTE`, que son de proveedores. `SEMI_CONTROL_INFORMES_DETALLE` suma `TIPO VARCHAR(20)`,
   `MONTO_ORIGINAL` y `PAGADO DECIMAL(18,3)`; `PROC_GET_CONTROL_INFORMES_DET` agrega esas tres salidas.
7. **Filtro de diferencias.** `PROC_GET_CONTROL_INFORMES` recibe `P_VER_DIFERENCIA_PASIVOS` al final y
   devuelve las cuatro columnas nuevas. Si se marca, entran los terceros con `DIFERENCIA_FONDOS` o
   `DIFERENCIA_PASIVOS` distinta de 0. El webservice suma el parámetro (`agregar_parametro_webservice`) y su
   `SSQL` (`modificar_webservice`).
8. **Formulario.**
   - `btnControlPasivos` en la fila `CONTROL_FORM_1117411104`: los cuatro controles pasan a `col-md-3`.
   - `chkDiferenciaPasivos` en la fila `CONTROL_FORM_1117411107`: los cuatro checks pasan a `col-md-3`.
   - Columnas nuevas en `grillaDiferencias`: `FONDOS_NETO`, `PASIVOS`, `DIFERENCIA_FONDOS`,
     `DIFERENCIA_PASIVOS`, con `jk_Numero`.
   - `grillaPasivos` (SELGRID, `col-md-12`) en `CONTROL_FORM_1117411115`, con `TIPO`, `NRO_COMPROBANTE`,
     `FECHA`, `CONCEPTO`, `MONTO_ORIGINAL`, `PAGADO` y `SALDO` (numéricas con `jk_Numero`).
   - En `FORM_SCRIPTS`: `generarInforme(tipoControl)` recibe 0/1/2 y lo guarda en `varGlobales.tipoControl`;
     `mostrarDiferencias` manda el check nuevo; `mostrarDetallesTodos` llena `grillaPasivos` solo en modo 2.
     `mostrarDetalle` limpia la grilla (`FuncionesGrillas.limpiarGrilla`) cuando no hay filas, para no
     dejar el detalle de un tercero anterior. Los callbacks de error nuevos usan `BSAlert`.
9. **Base de trabajo: DESARROLLO, trayendo de Plenitud lo que falta** (decidido con el desarrollador).
   - Primero se aplica el #51 desde la GUI de ClienteFlutterMigraciones.
   - Después se crean las dos tablas `SEMI_` y los seis SPs tal como están en plenitud-prod. Esa versión es
     también el rollback de los `CREATE OR ALTER` del change.
   - Los scripts quedan en UTF-8 con los acentos originales, sin caracteres por encima de U+00FF.

## Risks / Trade-offs

- [El `CREATE TABLE` de las `SEMI_` llega a la subida de migraciones y falla en Plenitud, donde ya existen]
  -> Al archivar, se excluyen de la previsualización (no se adoptan ni se suben) las filas de
  `00-base-semi-control-informes.sql`. Los `CREATE OR ALTER` de los SPs traídos de Plenitud son
  idempotentes y pueden subirse.
- [Un pago de un tercero aplicado al pasivo de otro tercero: queda como débito sin aplicar del primero, y el
  pasivo del segundo baja sin que bajen sus fondos, así que su `DIFERENCIA_PASIVOS` no tiene débito que la
  explique] -> El total de la cuenta sigue cerrando. Es justamente un error de aplicación que el control
  debe mostrar; el detalle del segundo muestra el pasivo con el pago.
- [Un pago revertido después del corte ya no está en `PAGOS_PASIVOS`: no se descuenta del pasivo, y su
  débito figura sin aplicar] -> La diferencia se compensa dentro del mismo tercero. Es la limitación ya
  aceptada en `consulta_saldos_pasivos`.
- [Diferencia de fondos por saldos iniciales: el balance de terceros incluye la apertura del ejercicio y
  fondos acumula desde el primer movimiento] -> En Plenitud los saldos iniciales están cargados en fondos
  (S-0101-*), así que coinciden. Si en otra base no lo están, `DIFERENCIA_FONDOS` lo muestra.
- [Rendimiento: una llamada a `PRV_GET_NETEO_PASIVO_MOV` por renglón al haber de la cuenta, sin fecha
  desde] -> El control es de una sola cuenta. Las consultas van por PK de `DET_MOVIMIENTOS_FONDOS`. Se mide
  con la 23600501 (la de más movimientos) en la verificación.
- [`PROC_GEN_CONTROL_INFORMES` corre `PRV_AJUSTAR_FECHA_PAGO_CU_PROV` (UPDATE de `CUOTAS_PROVEEDORES`) con
  `PRJ_PLENITUD`] -> Comportamiento existente, que también se da en modo 2. No se cambia.

## Migration Plan

1. Aplicar el #51 en DESARROLLO desde la GUI de ClienteFlutterMigraciones.
2. `jkmate-apply`, en orden: `00-base-semi-control-informes.sql`, `01-base-prv-control-informes.sql` y
   `02-base-proc-control-informes.sql` (versión Plenitud), extracción de rollback, `03-alter-semi-control-
   informes.sql`, `04-prv-control-pasivos.sql` y `05-proc-control-informes-pasivos.sql`. Después, la
   estructura del formulario.
3. Al archivar se suben las migraciones sin el `00-` (ver Risks).
4. Rollback: aplicar `rollback/proc-control-informes-rollback.sql` (versión Plenitud de los cuatro SPs) y
   borrar los tres privados nuevos con los `DROP` de su encabezado. Las columnas nuevas de las `SEMI_` pueden
   quedar: son de staging y tienen default 0.
