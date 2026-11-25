# proc_cobros_act/cruce-isr-intelsis Specification

## Purpose

Conciliar, a nivel contrato, el archivo ISR de Intelisis al 31/12/2025 (fuente de verdad) contra el
resultado de `PROC_COBROS_ACT` en tepic-prod, de forma repetible y con toda la información necesaria
para que el agente diagnostique cada diferencia hasta que no quede ninguna.

## Requirements

### Requirement: Carga completa del Excel ISR
`TMP_ISR_INTELSIS` SHALL contener una fila por cada fila de datos de la hoja `BD COBROS actual` del
Excel (desde la fila 4), con las 40 columnas de la fila 2 y los mismos nombres. Cada fila guarda su
número de fila en el Excel, el contrato normalizado y el `MOVID` extraído del contrato.

#### Scenario: Cantidad de filas igual al Excel
- **WHEN** termina la carga de `workspace/ISR/ISR INTELSIS AL 31 DIC 2025.xlsx`
- **THEN** `SELECT COUNT(*) FROM TMP_ISR_INTELSIS` devuelve 21.382 y `COUNT(DISTINCT CONTRATO_NORM)` devuelve 14.585

#### Scenario: Valores sin transformar
- **WHEN** se consulta la fila de `NRO_FILA` = 4
- **THEN** `CONTRATO` = 'Servicios Funerarios MA5060', `FACTURA_CFDI` = 'A64F61BC-3E7B-41D1-B836-E2A8C52CF55E', `TIPO_CONTRATO` = 'SERV-0007' y `TOTAL_DEL_PRODUCTO` = 9661, como en el Excel

### Requirement: Puente del contrato Excel a la migración
Cada fila de `TMP_ISR_INTELSIS` SHALL tener resuelto `MIG_ID` con el `MIG_CONTRATO.ID` cuyo
`CONTRATO` normalizado es igual a `CONTRATO_NORM`, y `MIG_CANT_COINCIDENTES` con la cantidad de
registros de `MIG_CONTRATO` que coinciden. Si no coincide ninguno, `MIG_ID` queda en NULL.

#### Scenario: Contrato con migración
- **WHEN** se resuelve el puente para 'Servicios Funerarios MA5060'
- **THEN** `MIG_ID` = 93389 y `MIG_CANT_COINCIDENTES` = 1

#### Scenario: Contrato sin migración
- **WHEN** un contrato del Excel no coincide con ningún `MIG_CONTRATO.CONTRATO`
- **THEN** `MIG_ID` es NULL y `MIG_CANT_COINCIDENTES` = 0

### Requirement: Resultado del SP materializado y regenerable
`TMP_REGENERAR_COBROS_ACT(P_FECHA_HASTA, P_FECHA_CORTE, P_OBSERVACIONES)` SHALL reemplazar el
contenido de `TMP_COBROS_ACT_RES` por el resultado completo de `PROC_COBROS_ACT` con esos
parámetros (las 55 columnas de salida), etiquetado con un número de corrida nuevo.

#### Scenario: Regeneración reemplaza el resultado anterior
- **WHEN** se ejecuta `EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', 'corrida inicial')` dos veces seguidas
- **THEN** `TMP_COBROS_ACT_RES` tiene solo filas con el `NRO_CORRIDA` de la segunda corrida, y su cantidad es igual al `FILAS_RES` que devolvió la regeneración (las filas que entregó `PROC_COBROS_ACT`)

#### Scenario: La corrida queda registrada
- **WHEN** termina una regeneración
- **THEN** `TMP_CRUCE_ISR_CORRIDAS` tiene una fila con el `NRO_CORRIDA` nuevo, los parámetros usados, `P_OBSERVACIONES`, la hora de inicio y fin, las filas del resultado y la cantidad de contratos `AMBOS`, `SOLO_EXCEL` y `SOLO_PROD`

### Requirement: Clasificación por contrato
`TMP_CRUCE_ISR(P_SOLO_DIFERENCIAS)` SHALL devolver una fila por contrato del universo (contratos del
Excel ∪ propuestas presentes en `TMP_COBROS_ACT_RES`) con `CLASIFICACION`: `AMBOS` si el contrato
del Excel llega por `MIG_ID` a una propuesta presente en el resultado, `SOLO_EXCEL` si no llega y
`SOLO_PROD` si la propuesta no corresponde a ningún contrato del Excel.

#### Scenario: Contrato en ambos lados
- **WHEN** 'Servicios Funerarios MA5060' tiene `MIG_ID` 93389 y la propuesta 93389 está en `TMP_COBROS_ACT_RES`
- **THEN** `TMP_CRUCE_ISR(0)` devuelve una sola fila para ese contrato con `CLASIFICACION` = 'AMBOS'

#### Scenario: Contrato solo en el Excel
- **WHEN** un contrato del Excel no tiene `MIG_ID`, o su propuesta no está en `TMP_COBROS_ACT_RES`
- **THEN** su fila tiene `CLASIFICACION` = 'SOLO_EXCEL'

#### Scenario: Propuesta solo en producción
- **WHEN** una propuesta de `TMP_COBROS_ACT_RES` no tiene `MIG_CONTRATO` o su `MIG_CONTRATO.ID` no es el `MIG_ID` de ninguna fila del Excel
- **THEN** su fila tiene `CLASIFICACION` = 'SOLO_PROD' y `CONTRATO_EXCEL` NULL

#### Scenario: Solo diferencias
- **WHEN** se llama `TMP_CRUCE_ISR(1)`
- **THEN** no devuelve ninguna fila `AMBOS`

### Requirement: Datos de diagnóstico en cada fila del cruce
Cada fila de `TMP_CRUCE_ISR` SHALL exponer, para que el agente analice sin consultas adicionales: el
resumen del Excel, los datos de `MIG_CONTRATO` y de sus `MIG_VENTA` (Financiamiento, cancelación,
devolución), la propuesta y su tipo, los contratos JK3 (cantidad, fechas, estados, artículos,
cantidad en la ventana y con crédito) y las filas del resultado del SP.

#### Scenario: Diagnóstico de un contrato solo en el Excel
- **WHEN** se consulta una fila `SOLO_EXCEL` con `MIG_ID` resuelto
- **THEN** la fila trae `COD_PROPUESTA`, `COD_TIPO_PROPUESTA`, `JK_CONTRATOS_CANT`, `JK_FECHA_MIN`, `JK_CONTRATOS_EN_VENTANA`, `JK_VENTANA_CON_CREDITO`, `MIG_FIN_FECHA_MIN` y `EXCEL_FECHA_VENTA_MIN` cargados con los datos actuales de producción

#### Scenario: Datos vivos de producción
- **WHEN** el desarrollador corrige en producción un dato de `CONTRATOS`, `PROPUESTA`, `CREDITOS` o de la migración y se vuelve a consultar `TMP_CRUCE_ISR` sin regenerar
- **THEN** las columnas de diagnóstico reflejan el dato corregido, y `CLASIFICACION` y `RES_FILAS` siguen reflejando la última regeneración

### Requirement: Marcas de motivo
Cada fila de `TMP_CRUCE_ISR` SHALL traer marcas 0/1 (`F_SIN_MIG`, `F_MIG_DUPLICADO`,
`F_SIN_CONTRATOS_JK`, `F_TIPO_EXCLUIDO`, `F_FUERA_VENTANA`, `F_SIN_CREDITO`, `F_SIN_FINANCIAMIENTO`,
`F_FIN_FUERA_VENTANA`, `F_DIF_FILAS`) y `MOTIVO_PRINCIPAL`: la primera marca que aplica según un orden
fijo por clasificación, o 'SIN_CAUSA_DETECTADA'. Son hipótesis de diagnóstico, no un veredicto.

#### Scenario: Contrato con tipo de propuesta excluido por el SP
- **WHEN** un contrato `SOLO_EXCEL` tiene su propuesta con `COD_TIPO_PROPUESTA` 1013 o 1016
- **THEN** `F_TIPO_EXCLUIDO` = 1

#### Scenario: Contrato sin crédito
- **WHEN** la propuesta tiene contratos JK3 con `FECHA` en la ventana del SP y ninguno de ellos tiene crédito según `PROC_CREDITO_DE_CONTRATO`
- **THEN** `F_SIN_CREDITO` = 1 y `JK_VENTANA_CON_CREDITO` = 0

#### Scenario: Ninguna causa conocida
- **WHEN** una fila con diferencia no cumple ninguna marca
- **THEN** `MOTIVO_PRINCIPAL` = 'SIN_CAUSA_DETECTADA'

### Requirement: Historial de diferencias por corrida
Cada regeneración SHALL guardar en `TMP_CRUCE_ISR_HIST`, con su `NRO_CORRIDA`, las filas de
`TMP_CRUCE_ISR(1)` (clasificación, contrato, propuesta, marcas y motivo), para comparar corridas.

#### Scenario: Diferencias que cerraron entre corridas
- **WHEN** se comparan las filas de `TMP_CRUCE_ISR_HIST` de la corrida N con las de la corrida N+1
- **THEN** se obtienen los contratos que figuran en N y no en N+1, y `TMP_CRUCE_ISR_CORRIDAS.OBSERVACIONES` de la corrida N+1 dice qué corrección se hizo antes de ella

#### Scenario: Historial conservado al regenerar
- **WHEN** se regenera por tercera vez
- **THEN** `TMP_CRUCE_ISR_HIST` conserva las filas de las corridas 1 y 2

### Requirement: Escritura en producción con confirmación
Ninguna escritura en tepic-prod (DDL de los `TMP_`, carga del Excel, regeneración, `DROP` final ni
corrección de datos) SHALL ejecutarse sin el ok explícito del desarrollador para esa operación. Los
objetos de este change no escriben en tablas que no tengan prefijo `TMP_`.

#### Scenario: Consulta de análisis
- **WHEN** el agente consulta `TMP_CRUCE_ISR`, `TMP_ISR_INTELSIS`, `TMP_COBROS_ACT_RES` o el historial
- **THEN** solo ejecuta `SELECT` y no necesita confirmación

#### Scenario: Regeneración
- **WHEN** hay que regenerar después de una corrección
- **THEN** el agente pide el ok antes de `EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT`, salvo que el desarrollador haya dado una autorización explícita y vigente limitada a esa operación

### Requirement: Limpieza al terminar
Cuando `TMP_CRUCE_ISR(1)` no devuelva filas (o el desarrollador dé por cerrado el trabajo), todos los
objetos `TMP_` de este change SHALL eliminarse de tepic-prod, o transferirse a otro change que los
reutilice. Si se transfieren, este change SHALL registrar el inventario de lo que queda en tepic-prod,
y el change que los recibe SHALL hacerse cargo del `DROP` final.

#### Scenario: Cierre sin diferencias
- **WHEN** `TMP_CRUCE_ISR(1)` devuelve 0 filas y el desarrollador confirma el `DROP`
- **THEN** tepic-prod no tiene `TMP_ISR_INTELSIS`, `TMP_COBROS_ACT_RES`, `TMP_CRUCE_ISR_CORRIDAS`, `TMP_CRUCE_ISR_HIST`, `TMP_CRUCE_ISR`, `TMP_REGENERAR_COBROS_ACT` ni, si se creó, `TMP_PROC_COBROS_ACT`

#### Scenario: Transferencia a otro change
- **WHEN** el ciclo cerró y los objetos `TMP_` se van a reutilizar en otro change
- **THEN** el documento de diferencias lista los objetos que quedan en tepic-prod y el change que los recibe, y ese change tiene una task con `99-tmp-drop.sql` para eliminarlos
