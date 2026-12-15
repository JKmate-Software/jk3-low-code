## Context

Ver `proposal.md` (Why) para la motivación. Contexto técnico relevante para el cómo:

- `select_contrato` y `select_lista` son controles `SELECT AJAX` (búsqueda incremental contra BD),
  por lo que su DOM solo expone el código y el texto del ítem elegido — no el resto de las columnas
  del dataset (`CATEGORIA` incluida). Conocer la categoría del tipo de contrato elegido requiere una
  consulta al servidor.
- `PROC_GET_TIPOS_CONTRATO` (dataset de `select_contrato`) no recibe parámetros de entrada: siempre
  devuelve todas las filas de `TIPOS_CONTRATOS`, con `CATEGORIA` incluida. Hoy solo está embebido
  como DATASET del combo (`form.json`), no se invoca desde JS ni está en `dependencias.json`.
  Filtrar por `COD_TIPO_CONTRATO` queda del lado cliente.
- Convención del repo (`jk3-javascript-conventions`): la lógica de negocio se declara como funciones
  en `SCRIPT` (`FORM_SCRIPTS.js`); los handlers de evento solo llaman a esas funciones, sin lógica
  extensa inline.
- `FORM_ONBEFOREINSERTRECORD.js`/`FORM_ONBEFOREUPDATERECORD.js` ya llaman a `verificarControlesCombos()`
  y devuelven `true`/`false` para continuar/cancelar el guardado (patrón estándar de los eventos
  `onBefore*` en formularios ABM de JK3).

## Goals / Non-Goals

**Goals:**
- Resolver la categoría del tipo de contrato seleccionado sin depender de que el usuario vuelva a
  tocar `select_contrato` (cubrir alta y edición).
- Bloquear el guardado con un mensaje claro cuando corresponda, sin afectar el flujo cuando el tipo
  de contrato no es de categoría Parcela.

**Non-Goals:**
- No se optimiza la consulta de categorías con un webservice filtrado nuevo (fuera de alcance, ver
  proposal.md — no se crea/modifica ningún procedure).
- No se reactiva ni se limpia el código muerto de validaciones anteriores (`NO USAR MAS ESTA
  VALIDACION`) ni el filtro en cascada comentado de `SELECT_PROPUESTA_ONSELECTITEM`.
- No se corrige el `CAMPO_FILTRO` vestigial de `select_contrato`.

## Decisions

**Función compartida en `FORM_SCRIPTS.js` para resolver y guardar la categoría.**
Se agrega una función `actualizarCategoriaContratoSeleccionado(codTipoContrato)` que:
- Si `codTipoContrato` es vacío/nulo, limpia el estado (equivalente a "no Parcela").
- Si no, invoca `WebserviceJKMT.Ejecutar('PROC_GET_TIPOS_CONTRATO', {}, ..., ..., false)` de forma
  síncrona, busca en el array resultado la fila cuyo `COD_TIPO_CONTRATO` coincide, y guarda en una
  variable global de módulo (junto a las ya existentes `tienePlanesVenta`/`tieneListaPrecios`) si esa
  categoría es `'Parcela'`.

Se llama desde dos puntos:
1. El evento nuevo `ONSELECTITEM` de `select_contrato` (interacción del usuario).
2. `FORM_ONLOADRECORD.js`, con `row.coD_TIPO_CONTRATO` (edición de un registro existente), para que
   el estado quede correcto sin depender de que el usuario retoque el combo.

Alternativa considerada: consultar la categoría recién en `FORM_ONBEFOREINSERTRECORD`/
`FORM_ONBEFOREUPDATERECORD` (sin variable de estado, sin tocar `onLoadRecord` ni agregar un evento
nuevo). Se descartó explícitamente con el desarrollador: mismo costo de red, pero esta opción evita
una consulta adicional justo en el momento crítico de guardar.

**Reutilizar `PROC_GET_TIPOS_CONTRATO` en vez de crear un procedure filtrado nuevo.**
Ya expone `CATEGORIA` y no requiere ningún cambio de esquema. El costo de traer todas las filas en
cada selección se acepta como razonable dado el tamaño esperado del catálogo de tipos de contrato
(ver Riesgos). Se declara como dependencia nueva del formulario (hoy no lo es) porque pasa a
invocarse desde JS además de usarse como DATASET embebido.

**Validación de guardado como función compartida.**
Se agrega `validarListaPrecioObligatoriaParcela()` en `FORM_SCRIPTS.js`, llamada al final de
`FORM_ONBEFOREINSERTRECORD.js` y `FORM_ONBEFOREUPDATERECORD.js` (después de las llamadas existentes
a `verificarControlesCombos()`): si el estado guardado indica categoría Parcela y `$("#select_lista").val()`
está vacío, muestra `BSAlert(...)` y devuelve `false` para cancelar el guardado; caso contrario no
interfiere con el resto de la validación existente.

## Risks / Trade-offs

- **Costo de red por selección**: cada cambio de `select_contrato` (y cada carga de un registro
  existente) dispara una consulta síncrona que trae todo `TIPOS_CONTRATOS`. → Mitigación: catálogo
  pequeño en la práctica; si en el futuro crece lo suficiente para ser un problema, es una mejora de
  performance separada (no bloquea este change).
- **Selección limpiada por el usuario**: si el usuario elige un tipo de contrato Parcela y luego
  limpia `select_contrato` (`clean()`), el estado guardado debe resetearse a "no Parcela" para no
  bloquear el guardado erróneamente. → Se cubre explícitamente en
  `actualizarCategoriaContratoSeleccionado` (rama de valor vacío/nulo).
- **Llamada síncrona bloquea la UI brevemente**: consistente con otras llamadas ya existentes en
  este mismo formulario (`asincrono: false` en `setearControles`), no es un patrón nuevo para esta
  ficha.
