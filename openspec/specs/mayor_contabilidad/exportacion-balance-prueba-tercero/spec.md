# exportacion-balance-prueba-tercero Specification

## Purpose

Permite exportar a Excel el Balance de Prueba por Tercero (contabilidad) desde el alias
`balance_prueba_tercero_contabilidad` de `abm/mayor_contabilidad`, generando el archivo en el servidor y
mostrando al usuario el avance y los errores.

## Requirements

### Requirement: Excel generado por el servidor
Con `FORM_ALIAS_HIDDEN` = `balance_prueba_tercero_contabilidad`, `btnExportar` SHALL exportar con
`WebapiJKMT.exportar('LIST_BALANCE_PRUEBA_3RO_CONTAB', ...)`, sin generar el Excel en el navegador.

#### Scenario: Exportación correcta
- **WHEN** el usuario completa `filtro_fecha_desde` y `filtro_fecha_hasta` y pulsa `btnExportar`
- **THEN** se envía un POST a `Export/GenerarExcel` con `_nombreMetodo_` = `LIST_BALANCE_PRUEBA_3RO_CONTAB`
- **AND** se descarga un archivo `bal_prueba_tercero_contab_<fecha y hora>.xlsx` con las filas del balance

#### Scenario: Columna técnica oculta
- **WHEN** se abre el Excel descargado
- **THEN** la columna `COD_CUENTA` de la hoja `Datos` está oculta

### Requirement: Mismos filtros que la pantalla
La exportación SHALL enviar los filtros vigentes en pantalla al pulsar `btnExportar` y SHALL omitir los que no
tienen valor.

#### Scenario: Con filtros
- **WHEN** el usuario elige cuentas en `CUENTAS_CONTABLES` y un cliente en `ncliente`, y pulsa `btnExportar`
- **THEN** la llamada incluye `COD_DATO_EJERCICIO`, `FECHA_DESDE`, `FECHA_HASTA`, `FILTRO_CUENTA` y `COD_CLIENTE`
- **AND** no incluye `FILTRO_AGRUPACION`, `FILTRO_TIPO_CUENTA`, `COD_PROVEEDOR`, `COD_EMPLEADO` ni `CUIT_TERCERO`

#### Scenario: Fechas incompletas
- **WHEN** falta `filtro_fecha_desde` o `filtro_fecha_hasta` y el usuario pulsa `btnExportar`
- **THEN** se muestra el `BSAlert` de `validarFiltros()` y no se llama al servidor ni se muestra `#spinner`

### Requirement: Período sin dividir por mes
La exportación MUST NOT dividir el período por mes, aunque `CHECK_DIVIDIR_EXCEL_MESES` (oculto en este alias)
esté tildado.

#### Scenario: Rango de varios meses
- **WHEN** el usuario exporta un rango de doce meses
- **THEN** la llamada no lleva `_dividir_` con valor y el Excel trae una única hoja `Datos`, con `SALDO_INICIAL` y
  `SALDO_FINAL` de todo el rango

### Requirement: Indicador de carga
El formulario SHALL mostrar `#spinner` desde que se envía la exportación hasta que el servidor responde, con éxito
o con error.

#### Scenario: Exportación en curso
- **WHEN** la exportación fue enviada y el servidor todavía no respondió
- **THEN** `#spinner` está visible y cubre la pantalla

#### Scenario: Fin de la exportación
- **WHEN** el servidor responde con el archivo o con un error
- **THEN** `#spinner` se oculta

### Requirement: Errores visibles
Toda falla de la exportación SHALL informarse al usuario con `BSAlert`, sin descargar ningún archivo.

#### Scenario: Error del servidor
- **WHEN** `Export/GenerarExcel` devuelve un error o no está publicado (404)
- **THEN** se oculta `#spinner` y se muestra un `BSAlert` con el error

#### Scenario: Servidor sin la función de exportación
- **WHEN** `typeof WebapiJKMT.exportar` no es `function`
- **THEN** se muestra un `BSAlert` que indica que la exportación no está disponible en este servidor
- **AND** no se muestra `#spinner` ni se produce un error de JavaScript

### Requirement: Los demás alias no cambian
`btnExportar` SHALL conservar su comportamiento actual para todo otro valor de `FORM_ALIAS_HIDDEN` y para el
formulario sin alias.

#### Scenario: Libro Mayor y otros alias
- **WHEN** el usuario exporta desde `abm/mayor_contabilidad` sin alias o desde `listado_balance_prueba_terceros`
- **THEN** el Excel se genera como antes de este change, con el mismo nombre y las mismas columnas
