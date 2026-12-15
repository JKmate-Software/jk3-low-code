**Tarea JKmate:** #6392 -- Bienes de uso en Artículos: NIF opcional por empresa, empleado responsable, valor original y residual automático
**Ticket JKmate:** #74907 -- Bienes de uso en Artículos (INMOBILIARIA DE CORTES / Jardines del Recuerdo)

## Why

En la agrupación "Bienes de uso" del ABM Artículos (`abm/articulos`), INMOBILIARIA DE CORTES no puede
dar de alta bienes sin cargar datos de Normas Internacionales (NIF) que no usa, el empleado
responsable elegido no se graba (y una modificación lo borra), el Valor Original se muestra siempre
en 0 y el Valor Residual se carga a mano cuando el cliente quiere que sea un porcentaje fijo del
precio de compra. Corregirlo antes de D-6396 (ticket #74905), que parte de estos mismos eventos.

## What Changes

- Configuración por base "usa NIF" (macro `BUUSANIF` en `CONFIGURACION_GENERAL`): si vale 0, la
  sección "Normas Internacionales" (`CONTROL_FORM_100012921`) se oculta en Bienes de uso y
  `verificarCampos` no exige `vida_util_nif` ni `periodo_amort_nif`. Sin la macro, o con 1, el
  comportamiento actual no cambia.
- `FORM_ONAFTERINSERTRECORD` y `FORM_ONAFTERUPDATERECORD` envían `COD_EMPLEADO_RESPONSABLE` (valor de
  `#empleado`) a `grabarBienesUsoWeb`.
- El Valor Original (`valor_original`) muestra `ARTICULOS.PRECIO_COMPRA` al abrir el bien y durante
  la carga; se deja de forzarlo a 0 en `verificarCampos` y `FORM_ONLOADRECORD`.
- Configuración por base "% valor residual de bienes de uso" (macro `BUPORCRES`): con un porcentaje
  configurado, en el **alta** de un bien de uso `valor_residual` se calcula como precio de compra x
  porcentaje, se recalcula al cambiar el precio y no es editable. En la modificación el campo queda
  como hoy (editable, valor grabado). Sin porcentaje configurado, no cambia nada.
- Nuevo SP de solo lectura `PROC_GET_CONFIG_BIENES_USO` (+ webservice homónimo) que devuelve ambas
  configuraciones y el valor residual calculado para un precio dado.

## Capabilities

### New Capabilities
- `articulos/bienes-uso`: comportamiento de la agrupación "Bienes de uso" del ABM Artículos — sección
  NIF según configuración, grabado del empleado responsable, Valor Original y Valor Residual
  automático en el alta.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111731-articulos/` (`abm/articulos`, COD_PROCESO_SISTEMA
  1111111731). Eventos a editar (todos existentes, se editan los `.js`): `FORM_SCRIPTS`
  (`verificarCampos`, `cargarDatosArticuloBienDeUso`, `ocultarContenedorAgrupacion` + funciones
  nuevas), `FORM_ONLOADRECORD`, `FORM_ONAFTERINSERTRECORD`, `FORM_ONAFTERUPDATERECORD`,
  `13262-PRECIO_COMPRA_CHANGE`.
- **Tools MCP**: sin cambios de controles (no hay `crear_control`/`modificar_control`). Se usa
  `crear_webservice_desde_procedure` para dar de alta y linkear `PROC_GET_CONFIG_BIENES_USO`, y
  `compilar_y_previsualizar` al final.
- **BD** (scripts en `db-scripts/articulos/pendientes/`, se aplican con confirmación en
  `jkmate-apply`):
  - `INSERT` de las macros `BUUSANIF` y `BUPORCRES` en `CONFIGURACION_GENERAL` (catálogo nuevo).
  - `CREATE OR ALTER PROCEDURE PROC_GET_CONFIG_BIENES_USO` (objeto nuevo, solo lectura).
  - Sin cambios de esquema de tablas. No se modifica `PROC_GRABAR_BIENES_DE_USO_WEB` ni los SPs de
    depreciación (`PROC_GET_BIENES_AMORTIZACION`, `PROC_CALCULO_AMORTIZACION_NIF`).
- **Dependencias** (`dependencias/dependencias.json`): se agrega `PROC_GET_CONFIG_BIENES_USO` (lo
  linkea `crear_webservice_desde_procedure`).
- **Objetos existentes modificados**: ningún SP, webservice, browser ni reporte existente se
  modifica, por lo que no aplica el análisis `JKMT_DONDE_SE_USA`.
- **Despliegue en el cliente**: en la base de INMOBILIARIA DE CORTES las macros deben quedar con
  `BUUSANIF = 0` y `BUPORCRES = 1` (fuera del flujo de `db-scripts/`, que solo aplica en
  DESARROLLO).
- **Coordinación**: D-6396 (ticket #74905) toca `FORM_ONAFTERINSERTRECORD`,
  `FORM_ONAFTERUPDATERECORD` y `PROC_GRABAR_BIENES_DE_USO_WEB`; se propone después de implementar
  este change, partiendo de los eventos ya modificados.
