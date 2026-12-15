# variacion-neta-sin-importe-previo Specification

## Purpose

Garantizar que el análisis de actualización de importes (`btnAnalisis` → `PROC_GET_ANAL_ACT_IMP_VAR`)
devuelva resultados aunque alguna configuración tenga importe anterior neto de descuento igual a 0,
informando un valor convencional de variación neta en lugar de abortar con división por cero.

## Requirements

### Requirement: El análisis no aborta por importe anterior neto de descuento en cero
`PROC_GET_ANAL_ACT_IMP_VAR` MUST NOT fallar con error de división por cero cuando, para alguna
`COD_CONFIGURACION` de la sesión, `IMPORTE_CON_DESC` sea 0. Las demás configuraciones del rango SHALL
devolverse con sus valores calculados como hasta ahora.

#### Scenario: Configuración con importe anterior 0 y sin descuento vigente
- **WHEN** `TEMP_VARIABLES_SERV_SOC` tiene, para la `SESION` consultada, una `COD_CONFIGURACION` con `SUM(IMPORTE) = 0`, `SUM(IMPORTE_NUEVO) = 1500` y `PROC_GET_DESC_CONFIG` devuelve `TIPO_DESCUENTO = '-'` y `DESCUENTO = 0`
- **THEN** `PROC_GET_ANAL_ACT_IMP_VAR` devuelve esa fila con `IMPORTE_CON_DESC = 0`, `IMPORTE_NUEVO_DESC = 1500` y `PORC_VARIACION_GRAL = 1000`, sin error

#### Scenario: Una fila en cero no impide ver el resto
- **WHEN** en el rango `DESDE_CONFIG`..`HASTA_CONFIG` de la sesión hay una configuración con `IMPORTE_CON_DESC = 0` y otras con `IMPORTE_CON_DESC` distinto de 0
- **THEN** `PROC_GET_ANAL_ACT_IMP_VAR` devuelve todas las filas, y en las de `IMPORTE_CON_DESC` distinto de 0 `PORC_VARIACION_GRAL` sigue siendo `(IMPORTE_NUEVO_DESC / IMPORTE_CON_DESC - 1) * 100`

### Requirement: Valor convencional de PORC_VARIACION_GRAL con denominador en cero
Cuando `IMPORTE_CON_DESC` sea 0, `PORC_VARIACION_GRAL` SHALL tomar un valor según el signo de
`IMPORTE_NUEVO_DESC`, en ambas ramas de tipo de descuento (`'Importe'` y porcentual): `0` si
`IMPORTE_NUEVO_DESC = 0`, `1000` si `IMPORTE_NUEVO_DESC > 0`, `-1000` si `IMPORTE_NUEVO_DESC < 0`.
Si `IMPORTE_CON_DESC` o `IMPORTE_NUEVO_DESC` es NULL, `PORC_VARIACION_GRAL` SHALL seguir siendo NULL
como hasta ahora.

#### Scenario: Ambos importes netos en cero
- **WHEN** una configuración tiene descuento porcentual del 100% (`DESCUENTO = 100`), con `IMPORTE = 800` e `IMPORTE_NUEVO = 900`
- **THEN** `IMPORTE_CON_DESC = 0`, `IMPORTE_NUEVO_DESC = 0` y `PORC_VARIACION_GRAL = 0`

#### Scenario: Descuento fijo que deja el importe nuevo negativo
- **WHEN** una configuración tiene `TIPO_DESCUENTO = 'Importe'` con `DESCUENTO = 500`, `IMPORTE = 500` e `IMPORTE_NUEVO = 450`
- **THEN** `IMPORTE_CON_DESC = 0`, `IMPORTE_NUEVO_DESC = -50` y `PORC_VARIACION_GRAL = -1000`, sin error

#### Scenario: Descuento fijo igual al importe anterior con importe nuevo mayor
- **WHEN** una configuración tiene `TIPO_DESCUENTO = 'Importe'` con `DESCUENTO = 500`, `IMPORTE = 500` e `IMPORTE_NUEVO = 600`
- **THEN** `IMPORTE_CON_DESC = 0`, `IMPORTE_NUEVO_DESC = 100` y `PORC_VARIACION_GRAL = 1000`

#### Scenario: Importes NULL
- **WHEN** todas las filas de una configuración en `TEMP_VARIABLES_SERV_SOC` tienen `IMPORTE` NULL
- **THEN** `PORC_VARIACION_GRAL` se devuelve NULL, sin error
