# cierre_comprobantes_proveedores/filtros-consulta-comprobantes-pendientes Specification

## Purpose

Define cómo los filtros del formulario Cierre de comprobantes de Proveedores (100841196) restringen
el listado de comprobantes pendientes de cierre que devuelve `getCompProvPendientes`
(`PROC_GET_COMP_PROV_PENDIENTES`) en `GRILLA_LISTADO_COMPROBANTES_PROV`.

## Requirements

### Requirement: Opciones del tipo de comprobante
`#tipoComprobante` SHALL ser un SELECT AJAX cuyas opciones salen de
`PROC_GET_TIPOS_COMP_CIERRE_PROV`: cada `TIPO_COMPROBANTE` de `TIPOS_COMPROBANTES` una sola vez,
sin Factura, Nota de crédito ni Nota de débito. La clave y la descripción de cada opción SHALL ser
el nombre del tipo.

#### Scenario: Lista de tipos
- **WHEN** se abre el formulario y se despliega `#tipoComprobante`
- **THEN** cada tipo aparece una sola vez y la lista no incluye "Factura", "Nota de crédito" ni "Nota de débito"

#### Scenario: Control deshabilitado sin el check
- **WHEN** `#checkTipoComprobante` no está tildado (al cargar el formulario o después de destildarlo)
- **THEN** `#tipoComprobante` está deshabilitado y no tiene un tipo seleccionado

### Requirement: Filtro por tipo de comprobante
Al presionar `btnConsultar`, si `#checkTipoComprobante` está tildado, el sistema SHALL enviar el
valor seleccionado en `#tipoComprobante` como `TIPO_COMPROBANTE_ENTRA`. Si no está tildado, SHALL
omitir ese parámetro.

#### Scenario: Tipo de comprobante tildado
- **WHEN** el usuario tilda `#checkTipoComprobante`, elige "Orden de compra" en `#tipoComprobante` y presiona `btnConsultar`
- **THEN** `GRILLA_LISTADO_COMPROBANTES_PROV` lista solo comprobantes cuyo `TIPO_COMPROBANTE` es "Orden de compra"

#### Scenario: Tipo de comprobante sin tildar
- **WHEN** `#checkTipoComprobante` no está tildado y el usuario presiona `btnConsultar`
- **THEN** `TIPO_COMPROBANTE_ENTRA` se omite y la consulta no se restringe por tipo

### Requirement: Filtro por rango de fechas
Si `#checkDesde` o `#checkHasta` están tildados, el sistema SHALL enviar la fecha de
`#inputFechaDesde` o `#inputFechaHasta` en formato `YYYY-MM-DD`, como `FECHADESDE_ENTRA` o
`FECHAHASTA_ENTRA`. Si un check no está tildado, SHALL omitir ese parámetro.

#### Scenario: Rango de fechas tildado
- **WHEN** el usuario tilda `#checkDesde` y `#checkHasta` con 01/02/2024 en ambos y presiona `btnConsultar`
- **THEN** `GRILLA_LISTADO_COMPROBANTES_PROV` lista solo comprobantes con `FECHA` 01/02/2024

#### Scenario: Solo fecha desde
- **WHEN** solo `#checkDesde` está tildado, con 01/02/2024
- **THEN** se envía `FECHADESDE_ENTRA = 2024-02-01`, se omite `FECHAHASTA_ENTRA` y se listan comprobantes con `FECHA` mayor o igual a esa fecha

### Requirement: Fecha tildada sin valor
Si un check de fecha está tildado y su input de fecha está vacío, el sistema MUST no invocar
`getCompProvPendientes` y SHALL avisar con `BSAlert` qué fecha falta completar.

#### Scenario: Fecha desde vacía
- **WHEN** `#checkDesde` está tildado, `#inputFechaDesde` está vacío y el usuario presiona `btnConsultar`
- **THEN** se muestra un `BSAlert` indicando que falta la fecha desde y no se ejecuta la consulta

### Requirement: Filtros por proveedor y número se mantienen
Los filtros por proveedor (`#checkPorProveedor` + `#buscarProveedor`) y por número
(`#checkPorNumero` + `#nroComprobante`) SHALL seguir enviando `COD_PROVEEDOR_ENTRA` y
`NRO_COMRPOBANTE_ENTRA` como hasta ahora, combinables con los demás filtros.

#### Scenario: Proveedor combinado con tipo
- **WHEN** el usuario tilda proveedor y tipo de comprobante y presiona `btnConsultar`
- **THEN** la grilla lista solo comprobantes de ese proveedor y de ese tipo

### Requirement: Consulta sin resultados limpia la grilla
Si `getCompProvPendientes` no devuelve filas, el sistema SHALL vaciar `GRILLA_LISTADO_COMPROBANTES_PROV`
y `GRILLA_INFERIOR` antes de avisar con `BSAlert` que no se encontraron datos.

#### Scenario: Sin datos tras una consulta previa con datos
- **WHEN** la grilla tiene filas de una consulta anterior y la nueva consulta no devuelve filas
- **THEN** la grilla queda vacía y se muestra "No se encontraron datos para esta búsqueda."

### Requirement: Error del webservice de consulta visible
Si la invocación de `getCompProvPendientes` falla, el sistema SHALL mostrar el error con `BSAlert`.

#### Scenario: Falla la consulta
- **WHEN** `getCompProvPendientes` entra por el callback de error
- **THEN** se muestra un `BSAlert` con el detalle del error

### Requirement: Formato de montos en las grillas
Las columnas Neto, IVA y Total de `GRILLA_LISTADO_COMPROBANTES_PROV` y Precio Unitario e Importe de
`GRILLA_INFERIOR` SHALL ser INPUT TEXT con la clase `jk_Numero`, sin formateo por JS. Las columnas
de cantidades SHALL quedar sin clase numérica.

#### Scenario: Montos con separador del cliente
- **WHEN** la grilla muestra un comprobante con Total 198449.95
- **THEN** el valor se ve con el separador decimal y de miles configurado para el cliente
