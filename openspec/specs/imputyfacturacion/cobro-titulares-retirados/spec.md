# imputyfacturacion/cobro-titulares-retirados Specification

## Purpose

Permitir que en Imputación y Facturación (`abm/imputyfacturacion`) se cobren las cuotas de titulares dados de baja en
los estados que la instalación declara reactivables, sin abrir el cobro de esos estados en otros procesos.

## Requirements

### Requirement: Deuda de titulares en estados de baja reactivables
`PROC_CONSULTA_DEUDA_CONFIG` SHALL devolver las cuotas de una `CONFIG_CUOTAS_PERIODICAS` cuando su
`COD_ESTADO_DEUDA` cumple `ESTADOS_DEUDAS.ACTIVA = 1 AND ESTADOS_DEUDAS.PERMITIR_IMPUTAR = 1` (comportamiento actual)
**o** figura en la lista de la macro `ESTREACORI` de `CONFIGURACION_GENERAL` (`VALOR_CARACTER`, códigos separados por
coma). Los demás filtros de cuota no cambian: `FECHA_PAGO IS NULL`, `FECHA_RENDICION IS NULL`, `ANULADO <> 1`,
`COD_PREIMPRESION IS NULL` y el corte por `SUSPENDIDO_HASTA`. Aplica a cualquier `TIPOS_VENCIMIENTOS` del contrato.

#### Scenario: Titular retirado con cuotas impagas
- **WHEN** en Plenitud (`ESTREACORI = '2008,5000'`) se busca la configuración 476844 (estado 2008, Vencimiento 1, cuotas
  10 a 12 impagas y no anuladas) y se ejecuta `consultaDeudaAgrupSemi`
- **THEN** la grilla `GRILLACUOTAS` muestra las cuotas 10, 11 y 12 y se pueden seleccionar y cobrar con
  `setProcesarPagosYF`

#### Scenario: Titular retirado de Vencimiento 2 o 3
- **WHEN** la configuración está en un estado de `ESTREACORI` y su contrato es de Vencimiento 2 o 3
- **THEN** sus cuotas impagas también aparecen en la grilla y se pueden cobrar

#### Scenario: Cuotas anuladas de un titular retirado
- **WHEN** la configuración está en un estado de `ESTREACORI` y sus cuotas impagas tienen `ANULADO = 1`
- **THEN** esas cuotas no aparecen en la grilla

#### Scenario: Estado de baja fuera de la macro
- **WHEN** la configuración está en un estado con `ACTIVA = 0` o `PERMITIR_IMPUTAR = 0` que no figura en `ESTREACORI`
- **THEN** sus cuotas no aparecen, igual que hoy

#### Scenario: Instalación sin la macro configurada
- **WHEN** `ESTREACORI` no existe, está vacía o no es una lista de números separados por coma
- **THEN** `PROC_CONSULTA_DEUDA_CONFIG` filtra solo por `ACTIVA = 1 AND PERMITIR_IMPUTAR = 1`, sin error

### Requirement: Solicitudes en estados de baja reactivables en la lista de deudas
`PROC_GET_DEUDAS_X_CLIE` (browser `getDeudasXClie`, la lista de deudas que el operador elige después de buscar al
cliente) SHALL incluir, en sus ramas de `CUOTAS_PERIODICAS` (por configuración, cliente y propuesta), las
configuraciones cuyo `COD_ESTADO_DEUDA` figura en `ESTREACORI`, además de las de estado con `ACTIVA = 1`. Las ramas de
créditos (`CUOTAS`) y de documentos de fondos no cambian.

#### Scenario: Cliente retirado en la lista de deudas
- **WHEN** en DESARROLLO (`ESTREACORI = '23,1014'`) se busca por documento a la cliente 1433977 (188715), cuya
  configuración 36885 está en estado 23
- **THEN** `getDeudasXClie` lista la configuración 36885 y, al elegirla, la grilla muestra la cuota 41 (antes:
  "No se seleccionó ninguna deuda para este cliente")

#### Scenario: Lista sin la macro configurada
- **WHEN** `ESTREACORI` no existe, está vacía o no es una lista de números separados por coma
- **THEN** `PROC_GET_DEUDAS_X_CLIE` lista solo las configuraciones con estado `ACTIVA = 1`, igual que antes

#### Scenario: Crédito en estado de baja
- **WHEN** el cliente tiene un crédito en un estado con `ACTIVA = 0`, aunque ese estado figure en `ESTREACORI`
- **THEN** el crédito no aparece en la lista, igual que antes
