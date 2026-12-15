# proc_cobros_act/cruce-isr-importes Specification

## Purpose

Conciliar los importes del archivo ISR de Intelisis al 31/12/2025 contra el resultado de
`PROC_COBROS_ACT` en tepic-prod, por contrato de Intelisis y por renglón, de forma repetible y con
datos de diagnóstico, hasta que no queden diferencias o queden aceptadas.

## Requirements

### Requirement: Objetos heredados del cruce de cantidades
Antes de crear sus objetos, el change SHALL verificar que en tepic-prod siguen los 7 objetos `TMP_`
heredados de `apt-isr-intelsis-cruce-cobros-act` (`TMP_ISR_INTELSIS`, `TMP_COBROS_ACT_RES`,
`TMP_CRUCE_ISR_CORRIDAS`, `TMP_CRUCE_ISR_HIST`, `TMP_CRUCE_ISR`, `TMP_REGENERAR_COBROS_ACT`,
`TMP_PROC_COBROS_ACT`), con el Excel completo y la corrida 4 sin diferencias de cantidad.

#### Scenario: Herencia intacta
- **WHEN** se consultan `RDB$RELATIONS`, `RDB$PROCEDURES` y las tablas heredadas
- **THEN** existen los 7 objetos, `COUNT(*)` de `TMP_ISR_INTELSIS` es 21.382, `TMP_COBROS_ACT_RES` tiene solo filas de la última corrida y `TMP_CRUCE_ISR(1)` devuelve 0 filas

### Requirement: Emparejamiento por renglón
`TMP_EMPAREJAR_ISR(P_NRO_CORRIDA)` SHALL reemplazar `TMP_ISR_PAR` por el emparejamiento de la corrida
vigente. Cada fila de `TMP_ISR_INTELSIS` se empareja con a lo sumo un contrato de `TMP_COBROS_ACT_RES`
de la misma propuesta (`MIG_ID` → `MIG_CONTRATO.COD_PROPUESTA`), y cada contrato con a lo sumo una
fila. Primero busca la misma familia de artículo: los 5 primeros caracteres de `TIPO_CONTRATO` del
Excel contra `DET_COMPROBANTES.COD_ARTICULO` (`METODO` = 'ARTICULO'). Si no hay, busca cualquier
contrato libre de la propuesta (`METODO` = 'SOLO_TOTAL'). Entre candidatos, elige el
`TOTAL_DEL_PRODUCTO` más cercano. Lo que queda sin pareja, de cualquiera de los dos lados, se registra
con `METODO` = 'SIN_PAR'.

#### Scenario: Contrato con dos artículos
- **WHEN** se empareja el contrato de Intelisis CEN6894 (filas 18.859 ATAU-4200 y 18.860 SERV-0007; propuesta 122913)
- **THEN** `TMP_ISR_PAR` tiene la fila 18.859 con el contrato 138156 (ATAU-4200) y la 18.860 con el 138155 (SERV-0007), ambas con `METODO` 'ARTICULO'

#### Scenario: Sin pareja
- **WHEN** un contrato de Intelisis tiene más filas en el Excel que contratos JK en el resultado
- **THEN** la fila sobrante figura en `TMP_ISR_PAR` con `COD_CONTRATO` NULL y `METODO` 'SIN_PAR', y ningún contrato JK figura en más de una fila

### Requirement: Cruce de importes por contrato y por renglón
`TMP_CRUCE_IMPORTES(P_NIVEL, P_TOLERANCIA)` SHALL devolver una fila por cada una de las 16 columnas de
importe cuya diferencia en valor absoluto es `P_TOLERANCIA` o más (NULL como 0; tolerancia NULL = 1, es decir, una diferencia menor a $1 se descarta),
con `DIFERENCIA` = `VALOR_JK` - `VALOR_EXCEL`. Las 16 columnas son `PRECIO_DE_VENTA_SIN_IVA`, `IVA`,
`TOTAL_DEL_PRODUCTO`, `SALDO_TOTAL`, los 6 `ABONOS_*`/`IVA_*`, las 2 `BONIFICACIONES_*`, las 2
`DEVOLUCIONCONTRATO*` y las 2 `IMPORTECANCELACION*`. Con `P_NIVEL` 'C' compara las sumas de cada contrato
de Intelisis contra las de los contratos JK de su propuesta. Con 'R' compara cada pareja de
`TMP_ISR_PAR`: un renglón sin pareja sale una sola vez con `COLUMNA` 'SIN_PAR'. Es de solo lectura.

#### Scenario: Diferencia a nivel contrato
- **WHEN** la suma de `ABONOS_TOTAL_ANIO_ACT` de las filas de CEN6894 es 29.142,4999 (13.550,0003 + 15.592,4996) y la de sus contratos JK es 32.157,50 (16.400 + 15.757,50), según los datos de la corrida 4
- **THEN** `TMP_CRUCE_IMPORTES('C', 0.01)` devuelve una fila con `CONTRATO_EXCEL` del CEN6894, `COD_PROPUESTA` 122913, `COLUMNA` 'ABONOS_TOTAL_ANIO_ACT' y `DIFERENCIA` de 3.015,0001

#### Scenario: Dentro de la tolerancia
- **WHEN** `PRECIO_DE_VENTA_SIN_IVA` vale 12.284,4828 en el Excel y 12.284,483 en JakeMate
- **THEN** `TMP_CRUCE_IMPORTES('R', 0.01)` no devuelve esa columna para esa pareja

#### Scenario: Diagnóstico por renglón
- **WHEN** se consulta `TMP_CRUCE_IMPORTES('R', 0.01)`
- **THEN** cada fila trae `NRO_FILA`, `COD_CONTRATO`, `METODO_PAR`, `ARTICULO_EXCEL`, `ARTICULO_JK`, `FECHA_JK`, `PLAZO_*`, `ESTATUS_*` y `CFDI_*` de los dos lados

### Requirement: Regeneración con cruce de importes
`TMP_REGENERAR_COBROS_ACT(P_FECHA_HASTA, P_FECHA_CORTE, P_OBSERVACIONES, P_TOLERANCIA)` v2 SHALL hacer
lo mismo que la versión heredada. Además SHALL ejecutar `TMP_EMPAREJAR_ISR` y guardar en
`TMP_CRUCE_IMP_HIST` las filas de `TMP_CRUCE_IMPORTES` de ambos niveles con su `NRO_CORRIDA`. También
SHALL completar en `TMP_CRUCE_ISR_CORRIDAS` la tolerancia, las filas sin pareja, los contratos con
diferencia de importes y la cantidad de diferencias por nivel, y devolverlos.

#### Scenario: Primera corrida del change
- **WHEN** se ejecuta `TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', '<obs>', 0.01)`
- **THEN** devuelve `NRO_CORRIDA` 5, con `CANT_SOLO_EXCEL` = 0 y `CANT_SOLO_PROD` = 0; `TMP_CRUCE_IMP_HIST` de la corrida 5 tiene `CELDAS_DIF_IMP_C` filas de nivel 'C' y `CELDAS_DIF_IMP_R` de nivel 'R'

#### Scenario: El cruce de cantidades no se rompe
- **WHEN** una corrección de importes cambia la copia `TMP_PROC_COBROS_ACT`
- **THEN** la corrida siguiente sigue con `CANT_SOLO_EXCEL` = 0 y `CANT_SOLO_PROD` = 0; si no, la corrección se revisa antes de seguir

### Requirement: Escritura en producción con confirmación
Ninguna escritura en tepic-prod (DDL, regeneración, corrección de datos o `DROP` final) SHALL
ejecutarse sin el ok explícito del desarrollador para esa operación. Cada corrección de datos lleva
su script de rollback, extraído antes de aplicarla. Los objetos del change no escriben en tablas sin
prefijo `TMP_`.

#### Scenario: Consulta de análisis
- **WHEN** el agente consulta `TMP_CRUCE_IMPORTES`, `TMP_ISR_PAR` o el historial
- **THEN** solo ejecuta `SELECT` y no necesita confirmación

### Requirement: Limpieza final del cruce ISR
Al cerrar el ciclo de importes, todos los objetos `TMP_` del cruce ISR, heredados y nuevos, SHALL
eliminarse de tepic-prod con `sql-prod/99-tmp-drop.sql`, después de copiar
`TMP_CRUCE_ISR_CORRIDAS` al documento de diferencias.

#### Scenario: Cierre
- **WHEN** el desarrollador confirma el `DROP`
- **THEN** `RDB$RELATIONS`/`RDB$PROCEDURES` no devuelven ninguno de los 19 objetos de `99-tmp-drop.sql` (los 18 `TMP_` más `PROC_COBROS_ACT`)
