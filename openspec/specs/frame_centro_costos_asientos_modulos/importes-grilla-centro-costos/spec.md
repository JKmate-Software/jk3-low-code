# importes-grilla-centro-costos Specification

## Purpose

Define cómo se muestran los montos y porcentajes de la grilla de distribución en centros de costo del frame
`frame_centro_costos_asientos_modulos`, según el formato numérico de la empresa.

## Requirements

### Requirement: Columnas numéricas de GRILLA_CENTRO_COSTOS con jk_Numero
Las columnas Monto (`CONTROL_GRID_100845836_3`, `MONTO_ASIGNADO`) y Porcentaje (`CONTROL_GRID_100845836_4`,
`PORCENTAJE`) de `GRILLA_CENTRO_COSTOS` SHALL tener la clase `jk_Numero` y ninguna SHALL tener `jk_Moneda`.

#### Scenario: Monto con el formato de la empresa
- **WHEN** se abre la distribución de un renglón en `MODAL_CENTRO_COSTO` y la grilla muestra un `MONTO_ASIGNADO`
  de 1410000
- **THEN** la columna Monto lo muestra con los separadores de la empresa y sin símbolo de moneda

#### Scenario: Porcentaje con el formato de la empresa
- **WHEN** la grilla muestra un `PORCENTAJE` de 33.333 en una empresa con coma decimal
- **THEN** la columna Porcentaje lo muestra con coma decimal

### Requirement: La distribución sigue calculándose igual
El cambio de clase SHALL NOT alterar los valores que leen los eventos del frame
(`CONTROL_GRID_100845836_3_BLUR`, `CONTROL_GRID_100845836_4_BLUR`, `FCENTROCOSTOASIENTOMODULO_BTNACEPTAR_CLICK`)
ni lo que se graba en `IMPUTACIONES_DET_MOD`.

#### Scenario: Editar monto y aceptar
- **WHEN** se tipea un monto en la columna Monto con el formato de la empresa y se presiona Aceptar
- **THEN** el porcentaje se recalcula sobre el total a imputar y `IMPUTACIONES_DET_MOD` graba el `MONTO` y el
  `PORCENTAJE` numéricos correctos

#### Scenario: Editar porcentaje
- **WHEN** se tipea un porcentaje en la columna Porcentaje
- **THEN** el monto se recalcula sobre el total a imputar y la suma no supera el 100 %

### Requirement: Salir de Porcentaje sin editar no cambia el monto
Al perder el foco la columna Porcentaje, el evento `CONTROL_GRID_100845836_4_BLUR` SHALL recalcular
`MONTO_ASIGNADO` solo si el porcentaje es distinto del que tenía el control al recibir el foco.

#### Scenario: Recorrer Porcentaje sin editarlo
- **WHEN** una fila tiene `MONTO_ASIGNADO` 470000.50 sobre un total de 1410000, la columna Porcentaje muestra 33,33 y
  el usuario entra y sale de esa columna sin cambiar el valor
- **THEN** `MONTO_ASIGNADO` sigue en 470000.50 y los totales no cambian
