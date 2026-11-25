# Proposal

## Why

Armar un formato en `abm/formatos_cartolas_bancos` (100841252) es manual y propenso a error: el
usuario abre el archivo del banco, adivina separador, líneas de encabezado, columna de cada dato,
orden y separador de fecha, separadores decimal/miles, y carga una fila de `GRILLA_DETALLE` por
columna. Los errores recién aparecen al guardar (`PROC_VAL_FORMATO_CARTOLA`) o, peor, al importar.
Si el usuario sube un archivo de muestra y el sistema propone la configuración, la carga es más rápida
y se equivoca menos.

## What Changes

- **Subir un archivo de muestra** (Excel `.xls`/`.xlsx`, CSV o TXT) en `abm/formatos_cartolas_bancos`:
  el sistema lo analiza en el servidor y muestra una vista previa de las primeras filas con el dato que
  asignó a cada columna y qué tan seguro está.
- **Detección inteligente**: separador de columnas y comillas, líneas de encabezado a saltar, tipo de
  cada columna (fecha/numérico/entero/texto), orden y separador de fecha, separadores decimal/miles,
  destino de cada columna (`FECHA`, `CONCEPTO`, `DEBE`/`HABER`, importe con signo, columna de tipo D/C,
  `SALDO`, `COD_MOVIMIENTO_BANCO`), siempre en el idioma del banco (`DEBE` = débito/cargo,
  `HABER` = crédito/abono). Una columna que no se reconoce con seguridad queda sin destino y se avisa.
- **Aplicar a la pantalla**: al confirmar, completa la cabecera (`CARACTER_SEPARADOR`,
  `CANT_FILAS_EXCLUIR`, `DELIMITADOR_CADENA`, `TIPO_ARCHIVO`) y agrega una fila por columna
  reconocida a `GRILLA_DETALLE`. Si la grilla ya tiene filas, pide confirmación antes de reemplazar.
  No guarda nada: el guardado sigue pasando por `PROC_VAL_FORMATO_CARTOLA`.
- **Función Externa nueva `ANALIZAR_ARCHIVO_CARTOLA`** (C#, sin librerías externas), que reutiliza la
  lógica del lector de Excel de `LEER_EXCEL_CARTOLA`.
- **Guía**: `ayudaFormatoCartola` suma el paso "subí un archivo de muestra".

## Capabilities

### New Capabilities
- `formatos_cartolas_bancos/sugerencia-formato-desde-archivo`: análisis de un archivo de muestra del
  banco y propuesta de la configuración del formato (cabecera y columnas) para revisarla y guardarla.

### Modified Capabilities
<!-- Ninguna: `formatos_cartolas_bancos/configuracion-formato-cartola` no cambia sus requisitos
(la validación al guardar y el vocabulario de destinos quedan igual). -->

## Impact

- **Formulario**: `JK3-ADA/Forms/100841252-formatos_cartolas_bancos/`: controles nuevos (archivo,
  botón, HTMLBOX de vista previa) con `crear_control`; evento del control de archivo/botón con
  `crear_evento_control`; `FORM_SCRIPTS` (funciones de análisis/aplicación, se reescribe completo);
  texto de `ayudaFormatoCartola` con `modificar_control`.
- **Función Externa**: `ANALIZAR_ARCHIVO_CARTOLA` (`crear_funcion_externa`, código en
  `funcion-externa/ANALIZAR_ARCHIVO_CARTOLA.cs` de este change). Requiere reiniciar el webservice de
  DESARROLLO para cargarla.
- **Dependencia**: el lector de Excel de `LEER_EXCEL_CARTOLA` (change `dreg-importar-cartola-excel`,
  sin archivar). Este change copia la lógica de lectura en su propia clase (las Funciones Externas son
  independientes), por lo que no depende de que aquella esté desplegada.
- **BD**: sin cambios de esquema ni scripts en `db-scripts/`.
- **Consumidores** (`JKMT_DONDE_SE_USA`): no se modifica ningún SP, webservice, browser ni reporte
  existente; no aplica.
- **Testing**: `abm/formatos_cartolas_bancos` ya figura en `playwright/formularios.json` (smoke genérico).
