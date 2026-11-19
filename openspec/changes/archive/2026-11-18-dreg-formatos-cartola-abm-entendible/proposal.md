# Proposal

## Why

Configurar un formato de cartola en `abm/formatos_cartolas_bancos` hoy obliga a adivinar. La lista
"Campo de referencia" mezcla datos útiles con campos técnicos que se pisan o se ignoran. Nada dice
que `DEBE` es el débito del banco ni que el código de `VALOR_HABER` es el de los débitos. Hay 5
columnas que no hacen nada, ninguna validación y un evento roto. Por eso los formatos fallan
recién al importar o, peor, importan datos falsos sin error (auditoría
`docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md`, hallazgos F-05,
F-06, F-07, F-11, F-12, F-13, A-01, A-02 y A-03).

Es el paso 1 de 4 para ordenar el circuito de conciliación bancaria en DESARROLLO (entorno de
prueba). Se empieza por el formato porque es lo primero que configura el usuario y la fuente de la
mayoría de los errores. Los pasos siguientes son la importación (`PROC_IMPORT_CARTOLA`), la Pre
Conciliación sin cruces Debe/Haber y los reportes, y un formato simplificado opcional.

## What Changes

- **Un solo idioma en pantalla, el del banco**: `DEBE` = débito/cargo del banco (sale dinero) y
  `HABER` = crédito/abono del banco (entra dinero), dicho explícitamente en la lista de destinos, en
  los rótulos y en la ayuda. **Sin cambios en cómo importa `PROC_IMPORT_CARTOLA`**.
- `PROC_LIST_CAMPOS_REF_CARTOLA` devuelve, además del código, una **descripción** y el **tipo de
  dato** de cada destino. Deja de ofrecer `COD_CARTOLA_BANCO`, `COD_CARTOLA_IMPORTADA`,
  `COD_CONCILIACION_BANCARIA`, `ESTADO`, `COD_USUARIO`, `FECHA_CREACION`, `VALOR_DEBE`,
  `VALOR_HABER` y `NRO_CARTOLA`.
- Grilla `GRILLA_DETALLE`:
  - Rótulos que dicen lo que hacen.
  - `CAMPO_REFERENCIA_NEGATIVO` pasa de texto libre a desplegable Débito/Crédito.
  - `FORMATO_FECHA` muestra un ejemplo de cada orden.
  - Se ocultan `DESDE_CARACTER`, `HASTA_CARACTER`, `USA_MULTIPLICADOR` y `MULTIPLICADOR`.
- **Tipo de dato automático**: al elegir el destino de una columna, `TIPO_DATO` se completa solo (`FECHA` → Fecha, importes y saldos → Numérico, resto → Caracter). Al agregar una fila, la columna del archivo se propone sola.
- **Validación al guardar** con un SP nuevo, `PROC_VAL_FORMATO_CARTOLA`, que devuelve todos los
  problemas juntos:
  - Banco y separador obligatorios.
  - Columna del archivo obligatoria y sin repetir.
  - `FECHA` obligatoria, con separador de fecha.
  - Al menos un importe, con separador decimal.
  - Cada destino una sola vez.
  - Reglas del caso "importe + columna de tipo".
- Cabecera con rótulos claros; banco y separador marcados como obligatorios.
- Se corrigen `TIPO_DE_DATO_ONSELECTITEM` (A-01) y la validación muerta de los `ONBEFORE*` (A-02).
- **Ayuda en pantalla** con los 3 casos de importes: dos columnas, importe con signo, importe + columna de tipo.

Fuera de alcance (pasos siguientes):
- Paso 2: errores de `PROC_IMPORT_CARTOLA` (F-01, F-02, F-08, F-09, F-10, F-12 en la copia a
  `CARTOLAS_BANCOS`) y el JS de `abm/ImportarCartola`.
- Paso 3: Pre Conciliación y reportes sin cruces Debe/Haber, incluida la reversión de
  `PROC_GEN_MOVIMIEN_CARTOL` aplicada el 2026-11-18.
- Paso 4: formato de campos fijos y lectores antiguos por banco.

## Capabilities

### New Capabilities
- `formatos_cartolas_bancos/configuracion-formato-cartola`: cómo se define un formato de cartola en el ABM. Cubre el vocabulario de destinos y del débito/crédito, qué datos se piden, qué se completa solo y qué se valida antes de guardar.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario**: `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/` (`abm/formatos_cartolas_bancos`).
  - Controles: `CONTROL_FORM_100843621` (Tipo Archivo), `CONTROL_FORM_100843622` (Banco),
    `CARACTER_SEPARADORID`, `CONTROL_FORM_100843624`, `CONTROL_FORM_111746315`,
    `CONTROL_FORM_111746316`, `CONTROL_FORM_111746317` y un HTMLBOX nuevo de ayuda.
  - Columnas de `GRILLA_DETALLE` (100845807): `ORDEN`, `DESDE_CARACTER`, `HASTA_CARACTER`,
    `NUMERO_COLUMNA`, `USA_MULTIPLICADOR`, `MULTIPLICADOR`, `CAMPO_REFERENCIA`,
    `CAMPO_REFERENCIA_NEGATIVO`, `FORMATO_FECHA`, `VALOR_DEBE`, `VALOR_HABER`.
  - Eventos: `FORM_SCRIPTS`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`,
    `GRILLA_DETALLE_ANTESAGREGARFILAFORM`, `TIPO_DE_DATO_ONSELECTITEM`; nuevo
    `CAMPO_REFERENCIA_ONSELECTITEM`.
- **Tools MCP**: `modificar_control`, `crear_control`, `mover_control`, `modificar_columna_grilla`,
  `crear_evento_columna_grilla`, `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/formatos_cartolas_bancos/`, ISO-8859-1):
  - `PROC_LIST_CAMPOS_REF_CARTOLA` modificado: agrega `DESCRIPCION` y `TIPO_DATO`, quita 9
    destinos. Lleva respaldo en `rollback/`.
  - Nuevos: `PROC_LIST_FMT_FECHA_CARTOLA` y `PROC_VAL_FORMATO_CARTOLA`.
  - Sin cambios de esquema de tablas.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_LIST_CAMPOS_REF_CARTOLA` solo lo usa `abm/formatos_cartolas_bancos` (`FORM_SCRIPTS`,
    webservice homónimo). Riesgo **MEDIO**: agrega columnas de salida (BAJO) y deja de listar
    destinos (MEDIO). Los formatos existentes no se tocan: los valores guardados siguen siendo
    válidos para `PROC_IMPORT_CARTOLA`.
  - `PROC_IMPORT_CARTOLA` no cambia.
- **Dependencias a declarar** en `dependencias/dependencias.json`: webservice
  `PROC_VAL_FORMATO_CARTOLA` (se linkea al crearlo).
- **Despliegue**: solo DESARROLLO. En FUTURO64 los formatos ubican la columna por `ORDEN` (no por
  `NUMERO_COLUMNA`), así que este ABM y el SP de importación de DESARROLLO no son compatibles con
  esos datos sin migración; se trata en el paso 4.
