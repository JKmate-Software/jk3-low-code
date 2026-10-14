# anulacion_pre_contratos/busqueda-precontratos-a-anular Specification

## Purpose

Define cómo el formulario de Anulación de precontratos arma la búsqueda de precontratos pendientes de anular a partir de los filtros Fecha, Sucursal, Vendedor, Coordinador y Contrato Validado, garantizando que nunca se envíen valores inválidos al webservice `PROC_PRE_CONTRATOS_A_ANULAR`.

## Requirements

### Requirement: Fecha por defecto al abrir el formulario
Al cargar el formulario (`FORM_ONLOAD`), el control `FECHA` SHALL quedar precargado con el último día calendario del mes anterior a la fecha actual, en formato `DD/MM/YYYY`.

#### Scenario: Mes anterior de 31 días
- **WHEN** el usuario abre el formulario el 2026-09-24
- **THEN** `FECHA` muestra `31/08/2026`

#### Scenario: Mes anterior es febrero
- **WHEN** el usuario abre el formulario el 2026-03-10
- **THEN** `FECHA` muestra `28/02/2026` (nunca `30/02/2026`)

### Requirement: Fecha y Sucursal obligatorias para buscar
Al presionar `BTN_BUSCAR`, el sistema MUST validar que `FECHA` contenga una fecha válida y que `SUCURSAL` tenga un valor elegido. Si alguna validación falla, SHALL mostrar un aviso indicando el campo faltante y NO SHALL invocar `PROC_PRE_CONTRATOS_A_ANULAR` ni limpiar `GRILLA_CONTRATOS`.

#### Scenario: Sin sucursal
- **WHEN** el usuario presiona `BTN_BUSCAR` con `SUCURSAL` vacío
- **THEN** se muestra el aviso "Por favor seleccione una sucursal", no se ejecuta `PROC_PRE_CONTRATOS_A_ANULAR` y no aparece el error "input string"

#### Scenario: Fecha vacía o inválida
- **WHEN** el usuario presiona `BTN_BUSCAR` con `FECHA` vacía o con una fecha inexistente
- **THEN** se muestra el aviso "Por favor ingrese una fecha" y no se ejecuta `PROC_PRE_CONTRATOS_A_ANULAR`

### Requirement: Vendedor y Coordinador como filtros opcionales
El parámetro `COD_VENDEDOR_ING` de `PROC_PRE_CONTRATOS_A_ANULAR` SHALL tomar el valor de `VENDEDOR` si hay uno elegido; si no, el de `COORDINADORES` si hay uno elegido; y si no hay ninguno, el parámetro SHALL viajar sin valor (omitido/`undefined`, que el SP recibe como `NULL` = todos). El sistema MUST NOT enviar cadena vacía en ningún parámetro numérico del webservice (`COD_SUCURSAL`, `COD_VENDEDOR_ING`).

#### Scenario: Solo coordinador elegido
- **WHEN** el usuario elige Sucursal y un coordinador en `COORDINADORES`, deja `VENDEDOR` vacío y presiona `BTN_BUSCAR`
- **THEN** `GRILLA_CONTRATOS` muestra los precontratos de la sucursal cargados por ese coordinador y por los vendedores de su equipo (`EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`), sin error "input string"

#### Scenario: Vendedor elegido (con o sin coordinador)
- **WHEN** el usuario elige Sucursal y un vendedor en `VENDEDOR` (haya o no coordinador elegido) y presiona `BTN_BUSCAR`
- **THEN** la búsqueda filtra por ese vendedor (y su equipo, si es jefe), ignorando el valor de `COORDINADORES`

#### Scenario: Ni vendedor ni coordinador
- **WHEN** el usuario elige Sucursal, deja `VENDEDOR` y `COORDINADORES` vacíos y presiona `BTN_BUSCAR`
- **THEN** `GRILLA_CONTRATOS` muestra los precontratos de la sucursal de todos los vendedores, sin error "input string"

### Requirement: Columnas de comercializadora y sucursal en la grilla
`GRILLA_CONTRATOS` SHALL mostrar el campo `COMERCIALIZADORA` bajo el título "Comercializadora" y, en la columna inmediatamente siguiente, el campo `NOMBRE_SUCURSAL` bajo el título "Sucursal". Ninguna columna SHALL titularse "Sucursales" mostrando la comercializadora.

#### Scenario: Búsqueda en una sucursal
- **WHEN** el usuario busca con Sucursal ASUNCION y la grilla se llena
- **THEN** la columna "Comercializadora" muestra el valor de `COMERCIALIZADORA`, la columna siguiente "Sucursal" muestra "ASUNCION" en cada fila, y no existe una columna titulada "Sucursales"
