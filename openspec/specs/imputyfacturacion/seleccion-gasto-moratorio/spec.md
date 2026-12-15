# imputyfacturacion/seleccion-gasto-moratorio Specification

## Purpose

Definir cómo elige el cajero el gasto de moratorio en Imputación y Facturación (`abm/imputyfacturacion`): primero la
categoría de gasto del perfil y después el gasto de esa categoría, y qué valor se envía como `COD_GASTO` al procesar el
cobro.

## Requirements

### Requirement: Gasto de moratorio elegido por categoría y gasto
El formulario SHALL mostrar en `SelectCatClientePun` ("Cat. Cliente Moratorio") las categorías de gasto del perfil de
imputación elegido (`PROC_GET_CAT_GAST_X_PERF`) y en `SelectGastoPun` ("Gasto Moratorio") los gastos de la categoría
elegida (`PROC_GET_GASTOS_X_CAT_GASTO`). Al cambiar el perfil se recargan las categorías y, con ellas, los gastos; al
cambiar la categoría se recargan los gastos.

#### Scenario: Categoría por defecto y gasto único
- **WHEN** se elige un perfil cuya categoría `POR_DEFECTO` en `DET_PERFIL_CAT_GASTOS` tiene un solo gasto en `GASTOS`
- **THEN** `SelectCatClientePun` queda con esa categoría y `SelectGastoPun` queda con ese gasto, sin que el cajero elija nada

#### Scenario: Categoría con varios gastos
- **WHEN** la categoría elegida en `SelectCatClientePun` tiene dos o más gastos
- **THEN** `SelectGastoPun` lista esos gastos y queda sin selección hasta que el cajero elige uno

#### Scenario: Cambio de categoría
- **WHEN** el cajero cambia la categoría en `SelectCatClientePun`
- **THEN** `SelectGastoPun` se recarga con los gastos de la nueva categoría y no conserva el gasto anterior

#### Scenario: Categoría y gasto con códigos distintos
- **WHEN** el perfil tiene la categoría 13 y esa categoría tiene el gasto 20 (códigos distintos)
- **THEN** `SelectGastoPun` muestra el gasto 20 y el cobro envía `COD_GASTO` 20 a `PROC_VALIDAR_PROCESAR_PAGOS_YF` y a `setProcesarPagosYF`

### Requirement: COD_GASTO con el gasto elegido
Al validar (`PROC_VALIDAR_PROCESAR_PAGOS_YF`) y al procesar el cobro (`setProcesarPagosYF`), el formulario SHALL enviar
en `COD_GASTO` el valor de `SelectGastoPun` (un `GASTOS.COD_GASTO`), nunca el código de la categoría. Sin gasto elegido
no SHALL enviar `COD_GASTO`.

#### Scenario: Cobro con punitorio
- **WHEN** se cobra con punitorio mayor a 0 y `SelectGastoPun` tiene un gasto elegido
- **THEN** las dos llamadas llevan `COD_GASTO` igual al gasto elegido

#### Scenario: Interés prorrateado
- **WHEN** la instalación tiene `PRJ_TEPIC` (`usaInteresProrrateado` = 1)
- **THEN** `SelectCatClientePun` y `SelectGastoPun` quedan ocultos y no se envía `COD_GASTO`, como antes de este change

### Requirement: Validación del gasto en el formulario
Con punitorio mayor a 0 (y sin interés prorrateado), el formulario SHALL impedir el cobro, sin llamar a
`PROC_VALIDAR_PROCESAR_PAGOS_YF` ni a `setProcesarPagosYF`, si falta la categoría, si la categoría no tiene gastos o si
no se eligió el gasto, con un mensaje (`BSAlert`) que diga cuál de los tres casos es.

#### Scenario: Categoría sin gastos
- **WHEN** se cobra con punitorio y la categoría elegida no tiene gastos en `GASTOS`
- **THEN** se muestra un aviso de que la categoría no tiene gastos cargados y no se procesa el cobro

#### Scenario: Gasto sin elegir
- **WHEN** se cobra con punitorio, la categoría tiene varios gastos y `SelectGastoPun` está vacío
- **THEN** se muestra un aviso pidiendo elegir el gasto de moratorio y el foco queda en `SelectGastoPun`

#### Scenario: Cobro sin punitorio
- **WHEN** se cobra sin punitorio
- **THEN** no se exige categoría ni gasto
