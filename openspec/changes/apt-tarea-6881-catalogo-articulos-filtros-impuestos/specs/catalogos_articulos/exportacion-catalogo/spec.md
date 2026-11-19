# Spec Delta

## Purpose

Permitir exportar a Excel, desde `abm/catalogos_articulos`, el catálogo de artículos de los cuatro tipos
(Servicios, Bienes de Cambio, Bienes de Uso, Insumos), filtrado por agrupación y subgrupo, con sus datos de
impuestos de venta y la jerarquía de sus cuentas contables.

## ADDED Requirements

### Requirement: Filtro opcional por agrupación y subgrupo
`PROC_DATOS_ARTICULOS` SHALL aceptar `P_COD_AGRUPACION` y `P_COD_SUBGRUPO`, ambos opcionales (`NULL` = sin
filtro). Con agrupación, SHALL devolver solo artículos cuyo subgrupo pertenece a esa agrupación; con subgrupo,
solo los de ese subgrupo. Invocado sin parámetros SHALL devolver todos los artículos, como antes.

#### Scenario: Sin filtros
- **WHEN** se ejecuta `SELECT * FROM PROC_DATOS_ARTICULOS` sin parámetros
- **THEN** devuelve los artículos de los cuatro tipos, sin filtrar, con `TIPO_ARTICULO` en `Servicios`,
  `Bienes de Cambio`, `Bienes de Uso` o `Insumos`

#### Scenario: Filtro por agrupación
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(P_COD_AGRUPACION = X, P_COD_SUBGRUPO = NULL)`
- **THEN** todas las filas tienen `AGRUPACION` igual a la descripción de la agrupación X

#### Scenario: Filtro por agrupación y subgrupo
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(X, Y)` con Y un subgrupo de la agrupación X
- **THEN** todas las filas son artículos con `ARTICULOS.COD_SUBGRUPO = Y`

### Requirement: Selector de subgrupo dependiente de la agrupación
En `abm/catalogos_articulos`, el selector de subgrupo SHALL ofrecer solo los subgrupos de la agrupación elegida
en el selector de agrupación (`PROC_GET_SUBGRUPO_X_AGRUPACION`). Al cambiar o limpiar la agrupación, el subgrupo
SHALL limpiarse.

#### Scenario: Elegir agrupación
- **WHEN** el usuario elige una agrupación en el selector de agrupación
- **THEN** el selector de subgrupo se limpia y solo ofrece subgrupos de esa agrupación

#### Scenario: Limpiar agrupación
- **WHEN** el usuario limpia la agrupación
- **THEN** el subgrupo queda limpio y la exportación no filtra por subgrupo

### Requirement: Condición y tipos de impuesto de venta en la salida
`PROC_DATOS_ARTICULOS` SHALL devolver `CONDICION_IMPUESTO_VENTA` (de `ARTICULOS`, sin espacios finales) y
`TIPOS_IMPUESTO`: los tipos de `ARTICULOS_TIPOS_ALICUOTAS` del artículo, en una sola columna con formato
`<TIPOS_ALICUOTAS.NOMBRE>: <alícuota de venta>` separados por ` / `, ordenados por `COD_TIPO_ALICUOTA`. Se
mantiene una fila por artículo y tipo de artículo.

#### Scenario: Artículo con dos tipos de impuesto
- **WHEN** el artículo tiene dos filas en `ARTICULOS_TIPOS_ALICUOTAS` con alícuota de venta
- **THEN** sale una sola fila con `TIPOS_IMPUESTO` = `<tipo 1>: <alícuota 1> / <tipo 2>: <alícuota 2>`

#### Scenario: Tipo sin alícuota de venta
- **WHEN** una fila de `ARTICULOS_TIPOS_ALICUOTAS` tiene `COD_ALICUOTA_VENTA` nulo
- **THEN** ese tipo aparece solo con su nombre, sin `: `

#### Scenario: Artículo sin tipos de impuesto
- **WHEN** el artículo no tiene filas en `ARTICULOS_TIPOS_ALICUOTAS`
- **THEN** la fila sale igual, con `TIPOS_IMPUESTO` nulo

### Requirement: Cuentas con jerarquía
Las columnas `COD_CUENTA_VENTA_1` a `COD_CUENTA_VENTA_4` y `COD_CUENTA_COMPRA1`, `COD_CUENTA_COMPRA_2`,
`COD_CUENTA_COMPRA_3` de `PROC_DATOS_ARTICULOS` SHALL contener `CUENTAS.JERARQUIA_DESCRIPCION` de la cuenta
asignada (nulo si no tiene cuenta). Las columnas `TIPO_CUENTA_*` no cambian.

#### Scenario: Artículo con cuenta de venta
- **WHEN** el artículo tiene `COD_CUENTA_VENTA_DEBE` asignada
- **THEN** `COD_CUENTA_VENTA_1` es igual a `CUENTAS.JERARQUIA_DESCRIPCION` de esa cuenta

### Requirement: Exportación con WebapiJKMT.exportar
El botón `btnExportarExcel` SHALL exportar con `WebapiJKMT.exportar('PROC_DATOS_ARTICULOS', ...)`, enviando
`P_COD_AGRUPACION`/`P_COD_SUBGRUPO` solo si tienen valor, y SHALL mostrar con `BSAlert` todo error
(`callbackError`) o la falta de `exportar` en el runtime, sin generar el Excel en el navegador.

#### Scenario: Exportar con filtros
- **WHEN** el usuario elige agrupación y subgrupo y pulsa `btnExportarExcel`
- **THEN** se descarga el Excel generado en el servidor solo con artículos de ese subgrupo, incluyendo
  `CONDICION_IMPUESTO_VENTA` y `TIPOS_IMPUESTO`

#### Scenario: Error del servidor
- **WHEN** `Export/GenerarExcel` falla
- **THEN** el usuario ve un `BSAlert` con el error y no se descarga ningún archivo

#### Scenario: Runtime sin exportar
- **WHEN** `typeof WebapiJKMT.exportar` no es `function`
- **THEN** se muestra un `BSAlert` indicando que la exportación no está disponible en el servidor
