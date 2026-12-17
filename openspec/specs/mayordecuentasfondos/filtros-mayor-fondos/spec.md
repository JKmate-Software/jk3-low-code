# mayordecuentasfondos/filtros-mayor-fondos Specification

## Purpose

Define cómo el formulario `mayordecuentasfondos` (codProceso `1000810208`) traduce los filtros de
pantalla en parámetros del webservice `PROC_LIST_MAYOR_FONDOS_JK3`, del reporte
`reporteMayorDeCuentas` y de la exportación a Excel, para que el mayor muestre exactamente lo que el
usuario selecciona.

## Requirements

### Requirement: Los filtros por grilla envían las filas tildadas

`cargarDtsFiltros` SHALL armar cada filtro con el código de las filas que el usuario tildó en la
grilla: `COD_TALONARIO` en `grid_talonarios`, `COD_TIPO_COMPROBANTE` en `grid_tipo_comprobante`,
`COD_USUARIO` en `grid_usuario`, `COD_CUENTA` en `grid_cuenta` y `COD_AGRUPACION` en
`grid_agrupacion`. Vale tanto para las grillas que tienen columna clave como para las que no, y no
depende de la posición de la fila. El filtro MUST NOT incluir filas que no fueron tildadas.

#### Scenario: Filtro por tipo de comprobante

- **WHEN** el usuario tilda `chk_por_tipo_comprobante`, marca en `grid_tipo_comprobante` solo la fila
  con `COD_TIPO_COMPROBANTE` = 21 y presiona Previsualizar (`BTN_PREVISUALIZAR_CLICK`)
- **THEN** `PROC_LLENAR_TABLA_TEMP_FILTRO` recibe `CLAVES` = `21`
- **AND** `GRID_CUENTAS_DETALLE` muestra solo movimientos de `MOVIMIENTOS_FONDOS` con
  `COD_TIPO_COMPROBANTE` = 21

#### Scenario: Filtro por talonario y por usuario con varias filas

- **WHEN** el usuario marca dos filas en `grid_talonarios` y una en `grid_usuario`
- **THEN** `FILTRO_TALONARIO` corresponde a los dos `COD_TALONARIO` marcados y `FILTRO_USUARIO` al
  `COD_USUARIO` marcado, sin importar el orden de las filas en cada grilla

#### Scenario: Filtro por cuenta, que no tiene columna clave

- **WHEN** el usuario marca en `grid_cuenta` las cuentas de fondos 13 y 14
- **THEN** `GRID_CUENTAS_DETALLE` muestra solo movimientos de `DET_MOVIMIENTOS_FONDOS` con
  `COD_CUENTA` 13 o 14

### Requirement: El filtro por tipo de cuenta filtra por el tipo elegido

`grid_tipo` SHALL traer el `COD_DOMINIO` que devuelve `WS_GET_TIPOS_CUENTAS_FONDOS`, y el filtro de
tipo de cuenta SHALL viajar como `FILTRO_TIPO_CUENTA`, cargado por `PROC_LLENAR_TABLA_TEMP_FILTRO` con
esos `COD_DOMINIO`. Así `PROC_ARMAR_FILTRO_CUENTAS_FOND` resuelve las cuentas de esos tipos.

#### Scenario: Mayor por un tipo de cuenta

- **WHEN** el usuario tilda `chk_por_tipo`, marca un tipo en `grid_tipo` y presiona Previsualizar
- **THEN** `GRID_CUENTAS_DETALLE` muestra los movimientos de las cuentas de `CUENTAS_FONDOS` cuyo
  `TIPO_CUENTA` es ese tipo, en el rango de fechas elegido
- **AND** el mayor no queda vacío si esas cuentas tienen movimientos en ese rango

### Requirement: La empresa seleccionada filtra el mayor

`getdts` SHALL mandar el valor de `slt_empresa` como `COD_EMPRESA`, para
`PROC_LIST_MAYOR_FONDOS_JK3`, y como `COD_EMPRESA_ENTRADA`, para `PROC_GET_EMPRESA_REPORT` (el
encabezado del reporte).

#### Scenario: Previsualizar con una empresa elegida

- **WHEN** el usuario elige una empresa en `slt_empresa` y presiona Previsualizar sin filtro de tipo
  de comprobante
- **THEN** `PROC_LIST_MAYOR_FONDOS_JK3` recibe `COD_EMPRESA` con esa empresa y arma el filtro de
  tipos de comprobante solo con los `TIPOS_COMPROBANTES` de esa empresa

#### Scenario: Encabezado del reporte

- **WHEN** el usuario presiona Reporte (`BTN_REPORTE_CLICK`)
- **THEN** `ReporteJKMT.stimulsoft('reporteMayorDeCuentas', ...)` recibe `COD_EMPRESA` y
  `COD_EMPRESA_ENTRADA` con la empresa elegida

### Requirement: Destildar un filtro limpia su propia grilla

Al destildar `chk_por_tipo`, el formulario SHALL ocultar y limpiar `grid_tipo` y MUST NOT tocar
`grid_agrupacion`.

#### Scenario: Destildar tipo de cuenta con agrupaciones marcadas

- **WHEN** el usuario tiene filas marcadas en `grid_agrupacion` y `grid_tipo`, y destilda
  `chk_por_tipo`
- **THEN** `grid_tipo` queda oculta y vacía, y `grid_agrupacion` conserva sus filas y su selección

### Requirement: Sin filtro por módulo

El formulario MUST NOT ofrecer el filtro **Por módulo**, porque el mayor no lo admite: no hay grilla
de módulos y `PROC_LIST_MAYOR_FONDOS_JK3` no tiene ese parámetro.

#### Scenario: Pantalla de filtros

- **WHEN** el usuario abre el formulario
- **THEN** no hay checkbox **Por módulo**, y los demás filtros (`chk_por_agrupacion`, `chk_por_tipo`,
  `chk_por_cuenta`, `chk_por_talonario`, `chk_por_tipo_comprobante`, `chk_por_usuario`) siguen
  disponibles

### Requirement: Reporte y Excel con los mismos filtros que la pantalla

`mostrarRepoteMCuentas` (reporte `reporteMayorDeCuentas`) y `generateAsExcel` SHALL usar los mismos
parámetros que arma `getdts` para Previsualizar, de modo que imprimen o exportan los mismos
movimientos que muestra `GRID_CUENTAS_DETALLE`.

#### Scenario: Imprimir con filtros

- **WHEN** el usuario aplica un filtro por cuenta y uno por tipo de comprobante, previsualiza y
  después presiona Reporte
- **THEN** el reporte abre y lista los mismos movimientos, con los mismos totales de Debe y Haber, que
  `GRID_CUENTAS_DETALLE`

#### Scenario: Excel sin columnas de control

- **WHEN** el usuario presiona Exportar a Excel (`BTN_EXPORTA_EXCEL_CLICK`)
- **THEN** `MayorFondos.xlsx` no tiene las columnas `RESULTADO` ni `MENSAJE_ERROR` que devuelve
  `PROC_LIST_MAYOR_FONDOS_JK3`, y sí tiene el resto de las columnas con los mismos datos

#### Scenario: Imprimir sin filtros

- **WHEN** el usuario no tilda ningún filtro y presiona Reporte
- **THEN** el reporte abre con todos los movimientos de la empresa en el rango de fechas elegido

### Requirement: Importes formateados por clase, no por código

Las columnas `CONTROL_GRID_100081778_7` (Debe), `_8` (Haber) y `_9` (Saldo) de `GRID_CUENTAS_DETALLE`
SHALL llevar la clase `jk_Numero`. Los totales `DEBE`, `HABER` y `SALDO` SHALL llevar `jk_Moneda`. El
JS MUST NOT formatear esos importes: `GRID_CUENTAS_DETALLE_ONPINTARCELDA` devuelve el valor de Debe,
Haber y Saldo sin `formatearNumeroinicio` ni HTML armado, y `calculartotales` escribe en los totales
el número sin formato, redondeado a 2 decimales con `toFixed(2)`. La fecha sigue formateándose como
`DD/MM/YYYY` en `ONPINTARCELDA`.

#### Scenario: Grilla con importes

- **WHEN** el usuario previsualiza un mayor con movimientos
- **THEN** Debe, Haber y Saldo de `GRID_CUENTAS_DETALLE` se ven con el separador decimal de la
  configuración del cliente, que aplica `jk_Numero`, sin símbolo de moneda
- **AND** una celda sin importe se ve como 0 con el mismo formato

#### Scenario: Totales

- **WHEN** termina `calculartotales`
- **THEN** `DEBE`, `HABER` y `SALDO` muestran el total con el formato de moneda del cliente
  (`jk_Moneda`)
- **AND** `SALDO` es igual a Total Debe menos Total Haber, redondeado a 2 decimales
