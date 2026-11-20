# exportacion-catalogo Specification

## Purpose

Permitir exportar a Excel, desde `abm/catalogos_articulos`, el catálogo de artículos de los cuatro tipos
(Servicios, Bienes de Cambio, Bienes de Uso, Insumos), filtrado por agrupación y subgrupo, con sus datos de
impuestos de venta y la jerarquía de sus cuentas contables.

## Requirements

### Requirement: Filtro opcional por agrupación y subgrupo
`PROC_DATOS_ARTICULOS` SHALL recibir `P_COD_AGRUPACION` y `P_COD_SUBGRUPO` (`NULL` = sin filtro). Con
agrupación, SHALL devolver solo artículos cuyo subgrupo pertenece a esa agrupación; con subgrupo, solo los de ese
subgrupo. Con ambos nulos SHALL devolver todos los artículos, como antes.

#### Scenario: Sin filtros
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(NULL, NULL, NULL)`, o el webservice `PROC_DATOS_ARTICULOS` sin
  informar parámetros (el backend los completa con null)
- **THEN** devuelve los artículos de los cuatro tipos, sin filtrar, con `TIPO_ARTICULO` en `Servicios`,
  `Bienes de Cambio`, `Bienes de Uso` o `Insumos`

#### Scenario: Filtro por agrupación
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(X, NULL, NULL)`
- **THEN** todas las filas tienen `AGRUPACION` igual a la descripción de la agrupación X

#### Scenario: Filtro por agrupación y subgrupo
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(X, Y, NULL)` con Y un subgrupo de la agrupación X
- **THEN** todas las filas son artículos con `ARTICULOS.COD_SUBGRUPO = Y`

### Requirement: Omitir parcelas
`abm/catalogos_articulos` SHALL tener el checkbox `chkOmitirParcelas` ("Omitir parcelas"), desmarcado al abrir.
Marcado, la exportación SHALL enviar `P_OMITIR_PARCELAS = 1` y `PROC_DATOS_ARTICULOS` SHALL excluir los
artículos cuyo `COD_ARTICULO` figura en `PARCELA.COD_ARTICULO`. Con `P_OMITIR_PARCELAS` 0 o nulo no excluye nada.

#### Scenario: Checkbox marcado
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(NULL, NULL, 1)`
- **THEN** ninguna fila tiene un `COD_ARTICULO` presente en `PARCELA.COD_ARTICULO`

#### Scenario: Checkbox desmarcado
- **WHEN** el usuario exporta con `chkOmitirParcelas` desmarcado
- **THEN** no se envía `P_OMITIR_PARCELAS` y el Excel incluye también los artículos de `PARCELA`

#### Scenario: Combinado con agrupación
- **WHEN** se ejecuta `PROC_DATOS_ARTICULOS(X, NULL, 1)`
- **THEN** salen solo artículos de la agrupación X que no figuran en `PARCELA.COD_ARTICULO`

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

### Requirement: Condición e impuestos de compra y venta en la salida
`PROC_DATOS_ARTICULOS` SHALL devolver `CONDICION_IMPUESTO` (`ARTICULOS.CONDICION_IMPUESTO_VENTA`, sin espacios
finales), `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS`: la alícuota de compra y la de venta (`ALICUOTAS.DESCRIPCION`)
de cada tipo de `ARTICULOS_TIPOS_ALICUOTAS` del artículo, cada una en su columna, separadas por ` / ` y ordenadas
por `COD_TIPO_ALICUOTA`. Se
mantiene una fila por artículo y tipo de artículo.

#### Scenario: Artículo con dos tipos de impuesto
- **WHEN** el artículo tiene dos filas en `ARTICULOS_TIPOS_ALICUOTAS` con alícuotas de compra y de venta
- **THEN** sale una sola fila con `IMPUESTOS_COMPRAS` = `<compra 1> / <compra 2>` e `IMPUESTOS_VENTAS` =
  `<venta 1> / <venta 2>` (p. ej. `IVA 16%`, sin repetir el nombre del tipo)

#### Scenario: Tipo sin alícuota de compra o de venta
- **WHEN** una fila de `ARTICULOS_TIPOS_ALICUOTAS` tiene `COD_ALICUOTA_COMPRA` (o `COD_ALICUOTA_VENTA`) nulo
- **THEN** en esa columna aparece el nombre del tipo (`TIPOS_ALICUOTAS.NOMBRE`) en lugar de la alícuota

#### Scenario: Artículo sin tipos de impuesto
- **WHEN** el artículo no tiene filas en `ARTICULOS_TIPOS_ALICUOTAS`
- **THEN** la fila sale igual, con `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS` nulos

### Requirement: Cuentas con jerarquía
Las columnas `COD_CUENTA_VENTA_1` a `COD_CUENTA_VENTA_4` y `COD_CUENTA_COMPRA1`, `COD_CUENTA_COMPRA_2`,
`COD_CUENTA_COMPRA_3` de `PROC_DATOS_ARTICULOS` SHALL contener `CUENTAS.JERARQUIA_DESCRIPCION` de la cuenta
asignada (nulo si no tiene cuenta). Las columnas `TIPO_CUENTA_*` no cambian.

#### Scenario: Artículo con cuenta de venta
- **WHEN** el artículo tiene `COD_CUENTA_VENTA_DEBE` asignada
- **THEN** `COD_CUENTA_VENTA_1` es igual a `CUENTAS.JERARQUIA_DESCRIPCION` de esa cuenta

### Requirement: Exportación con WebapiJKMT.exportar
El botón `btnExportarExcel` SHALL exportar con `WebapiJKMT.exportar('PROC_DATOS_ARTICULOS', ...)`, enviando
`P_COD_AGRUPACION`/`P_COD_SUBGRUPO` solo si tienen valor y `P_OMITIR_PARCELAS = 1` solo si
`chkOmitirParcelas` está marcado, y SHALL mostrar con `BSAlert` todo error
(`callbackError`) o la falta de `exportar` en el runtime, sin generar el Excel en el navegador.

#### Scenario: Exportar con filtros
- **WHEN** el usuario elige agrupación y subgrupo y pulsa `btnExportarExcel`
- **THEN** se descarga el Excel generado en el servidor solo con artículos de ese subgrupo, incluyendo
  `CONDICION_IMPUESTO`, `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS`

#### Scenario: Pantalla de cargando
- **WHEN** el usuario pulsa `btnExportarExcel`
- **THEN** se muestra la pantalla de cargando (`spinnerExportar`) hasta que la exportación termina, bien o con
  error, y entonces se oculta

#### Scenario: Error del servidor
- **WHEN** `Export/GenerarExcel` falla
- **THEN** el usuario ve un `BSAlert` con el error y no se descarga ningún archivo

#### Scenario: Runtime sin exportar
- **WHEN** `typeof WebapiJKMT.exportar` no es `function`
- **THEN** se muestra un `BSAlert` indicando que la exportación no está disponible en el servidor
