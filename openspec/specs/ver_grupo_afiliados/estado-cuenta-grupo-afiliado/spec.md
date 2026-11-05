# ver_grupo_afiliados/estado-cuenta-grupo-afiliado Specification

## Purpose

Permite que el afiliado, desde la autoconsulta `abm/ver_grupo_afiliados`, descargue en PDF el estado de
cuenta (reporte `ReporteConfigCuotasPeriodicas`) de cada uno de sus grupos de cuota periódica.

## Requirements

### Requirement: Columna "Ver estado de cuenta" en GRILLA_SOLICITUDES
La grilla `GRILLA_SOLICITUDES` SHALL mostrar una columna "Ver estado de cuenta" (campo
`ESTADO_CUENTA`) con un botón en cada fila devuelta por `PROC_GET_CUOTAS_PER_X_COD_CLI`. La columna de
certificado existente (`ACCIONES`) SHALL seguir funcionando igual.

#### Scenario: Grilla con grupos
- **WHEN** el formulario carga y `PROC_GET_CUOTAS_PER_X_COD_CLI` devuelve una o más filas
- **THEN** cada fila de `GRILLA_SOLICITUDES` muestra el botón de `ACCIONES` (certificado) y el botón de `ESTADO_CUENTA`

### Requirement: GRILLA_SOLICITUDES sin columna de selección
La grilla `GRILLA_SOLICITUDES` SHALL mostrarse sin la columna de selección (`_SEL_`, checkbox), ya que
el formulario no opera sobre filas seleccionadas.

#### Scenario: Grilla cargada sin columna de selección
- **WHEN** el formulario carga y se llena `GRILLA_SOLICITUDES`
- **THEN** la primera columna visible es "Nro solicitud" y no se muestra ningún checkbox de selección

### Requirement: Generación del estado de cuenta en PDF
Al pulsar el botón de `ESTADO_CUENTA` de una fila, el sistema SHALL consultar
`PROC_EMPRESA_CRED_CONFIG` con `TABLA = 'CUOTAS_PERIODICAS'` y `CODIGO = COD_CONFIGURACION` de esa fila,
y SHALL generar el reporte `ReporteConfigCuotasPeriodicas` en PDF con `PCOD_CONFIGURACION =
COD_CONFIGURACION` y `COD_EMPRESA_ENTRADA = COD_EMPRESA` devuelto, abriéndolo en una pestaña nueva.
Mientras se genera, el sistema SHALL mostrar el control `spinner`.

#### Scenario: Empresa encontrada
- **WHEN** el afiliado pulsa el botón de `ESTADO_CUENTA` y `PROC_EMPRESA_CRED_CONFIG` devuelve una fila con `COD_EMPRESA`
- **THEN** se abre en una pestaña nueva el PDF de `ReporteConfigCuotasPeriodicas` para ese `COD_CONFIGURACION`, con los datos de esa empresa en el encabezado

#### Scenario: Empresa no encontrada o error al consultarla
- **WHEN** `PROC_EMPRESA_CRED_CONFIG` no devuelve filas o falla
- **THEN** el PDF se genera igual con `PCOD_CONFIGURACION` y sin `COD_EMPRESA_ENTRADA`

#### Scenario: Error al generar el PDF
- **WHEN** la generación del PDF por `stimulsoft/getreportpdf` falla
- **THEN** se oculta `spinner` y se muestra el error con `BSAlert`, sin abrir ninguna pestaña
