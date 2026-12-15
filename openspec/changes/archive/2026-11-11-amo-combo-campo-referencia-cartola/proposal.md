**Tarea JKmate:** #D-6617 -- Combo de campos de CARTOLAS_BANCOS en columna CAMPO_REFERENCIA del formulario Formatos Cartolas Bancos

## Why

En Formatos Cartolas Bancos (`abm/formatos_cartolas_bancos`), la columna `CAMPO_REFERENCIA` de `GRILLA_DETALLE` se carga como texto libre. `PROC_IMPORT_CARTOLA` compara ese valor contra una lista fija de nombres de campo (`IF (:CAMPO_REFERENCIA = '...')`) y, si no coincide exacto, descarta la columna sin avisar. En DESARROLLO ya hay valores que no sirven (`AS`: 1 fila; `prueba`: 2 filas). Con un combo que ofrezca solo los nombres válidos, un formato ya no puede quedar mal configurado y la importación carga todas las columnas que debe.

## What Changes

- SP nuevo `PROC_LIST_CAMPOS_REF_CARTOLA`, de solo lectura y seleccionable, que devuelve los 35 nombres de campo que compara `PROC_IMPORT_CARTOLA`. La lista vive en la base (BD-01), no en el JS.
- La columna `CAMPO_REFERENCIA` (ID `CAMPO_REFERENCIA`, ORDEN 9) de `GRILLA_DETALLE` (100845807) pasa de INPUT TEXT (1) a SELECT AJAX (17), con su `DATASET` apuntando a ese SP. Es el mismo patrón que ya usan `TIPO_DATO` y `FORMATO_FECHA` en esa grilla (CTRL-01).
- Webservice nuevo `PROC_LIST_CAMPOS_REF_CARTOLA`, linkeado al formulario, y evento `onSearch` en la columna que llena el combo con los 35 valores. La búsqueda de la grilla de la plataforma devuelve como máximo 12 opciones, y eso se detectó al implementar. Así se vuelve a lo que pedía la tarea (webservice y carga por JS); ver design.md D1.

## Capabilities

### New Capabilities
- `formatos_cartolas_bancos/seleccion-campo-referencia`: elegir el campo de referencia de cada columna del formato de cartola desde una lista cerrada con los campos que reconoce la importación.

### Modified Capabilities
_(ninguna)_

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/` (`abm/formatos_cartolas_bancos`, COD_PROCESO_SISTEMA 100841252). Solo cambia la columna `CAMPO_REFERENCIA` de `GRILLA_DETALLE`.
- **Tools MCP (cambio estructural):** `modificar_columna_grilla` (formId 100841252, idGrilla 100845807, ordenColumna 9), `crear_webservice_desde_procedure`, `crear_evento_formulario` (`SCRIPTS`, 1030), `crear_evento_columna_grilla` (`onSearch`, 25) y `compilar_y_previsualizar`.
- **Cambios de BD:** un SP nuevo, `PROC_LIST_CAMPOS_REF_CARTOLA`, con su script en `db-scripts/formatos_cartolas_bancos/pendientes/PROC_LIST_CAMPOS_REF_CARTOLA.sql`. No hay cambios de esquema en tablas: `DET_FORMATOS_CARTOLAS_BANCOS.CAMPO_REFERENCIA` sigue siendo `VARCHAR(30)`.
- **Dependencias nuevas en `dependencias.json`:** el webservice `PROC_LIST_CAMPOS_REF_CARTOLA`.
- **Objetos existentes modificados:** ninguno. No se toca `PROC_IMPORT_CARTOLA` ni otro SP, webservice, browser o reporte, así que no aplica `JKMT_DONDE_SE_USA`.
- **Fuera de alcance:** modificar `PROC_IMPORT_CARTOLA`; la columna `CAMPO_REFERENCIA_NEGATIVO`; corregir las filas ya grabadas con valores inválidos (`AS`, `prueba`).
- **A tener en cuenta al probar:** en `PROC_IMPORT_CARTOLA`, `CAMPO_REFERENCIA = 'HABER'` carga la variable `DEBE` y `'DEBE'` carga `HABER` (están cruzados). No se corrige en este change.
