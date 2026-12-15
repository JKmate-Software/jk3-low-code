# ver_comprobantes_proveedores/filtro-nro-comprobante Specification

## Purpose

Define cómo se completan con ceros y se sincronizan las cajas del filtro por rango de número de
comprobante (`comprobante_desde` / `comprobante_hasta`) de `ver_comprobantes_proveedores`, para que el
número enviado a `PROC_GET_COMP_PROVEEDORES_FIL` tenga el mismo formato que `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE`.

## Requirements

### Requirement: Relleno con ceros de las cajas del número de comprobante
Al perder el foco una caja `NRO_COMPROBANTE_EMPRESA_`, `NRO_COMPROBANTE_PUNTO_` o `NRO_COMPROBANTE_VALOR_`
de `comprobante_desde` o `comprobante_hasta`, el formulario SHALL completarla con ceros a la izquierda
hasta el largo del formato vigente, solo si su valor (sin espacios) contiene únicamente dígitos y no
supera ese largo. Largos: genérico 1/4/8; con `PRJ_PARAGUAY` o `PRJ_ECUADOR`, 3/3/7.

#### Scenario: Formato genérico
- **WHEN** sin `PRJ_PARAGUAY` ni `PRJ_ECUADOR`, el usuario tipea `1` en `NRO_COMPROBANTE_PUNTO_comprobante_desde` y `123` en `NRO_COMPROBANTE_VALOR_comprobante_desde` y sale de cada caja
- **THEN** las cajas quedan en `0001` y `00000123`

#### Scenario: Formato Paraguay / Ecuador
- **WHEN** con `PRJ_PARAGUAY` (o `PRJ_ECUADOR`), el usuario tipea `1`, `2` y `4578` en las cajas de `comprobante_desde` y sale de cada una
- **THEN** las cajas quedan en `001`, `002` y `0004578`, y `FILTRAR_CLICK` envía `001-002-0004578` como `NRO_COMPROBANTE_DESDE` a `getComprobanteProveedorXFiltrado`

#### Scenario: Valor que no se completa
- **WHEN** una caja de punto o número queda vacía, contiene caracteres no numéricos o supera el largo del formato
- **THEN** su valor no se modifica

### Requirement: Letra en mayúscula en el formato genérico
Sin `PRJ_PARAGUAY` ni `PRJ_ECUADOR`, al perder el foco la caja `NRO_COMPROBANTE_EMPRESA_` de
`comprobante_desde` o `comprobante_hasta`, el formulario SHALL pasar su valor a mayúscula.

#### Scenario: Letra en minúscula
- **WHEN** el usuario tipea `m` en `NRO_COMPROBANTE_EMPRESA_comprobante_desde` y sale de la caja
- **THEN** la caja queda en `M`

### Requirement: Copia de Desde a Hasta
Al perder el foco una caja de `comprobante_desde`, después de completarla, el formulario SHALL copiar su
valor a la caja equivalente de `comprobante_hasta` si esa caja está vacía o conserva el valor que la caja
de "Desde" tenía al recibir el foco. Si el usuario cambió a mano la caja de "Hasta", no se pisa.

#### Scenario: Hasta vacío
- **WHEN** con `CHECK_NUMERO` tildado y "Hasta" vacío, el usuario completa `M`, `1`, `276` en `comprobante_desde` saliendo de cada caja
- **THEN** `comprobante_desde` y `comprobante_hasta` quedan en `M` / `0001` / `00000276`, y `FILTRAR_CLICK` encuentra el comprobante `M-0001-00000276`

#### Scenario: Hasta sincronizado sigue al Desde
- **WHEN** "Hasta" fue copiado desde "Desde" y el usuario cambia `NRO_COMPROBANTE_VALOR_comprobante_desde` de `00000276` a `300`
- **THEN** `NRO_COMPROBANTE_VALOR_comprobante_hasta` pasa a `00000300`

#### Scenario: Hasta editado a mano
- **WHEN** el usuario cargó `00000500` en `NRO_COMPROBANTE_VALOR_comprobante_hasta` y después cambia `NRO_COMPROBANTE_VALOR_comprobante_desde` a `300`
- **THEN** `NRO_COMPROBANTE_VALOR_comprobante_desde` queda en `00000300` y `NRO_COMPROBANTE_VALOR_comprobante_hasta` sigue en `00000500`
