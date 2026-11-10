# numero-comprobante-recepcion Specification

## Purpose

Define cómo se traslada el número de comprobante cargado en la cabecera (`NRO_COMP`) del formulario
`recepcion_mercaderia` (1002011643) a la columna `RECEPCION` (`CONTROL_GRID_100202446_6`) de la
grilla `ORDENES_COMPRAS`, y con qué formato queda en cada fila.

## Requirements

### Requirement: El traslado respeta el formato de la cabecera

Al trasladar `NRO_COMP` a la grilla `ORDENES_COMPRAS` (botón `CONTROL_FORM_11208971`, cambio de
página o de cantidad de filas por página), cada parte (letra, punto de venta, número) SHALL
rellenarse con ceros a la izquierda hasta el `maxlength` de su input en la cabecera:
`NRO_COMPROBANTE_EMPRESA_NRO_COMP`, `NRO_COMPROBANTE_PUNTO_NRO_COMP` y
`NRO_COMPROBANTE_VALOR_NRO_COMP`. Una parte que ya alcanza ese largo MUST copiarse sin cambios.

#### Scenario: Formato por defecto 1-4-8

- **WHEN** en una instalación sin `PRJ_PARAGUAY`, `PRJ_SANTA_ROSA` ni `PRJ_FUTURO` (por ejemplo,
  Plenitud) el operador carga `NRO_COMP` como `A-1-123` y presiona `CONTROL_FORM_11208971`
- **THEN** la columna `RECEPCION` de todas las filas de `ORDENES_COMPRAS` queda en `A-0001-00000123`

#### Scenario: Paraguay 3-3-7

- **WHEN** con `PRJ_PARAGUAY` el operador carga `NRO_COMP` como `1-2-345` y presiona
  `CONTROL_FORM_11208971`
- **THEN** la columna `RECEPCION` de todas las filas queda en `001-002-0000345`

#### Scenario: Filas de otras páginas

- **WHEN** la grilla `ORDENES_COMPRAS` tiene varias páginas, ya se trasladó `NRO_COMP` y el operador
  pasa a otra página o cambia la cantidad de filas por página
- **THEN** las filas visibles muestran en `RECEPCION` el mismo valor, con el mismo formato que las de
  la primera página

### Requirement: PRJ_SANTA_ROSA conserva el formato 3-3-8

Con `PRJ_SANTA_ROSA`, el traslado SHALL seguir rellenando la letra a 3 dígitos, el punto de venta a
3 y el número a 8, sin importar el `maxlength` de los inputs de la cabecera, para que la grabación
siga armando `NRO_COMPROBANTE` en 3-3-9.

#### Scenario: Traslado y grabación en Santa Rosa

- **WHEN** con `PRJ_SANTA_ROSA` el operador carga `NRO_COMP` como `1-2-345` y presiona
  `CONTROL_FORM_11208971`
- **THEN** la columna `RECEPCION` de todas las filas queda en `001-002-00000345`
- **AND** al grabar, `PROC_SET_DET_CIRCUITOS_COMP_JK3` recibe `NRO_COMPROBANTE` = `001002000000345`,
  igual que antes de este change

### Requirement: PRJ_FUTURO conserva el formato 3-3-7

Con `PRJ_FUTURO`, el traslado SHALL seguir rellenando la letra a 3 dígitos, el punto de venta a 3 y el
número a 7, sin importar el `maxlength` de los inputs de la cabecera.

#### Scenario: Traslado en FUTURO

- **WHEN** con `PRJ_FUTURO` el operador carga `NRO_COMP` como `1-2-345` y presiona
  `CONTROL_FORM_11208971`
- **THEN** la columna `RECEPCION` de todas las filas queda en `001-002-0000345`
