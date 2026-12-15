## Purpose

Panel JK3 de OMSA que reproduce el cubo Desktop "Origen y Aplicación de Fondos Detallado" y clasifica
los ingresos por grupo de plan del cliente (OMSA / Básico y Comunidad), para ver cuánto ingresa por
cada línea de planes.

## ADDED Requirements

### Requirement: Panel con rango de fechas
El panel "Origen y Aplicacion de Fondos Detallado" (`PANELES`) de la base de OMSA SHALL obtener sus
datos de `PROC_LIST_ORIGEN_APLI_DET_PLAN(:FECHA_DESDE, :FECHA_HASTA)` y SHALL pedir los parámetros
`FECHA_DESDE` y `FECHA_HASTA` (`PARAMETROS_PANELES`, tipo `Fecha`). El rango es libre (semana, mes,
año).

#### Scenario: Consulta de un mes
- **WHEN** el usuario abre el panel en el visor "Cubos Paneles", carga `FECHA_DESDE` = 01/11/2026 y
  `FECHA_HASTA` = 30/11/2026 y lo ejecuta
- **THEN** el panel muestra los movimientos de fondos de noviembre de 2026, sin error

#### Scenario: Período con tipos de comprobante de más de 40 caracteres
- **WHEN** el rango incluye cobros con el tipo "Recibo Cobranza Parque Digital (Electronicos)"
  (45 caracteres)
- **THEN** el panel se ejecuta sin "string right truncation" y muestra el tipo completo en
  "Tipo Comprobante Usuario" (`TIPO_COMPROBANTE`)

### Requirement: Mismos totales que el cubo Desktop
El total de DEBE (`DEBE_DET`) y de HABER (`HABER_DET`) del panel, por cuenta y por Tipo Resultado,
SHALL coincidir con el de `ORIGEN_APLI_DETAL` para el mismo rango. Separar los ingresos por grupo de
plan no SHALL agregar ni quitar importes.

#### Scenario: Totales por cuenta
- **WHEN** se ejecuta el panel con noviembre de 2026
- **THEN** la suma de DEBE y de HABER por `CUENTA` y `TIPO_RESULTADO` es igual a la de
  `SELECT CUENTA, TIPO_RESULTADO, SUM(DEBE_DET), SUM(HABER_DET) FROM ORIGEN_APLI_DETAL('2026-11-01', '2026-11-30') GROUP BY 1, 2`

#### Scenario: Recaudo repartido entre grupos
- **WHEN** un recaudo CBU de 6.121.900 se reparte entre OMSA / BASICO y COMUNIDAD
- **THEN** las partes suman 6.121.900 y el total de la cuenta "RECAUDO CREDICOOP CBU" no cambia

### Requirement: Grupo de plan de cada ingreso
Cada renglón de ingreso (`TIPO_RESULTADO = 'INGRESO'`) SHALL llevar en `GRUPO_PLAN` el grupo de la
cuota cobrada (`CUOTAS_PERIODICAS.COD_CONFIGURACION`, que el cliente ve como "Carnet"):
- 1 a 10.000: `OMSA / BASICO`.
- 10.001 a 13.418: `COMUNIDAD`.
- Mayor a 13.418: `COMUNIDAD` si el grupo tiene un integrante de plan 32 (PLAN COMUNIDAD), y
  `OMSA / BASICO` si lo tiene de plan 33 (PLAN BASICO) o 34 (PLAN OMSA). Si no tiene ninguno de esos
  planes, `OTROS INGRESOS`.

Un ingreso que no es cobro de cuotas (transferencias de fondos, recaudo de tarjeta, otros cobros)
SHALL ir a `OTROS INGRESOS`. Un renglón de egreso SHALL llevar `NO APLICA`.

#### Scenario: Carnet del sistema viejo
- **WHEN** se cobra una cuota del carnet 4.263 con un "Recibo Cobranza Maipu Digital (Efectivo)"
- **THEN** el renglón de ingreso de ese recibo lleva `GRUPO_PLAN = 'OMSA / BASICO'`

#### Scenario: Carnet nuevo de plan Comunidad
- **WHEN** se cobra una cuota del carnet 13.459, cuyos integrantes vigentes son de plan 32
- **THEN** el renglón de ingreso lleva `GRUPO_PLAN = 'COMUNIDAD'`

#### Scenario: Ingreso que no es cobro de cuotas
- **WHEN** el período tiene una "TRANSFERENCIA FONDOS (MAIPU)"
- **THEN** su renglón de ingreso lleva `GRUPO_PLAN = 'OTROS INGRESOS'`

#### Scenario: Egreso
- **WHEN** el período tiene un pago a proveedor
- **THEN** su renglón lleva `TIPO_RESULTADO = 'EGRESO'` y `GRUPO_PLAN = 'NO APLICA'`

### Requirement: Un cobro de cuotas de varios grupos se reparte
Si un movimiento de ingreso cobra cuotas de carnets de grupos distintos, el panel SHALL repartir su
importe entre los grupos en proporción al total de las cuotas de cada grupo, y las partes SHALL
sumar el importe original.

#### Scenario: Recibo con cuotas de dos grupos
- **WHEN** un recibo de 30.000 cobra una cuota de 10.000 del carnet 500 y otra de 20.000 del carnet
  10.500
- **THEN** el panel muestra 10.000 en `OMSA / BASICO` y 20.000 en `COMUNIDAD` para ese recibo

### Requirement: Débitos automáticos por CBU por grupo
Un "Recaudo Credicoop CBU" SHALL repartirse entre los grupos según las cuotas que cobran los "Recibos
Credicoop CBU" que lo componen:
- Los recibos que lo referencian (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_FONDO_REF`).
- Si ninguno lo referencia, los recibos del mismo día, sin referencia, que debitan la cuenta puente
  que el recaudo acredita ("COBRANZA CBU (DEBITOS AUTOMATICOS)").

Si no se encuentra ningún recibo con cuotas, el recaudo SHALL ir completo a `OTROS INGRESOS`.

#### Scenario: Recaudo con recibos referenciados
- **WHEN** el recaudo 4494 (30/10/2026, 4.800.000) tiene 235 recibos que lo referencian
- **THEN** su importe se reparte entre los grupos en proporción a las cuotas de esos recibos y las
  partes suman 4.800.000

#### Scenario: Recaudo sin recibos referenciados
- **WHEN** el recaudo 5570 (31/10/2026, 3.205.400) no tiene recibos que lo referencien y hay 144
  recibos del 31/10 sin referencia
- **THEN** su importe se reparte según las cuotas de esos 144 recibos

### Requirement: Disposición del visor
El panel SHALL agrupar las filas en este orden: Tipo Resultado › Grupo de plan › Cuenta › Detalle ›
Comprobante › Fecha Mov › Tipo Comprobante Usuario › Proveedor, con las columnas DEBE (`DEBE_DET`) y
HABER (`HABER_DET`) sumadas por grupo. El resto de las dimensiones del cubo Desktop SHALL quedar en la
barra, una vez cada una, con las mismas etiquetas que el panel del #75682. Ninguna dimensión SHALL
usar la posición `Columna`, que el visor no muestra.

#### Scenario: Totales por grupo dentro de los ingresos
- **WHEN** el usuario ejecuta el panel con noviembre de 2026 sin cambiar la disposición
- **THEN** debajo de INGRESO ve los grupos `OMSA / BASICO`, `COMUNIDAD` y `OTROS INGRESOS`, cada uno
  con su subtotal de DEBE, y el total de INGRESO es la suma de los tres

### Requirement: Acceso y exportación
El panel SHALL ser visible para todos los usuarios con acceso al visor (`FILTRA_USUARIOS = 0`) y
SHALL permitir exportar los datos (`PERMITE_EXPORTAR_DATOS = 1`).

#### Scenario: Exportar
- **WHEN** un usuario de OMSA sin filas en `PANELES_USUARIOS` abre el visor "Cubos Paneles"
- **THEN** el panel figura en la lista y puede exportar sus datos
