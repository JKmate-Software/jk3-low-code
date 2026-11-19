# Tasks

Formulario: `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/` (`abm/formatos_cartolas_bancos`).
Scripts: `db-scripts/formatos_cartolas_bancos/` (ISO-8859-1). Antes de tocar el formulario, leer su `AGENTS.md`.

## 1. Base de datos

- [x] 1.1 Extraer el DDL actual de `PROC_LIST_CAMPOS_REF_CARTOLA` con `extract_ddl` de `jk3-DESARROLLO`, envuelto en `SET TERM`, a `db-scripts/formatos_cartolas_bancos/rollback/01-PROC_LIST_CAMPOS_REF_CARTOLA-rollback.sql` (ISO-8859-1). Verificar que tenga los 35 destinos de la versión D-6617 y que `partir-sql.ps1` lo parta en 1 sentencia.
- [x] 1.2 Aplicar con confirmación (`jkmate-apply`) `pendientes/01-PROC_LIST_CAMPOS_REF_CARTOLA.sql`. Verificar:
  - `SELECT * FROM PROC_LIST_CAMPOS_REF_CARTOLA` devuelve 26 filas con `DESCRIPCION` y `TIPO_DATO`, y ninguna de `ESTADO`, `NRO_CARTOLA` ni `VALOR_HABER`;
  - `SELECT COUNT(*) FROM PROC_GET_DOMINIO('TIPO_DATO') D JOIN PROC_LIST_CAMPOS_REF_CARTOLA P ON P.TIPO_DATO = D.CADENA` devuelve 26 (los acentos coinciden con el dominio).
- [x] 1.3 Aplicar `pendientes/02-PROC_LIST_FMT_FECHA_CARTOLA.sql`. Verificar que `SELECT * FROM PROC_LIST_FMT_FECHA_CARTOLA` devuelve las 6 órdenes con su ejemplo.
- [x] 1.4 Aplicar `pendientes/03-PROC_VAL_FORMATO_CARTOLA.sql`. Verificar con `SELECT` directos:
  - un formato válido (`FECHA` con `/`, `DEBE` y `HABER` con `,`, columnas 1, 4 y 5) devuelve `RESULTADO = 1`;
  - un formato sin banco, con la columna 4 repetida y `FECHA` sin separador devuelve `RESULTADO = 0` con esos 3 problemas, uno por línea.
- [x] 1.5 Crear el webservice con `crear_webservice_desde_procedure` (`PROC_VAL_FORMATO_CARTOLA`, linkeado al formulario 100841252). Verificar con `consultar_parametros_webservice` que los parámetros son `P_COD_BANCO`, `P_CARACTER_SEPARADOR` y `P_DETALLE` (tipo texto/BLOB), y que figura en `dependencias/dependencias.json`.

## 2. Estructura del formulario

- [x] 2.1 Cabecera, con `modificar_control`:
  - `CONTROL_FORM_100843622` (Banco): `REQUERIDO = 1`.
  - `CARACTER_SEPARADORID`: título "Separador de columnas", `REQUERIDO = 1`.
  - `CONTROL_FORM_100843624`: "Líneas de encabezado a saltar".
  - `CONTROL_FORM_111746317`: "Caracteres a quitar al inicio de cada línea".
  - `CONTROL_FORM_111746315`: "Caracteres a quitar al final de cada línea".
  - `CONTROL_FORM_111746316`: "Comillas que encierran los textos".
  - `CONTROL_FORM_100843621`: "Tipo de archivo (informativo)".
- [x] 2.2 Columnas de `GRILLA_DETALLE` (100845807), con `modificar_columna_grilla`:
  - `OCULTA = 1` en `DESDE_CARACTER`, `HASTA_CARACTER`, `USA_MULTIPLICADOR` y `MULTIPLICADOR`.
  - `ORDEN`: título "Fila", sigue editable (pedido del desarrollador).
  - `NUMERO_COLUMNA`: "Columna del archivo (1 = primera)".
  - `TIPO_DATO`: "Tipo de dato (automático)".
  - `USAR_VALOR_ABSOLUTO`: "Guardar el importe sin signo".
  - `VALOR_HABER`: "Código de débito (cargo)".
  - `VALOR_DEBE`: "Código de crédito (abono)".
- [x] 2.3 Combos de `GRILLA_DETALLE`, con `modificar_columna_grilla`:
  - `CAMPO_REFERENCIA`: título "Dato que contiene", `DATASET` = `SELECT P.CAMPO_REFERENCIA, P.DESCRIPCION FROM PROC_LIST_CAMPOS_REF_CARTOLA P`, `CAMPO_DESC_DATASET = DESCRIPCION`.
  - `CAMPO_REFERENCIA_NEGATIVO`: `COD_TIPO_CONTROL = 17`, título "Si el importe viene negativo, tratarlo como", `DATASET` con `WHERE P.CAMPO_REFERENCIA IN ('DEBE', 'HABER')`, clave `CAMPO_REFERENCIA`, descripción `DESCRIPCION`.
  - `FORMATO_FECHA`: `DATASET` = `SELECT P.CODIGO, P.DESCRIPCION FROM PROC_LIST_FMT_FECHA_CARTOLA P`, clave `CODIGO`, descripción `DESCRIPCION`.
- [x] 2.4 Ayuda en pantalla:
  - Crear con `crear_control` un HTMLBOX (`COD_TIPO_CONTROL = 29`, ID `ayudaFormatoCartola`, `RESPONSIVE = col-md-12`).
  - Contenido: los 3 casos de importe con el destino de cada columna. Dos columnas: Débito → `DEBE`, Crédito → `HABER`. Importe con signo: `HABER` + "si es negativo: `DEBE`". Importe + tipo: importe → `HABER`, tipo → `TIPO_MOVIMIENTO`, con los códigos de débito y crédito.
  - Notas vigentes hasta el paso 2: códigos de tipo repetidos en todas las filas, descripción de hasta 20 caracteres, celdas vacías completadas con 0.
  - Ubicarlo con `mover_control` entre la cabecera y `GRILLA_DETALLE`.
- [x] 2.5 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`. Verificar en frío:
  - en `form.json` (buscando cada ID): las 4 columnas con `OCULTA: 1`, los `DATASET` nuevos, `CAMPO_REFERENCIA_NEGATIVO` con `COD_TIPO_CONTROL: 17`, y `REQUERIDO` en Banco y Separador;
  - en `form.html`: `ayudaFormatoCartola` antes de la grilla.

## 3. Eventos

- [x] 3.1 `eventos/100841252-FORM_SCRIPTS.js`: escribir el archivo completo y releerlo contra el original. Funciones:
  - caché de `PROC_LIST_CAMPOS_REF_CARTOLA` con `DESCRIPCION` y `TIPO_DATO`;
  - `mostrarCamposReferencia`, con texto "CODIGO - descripción" y búsqueda por código o descripción, sin distinguir mayúsculas;
  - `tipoDatoDeCampo(campo)`;
  - `valorCombo(valor)`, que toma lo anterior a `;`;
  - `validarFormatoCartola()`: arma `P_DETALLE` como en design D3, llama `WebserviceJKMT.Ejecutar("PROC_VAL_FORMATO_CARTOLA", …, false)`, muestra `MENSAJE_ERROR` con `BSAlert` (`\n` → `<br>`), avisa también desde `callbackError` y devuelve `true`/`false`.
  
  Sin `alert`, sin variables implícitas. Verificar en pantalla que el combo "Dato que contiene" muestra las descripciones y busca por "operación".
- [x] 3.2 Crear `CAMPO_REFERENCIA_ONSELECTITEM` con `crear_evento_columna_grilla` (control 100845807, columna `CAMPO_REFERENCIA`, evento `onSelectItem`, cód. 24; confirmado en `relaciones_controles` para el tipo 17). Debe completar `JKSelectInstances["TIPO_DE_DATO_ROW_" + framepadre.data.row]` con `tipoDatoDeCampo(value)` y no hacer nada si `value` viene vacío. Verificar que al elegir `FECHA` el tipo queda en Fecha y al elegir `HABER`, en Numérico.
- [x] 3.3 Reescribir `eventos/100841252-100845807-8-TIPO_DE_DATO_ONSELECTITEM.js` según design D5: fila de `framepadre.data.row` declarada antes del `if` e ids `_ROW_<i>`. Archivo completo y relectura. Verificar sin errores en consola:
  - al limpiar el tipo se habilitan todos los campos de la fila;
  - con Fecha se deshabilitan solo los separadores numéricos de esa fila.
- [x] 3.4 Reescribir `eventos/100841252-FORM_ONBEFOREINSERTRECORD.js` y `eventos/100841252-FORM_ONBEFOREUPDATERECORD.js` como `return validarFormatoCartola();`, reemplazando la validación muerta del separador (A-02). Verificar con los escenarios de "Validación del formato antes de guardar" del spec: válido, varios errores a la vez, y falla del webservice simulada con un parámetro inválido.
- [x] 3.5 `eventos/100841252-100845807-GRILLA_DETALLE_ANTESAGREGARFILAFORM.js`: agregar `NUMERO_COLUMNA: index + 1` a la fila nueva. Verificar que la cuarta fila trae Fila 4 y Columna 4.
- [x] 3.6 Ejecutar `compilar_y_previsualizar` (`exitoso: true`). Verificar en frío en `form.json` que la columna `CAMPO_REFERENCIA` lista `EVENTOS` con `COD_TIPO_EVENTO: 24` y `25`.
- [x] 3.7 Verificar en pantalla, con un formato de prueba, que `P_DETALLE` llega bien en dos casos: al guardar con una fila todavía en edición, y con los combos (valores sin `;texto`). Si `guardarFilaGrilla` o el formato del valor difieren de lo supuesto en design D3, ajustar `validarFormatoCartola()` y repetir.

## 4. Documentación

- [x] 4.1 Actualizar `docs/auditorias/conciliacion-bancaria/tutorial-conciliacion-bancaria.md` §2.2, §2.3, §2.4, §2.5 y §7: rótulos nuevos, destinos con descripción, tipo automático, validaciones al guardar, códigos de débito y crédito, columnas ocultas. Verificar releyendo que cada rótulo citado coincide con `form.json`.
- [x] 4.2 En `docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md`, marcar F-05, F-06 (validación), F-07 (rótulos), F-11, F-13, A-01, A-02 y A-03 como resueltos en DESARROLLO por este change. Verificar que la §8 siga reflejando los pasos 2 a 4.

## 5. Testing

- [ ] 5.1 **Testing automatizado (Playwright):** el formulario ya está en `playwright/formularios.json` (`codProcesoSistema` 100841252), así que lo cubre el smoke genérico y no hay spec que escribir. Correr `npm test -- -g "formatos_cartolas_bancos"` desde el toolchain de Playwright (ver `playwright/README.md`; nunca `npm install` sobre `Z:`) y verificar que pasa.
- [x] 5.2 **Verificación manual** (lo que el smoke no cubre: reglas de negocio de la validación), con confirmación del desarrollador y, de preferencia, captura. Confirmado por el desarrollador el 2026-11-18, probando en FUTURO testing (192.168.101.118:7000, formato 2 guardado) tras aplicar `docs/despliegues/futuro64-test/formatos_cartolas_bancos.sql`:
  - un formato nuevo válido de dos columnas se guarda;
  - el mismo con 3 errores muestra un único `BSAlert` con los 3;
  - un formato "importe + tipo" con el importe como `DEBE` es rechazado con el mensaje del caso;
  - el formato 11 de DESARROLLO abre, muestra las descripciones y se guarda.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando el desarrollador apruebe la verificación.
- Siguiente paso del plan: change de importación (`PROC_IMPORT_CARTOLA` y `abm/ImportarCartola`: F-01, F-02, F-08, F-09, F-10, F-12, F-15, F-16 e I-02).
