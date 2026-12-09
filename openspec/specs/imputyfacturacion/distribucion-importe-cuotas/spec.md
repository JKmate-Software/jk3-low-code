# imputyfacturacion/distribucion-importe-cuotas Specification

## Purpose

Permitir que el operador de `abm/imputyfacturacion` cargue el importe que recibió y que el formulario lo reparta
solo entre las cuotas, de la más vieja a la más nueva, mostrando como saldo a favor lo que sobre.

## Requirements

### Requirement: Reparto del importe recibido entre las cuotas
Al cargar un valor mayor a cero en `TXTIMPORTERECIBIDO`, el formulario SHALL destildar todas las cuotas de
`GRILLACUOTAS`, ponerlas con `CANCELA` = 0 y volver a tildarlas en orden de `FECHA_VENCIMIENTO` ascendente,
asignando a cada una su total (`CAPITAL + INTERES + CALC_GASTOS + PUNITORIO - DESCUENTO`) hasta agotar el
importe. La última cuota alcanzada recibe lo que quede (pago parcial).

#### Scenario: Importe menor que la deuda
- **WHEN** la grilla tiene tres cuotas de 100 con vencimientos 01/09, 01/10 y 01/11 y el operador carga 250 en
  `TXTIMPORTERECIBIDO`
- **THEN** las tres cuotas quedan tildadas con `CANCELA` 100, 100 y 50, el total a cancelar es 250 y
  `TXTSALDOFAVORCOBRO` muestra 0

#### Scenario: Importe exacto
- **WHEN** las cuotas suman 300 y el operador carga 300
- **THEN** todas quedan tildadas por su total y el saldo a favor es 0

#### Scenario: Importe que no alcanza a la primera cuota
- **WHEN** la cuota más vieja es de 100 y el operador carga 40
- **THEN** solo esa cuota queda tildada con `CANCELA` 40 y las demás destildadas con `CANCELA` 0

### Requirement: Orden de reparto por vencimiento entre créditos
El reparto SHALL seguir `FECHA_VENCIMIENTO` ascendente sobre todas las filas de `GRILLACUOTAS`, sin importar
el crédito o configuración (`CODIGO`) ni el orden en que se muestran; a igual vencimiento, se respeta el orden
de la grilla.

#### Scenario: Cuotas de dos créditos intercaladas
- **WHEN** la grilla muestra crédito A cuota 3 (vence 01/09, 300), crédito A cuota 4 (vence 01/10, 300) y
  crédito B cuota 1 (vence 15/09, 250), y el operador carga 700
- **THEN** quedan A-3 con 300, B-1 con 250 y A-4 con 150

### Requirement: Excedente cargado en Cancela
Cuando el operador carga en `CANCELA` (`CONTROL_GRID_11096_16`) de una cuota un valor mayor a su total, el
formulario SHALL dejar esa cuota tildada por su total y repartir el excedente entre las cuotas sin tildar con
vencimiento posterior, con el mismo orden y la misma regla de pago parcial. Un valor menor o igual al total se
comporta como hoy (pago parcial de esa cuota, sin tocar las demás).

#### Scenario: Excedente que alcanza a las siguientes
- **WHEN** hay tres cuotas de 100 sin tildar y el operador carga 250 en `CANCELA` de la más vieja
- **THEN** quedan 100, 100 y 50, las tres tildadas, y el total a cancelar es 250

#### Scenario: Valor menor o igual al total
- **WHEN** el operador carga 60 en `CANCELA` de una cuota de 100
- **THEN** esa cuota queda con 60 y las demás no cambian

### Requirement: Saldo a favor calculado en pantalla
El formulario SHALL mostrar en `TXTSALDOFAVORCOBRO` (solo lectura) el sobrante del reparto. Con
`TXTIMPORTERECIBIDO` cargado, el saldo a favor es el importe menos el total a cancelar y se recalcula ante
cualquier cambio de selección o de `CANCELA`. Sin importe cargado, es el excedente de `CANCELA` que no
alcanzó a ninguna cuota.

#### Scenario: Importe mayor que la deuda
- **WHEN** las cuotas suman 850 y el operador carga 1000 en `TXTIMPORTERECIBIDO`
- **THEN** todas las cuotas quedan tildadas por su total y `TXTSALDOFAVORCOBRO` muestra 150

#### Scenario: Excedente de Cancela mayor que la deuda
- **WHEN** sin importe cargado, las cuotas suman 300 y el operador carga 400 en `CANCELA` de la más vieja
- **THEN** las tres quedan por su total y `TXTSALDOFAVORCOBRO` muestra 100

#### Scenario: Cambio manual después del reparto
- **WHEN** con 1000 en `TXTIMPORTERECIBIDO` y 850 repartidos, el operador destilda una cuota de 300
- **THEN** el total a cancelar pasa a 550 y `TXTSALDOFAVORCOBRO` a 450

### Requirement: Total a cancelar mayor que el importe recibido
Con `TXTIMPORTERECIBIDO` cargado, si el total a cancelar supera el importe, el formulario SHALL impedir la
grabación con un `BSAlert` que informe ambos importes.

#### Scenario: Cuota tildada a mano después del reparto
- **WHEN** con 250 en `TXTIMPORTERECIBIDO` el operador tilda una cuota más y el total a cancelar pasa a 350
- **THEN** al confirmar se muestra el aviso y no se abre el movimiento de fondos

### Requirement: Sin importe recibido, comportamiento actual
Con `TXTIMPORTERECIBIDO` vacío o en 0 y sin excedente en `CANCELA`, el formulario SHALL comportarse como antes
del cambio (tilde de cuotas, `CANCELA` editable, total y grabación) y el saldo a favor SHALL ser 0.

#### Scenario: Operación habitual
- **WHEN** el operador no carga importe y tilda cuotas como hasta ahora
- **THEN** la selección, los totales y la grabación son idénticos a los previos al cambio

### Requirement: No combinable con un saldo a favor existente
Si el operador seleccionó un saldo a favor existente con `BtnPagoCuenta`, el formulario SHALL deshabilitar
`TXTIMPORTERECIBIDO` y no generar saldo a favor por excedente de `CANCELA`; al quitar esa selección, el
importe vuelve a habilitarse.

#### Scenario: Saldo existente seleccionado
- **WHEN** el operador elige un saldo a favor con `BtnPagoCuenta`
- **THEN** `TXTIMPORTERECIBIDO` queda deshabilitado y vacío, y `TXTSALDOFAVORCOBRO` en 0
