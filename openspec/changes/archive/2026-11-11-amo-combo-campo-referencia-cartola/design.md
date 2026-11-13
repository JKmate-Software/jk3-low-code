## Context

El motivo está en proposal.md (Why). Estado de la columna antes del change, según `form.json` de `100841252-formatos_cartolas_bancos`:

- `GRILLA_DETALLE` (COD_PROCESO_SISTEMA_CONTROL 100845807) es un DATAGRID (19) con `TABLA_ASOCIADA: DET_FORMATOS_CARTOLAS_BANCOS`.
- La columna `CAMPO_REFERENCIA` (ID `CAMPO_REFERENCIA`, ORDEN 9, POSICION 9) era un INPUT TEXT (1), con `LONGITUD` 100, `RESPONSIVE` `col-md-12`, `REQUERIDO` 0, `EDITABLE` 1 y `GRABAR` 1. No tenía `DATASET` ni eventos.
- En la misma grilla, `TIPO_DATO` (ID `TIPO_DE_DATO`) y `FORMATO_FECHA` ya son SELECT AJAX (17) con `DATASET` en SQL plano, `CAMPO_CLAVE_DATASET` igual a `CAMPO_DESC_DATASET`, `CAMPO_FILTRO` `A` y `RESPONSIVE` `col-md-12 columna`. La clase `columna` (ancho de 250px) está definida en el HTMLBOX `CONTROL_FORM_100845847`.
- `PROC_IMPORT_CARTOLA` lee `D.CAMPO_REFERENCIA` (`VARCHAR(30)`) según `NUMERO_COLUMNA`, ignora la columna si es `NULL` y compara contra 35 literales.
- En una columna de grilla, el SELECT AJAX pide sus opciones a `/abm/getResultadosControlGrillaBuscador?COD_PROCESO_SISTEMA_CONTROL=100845807&ORDEN=9&filtro=<texto>`, que devuelve `[{id, text}]` con **un máximo de 12 filas**. Se reprodujo con Playwright en DESARROLLO el 2026-11-04. El tope no cambia con `LONGITUD`: se probó con 0 y con 100, aunque el esquema de propiedades la describe como "máximo de opciones" en un SELECT. No hay otra propiedad documentada que lo controle.
- Antes de buscar, el combo (`jkselect.js`, método `search()`) llama al evento de columna `onSearch` (tipo 25, admitido para el tipo de control 17) a través de `window[ID + "_ONSEARCH"](selectajax)`. Después pide al servidor solo si `selectajax.ajaxurl` no está vacío. `selectajax.succesSearch(array)` dibuja la lista, que ya tiene scroll (`max-height:250px; overflow:auto`).

## Goals / Non-Goals

**Goals:**
- Que la lista de valores válidos salga de la base y tenga los mismos literales que compara `PROC_IMPORT_CARTOLA`.
- Que el combo muestre los 35 valores en una lista con scroll, sin tener que escribir.

**Non-Goals:**
- Sincronizar automáticamente la lista con `PROC_IMPORT_CARTOLA`, por ejemplo derivándola de su código o de una tabla que también lea la importación. Eso implicaría modificar `PROC_IMPORT_CARTOLA`, que queda fuera de alcance.
- Validar en el servidor (con un trigger o un SP) el valor grabado: el formulario graba directo a la tabla por el ABM.
- Cambiar el tope de 12 de la plataforma.

## Decisions

### D1. SELECT AJAX con `DATASET` y las opciones cargadas por un webservice en `onSearch`
La columna es SELECT AJAX (17) con `DATASET = SELECT P.CAMPO_REFERENCIA FROM PROC_LIST_CAMPOS_REF_CARTOLA P`, igual que los otros combos de la grilla. Eso resuelve el ABM: grabar la clave y mostrar el valor ya grabado. Para no depender del tope de 12, el evento `onSearch` de la columna reemplaza la búsqueda del servidor:
- Vacía `selectajax.ajaxurl`, así `search()` ya no pide las 12 al servidor.
- La primera vez trae la lista completa con `WebserviceJKMT.Ejecutar("PROC_LIST_CAMPOS_REF_CARTOLA", {})` y la guarda en una variable del formulario.
- Filtra por lo que se escribió (si no hay texto, muestra todo) y la entrega a `selectajax.succesSearch()` en el mismo formato que usa el servidor, `[{id, text}]`.

Las funciones van en el evento de formulario `SCRIPTS` (1030) y el evento `onSearch` solo las llama (convención de `jk3-javascript-conventions`).
- **Historial:** primero se eligió `DATASET` solo, sin webservice ni JS (CTRL-01). Al implementar apareció el tope de 12. Se consideró reordenar el SP para dejar arriba los campos más usados, pero el desarrollador prefirió no tocar la base y ver los 35 con scroll (2026-11-04). Así se vuelve a lo que pedía la tarea (webservice linkeado y carga por JS), pero manteniendo el `DATASET` para la parte de ABM.
- **Alternativas descartadas:** reordenar el SP y dejar el resto accesible escribiendo, porque obligaba a escribir para más de la mitad de los campos. Sacar el `DATASET` y llenar el combo solo por JS, porque habría que reimplementar mostrar el valor grabado al editar.

### D2. Nombre `PROC_LIST_CAMPOS_REF_CARTOLA` (SP y webservice)
La tarea sugería `LIST_CAMPOS_REF_CARTOLA`, pero en `firebird-conventions` un listado lleva el prefijo `PROC_LIST_` (28 caracteres, dentro del límite de 31). El webservice lleva el mismo nombre que el SP (`jk3-javascript-conventions`).

### D3. SP de listado sin contrato `RESULTADO`/`MENSAJE_ERROR`
Es un SP seleccionable que solo devuelve la lista, como `PROC_GET_DOMINIO` y `PROC_GET_BANCOS` (que usa este mismo formulario). No recibe parámetros, no valida nada y no puede fallar por datos.

### D4. Lista fija dentro del SP (no en `DOMINIOS`)
Devuelve una sola columna, `CAMPO_REFERENCIA VARCHAR(30)`, con un `SUSPEND` por valor, en el orden en que los compara `PROC_IMPORT_CARTOLA`. Es a la vez la clave y el texto del combo.
- **Alternativa descartada:** un dominio en `DOMINIOS` con `PROC_GET_DOMINIO('...')`. Requiere un `INSERT` de 35 filas, la lista quedaría editable por cualquiera con acceso a dominios, y como `CADENA` es `VARCHAR(50)` admitiría valores que no entran en el campo. Además, la tarea pide un SP.
- **Sin `DESCRIPCION`:** lo que se ve es exactamente lo que se graba y lo que compara la importación.

### D5. Propiedades de la columna
Se hizo con `modificar_columna_grilla` (formId 100841252, idGrilla 100845807, ordenColumna 9), pasando juntas las cuatro propiedades de dataset, porque las que no se pasan quedan en `NULL` (ver la memoria del proyecto sobre `modificar_columna_grilla`):

| Propiedad | Antes | Después |
|---|---|---|
| `COD_TIPO_CONTROL` | 1 | 17 |
| `DATASET` | — | `SELECT P.CAMPO_REFERENCIA FROM PROC_LIST_CAMPOS_REF_CARTOLA P` |
| `CAMPO_CLAVE_DATASET` | — | `CAMPO_REFERENCIA` |
| `CAMPO_DESC_DATASET` | — | `CAMPO_REFERENCIA` |
| `CAMPO_FILTRO` | — | `A` (igual que `TIPO_DATO`/`FORMATO_FECHA`) |
| `RESPONSIVE` | `col-md-12` | `col-md-12 columna` (igual que los otros desplegables) |
| `LONGITUD` | 100 | 100 (se pasó a 0 y se volvió a 100; no cambia el tope de 12) |

Se mantienen `ID` (`CAMPO_REFERENCIA`), `CAMPO`, `TITULO`, `REQUERIDO` 0, `EDITABLE` 1, `GRABAR` 1, `ORDEN` y `POSICION`. El `<select>` compilado sale con la clase `form-control col-md-3`, que no viene de ninguna propiedad. `jkselect.js` no la copia al combo visible, y la verificación manual 5.1 confirmó que se ve igual que `TIPO_DATO`.

### D6. Webservice y eventos
- **Webservice:** `crear_webservice_desde_procedure("PROC_LIST_CAMPOS_REF_CARTOLA")`, linkeado a 100841252, sin parámetros (código 111741977). Queda declarado en `dependencias/dependencias.json`. La generación automática armó el SSQL `SELECT * FROM PROC_LIST_CAMPOS_REF_CARTOLA()`, que Firebird rechaza en un SP sin parámetros (`Token unknown ... )`). Se corrigió con `modificar_webservice` a `SELECT * FROM PROC_LIST_CAMPOS_REF_CARTOLA`.
- **`SCRIPTS` (1030, evento nuevo):** declara `camposReferenciaCartola` (la lista en memoria) y las funciones `buscarCampoReferencia(selectAjax)` y `mostrarCamposReferencia(selectAjax)`.
- **`onSearch` (25) de la columna `CAMPO_REFERENCIA` (evento nuevo):** `buscarCampoReferencia(selectajax);`.
- Si el webservice falla, avisa con `BSAlert` y el combo no muestra opciones. Una búsqueda posterior lo vuelve a intentar.

## Risks / Trade-offs

- **[El `onSearch` depende de detalles internos de `jkselect.js`]** Usa `ajaxurl`, `succesSearch` y `searchControl`. Si la plataforma cambia el componente, el combo podría volver a pedir al servidor (12 opciones) o no mostrar nada. → Está todo en dos funciones de `SCRIPTS`. Playwright cubre la apertura del formulario, y la prueba 3.1 verifica las 35.
- **[Autocompletado de Chrome sobre el combo]** Al escribir, Chrome puede ofrecer un valor que se tipeó antes en ese campo. Si se elige esa sugerencia, el texto aparece (en celeste) pero el combo no lo registra, y la fila se graba vacía. → Con la lista completa con scroll ya no hace falta escribir. Si se escribe, hay que hacer clic en la opción del combo, que queda en gris.
- **[Botones de la grilla ocultos durante la edición de una fila]** En `GRILLA_DETALLE`, mientras hay una fila en edición, los botones de `fila-navegando-100845807` y `fila-editando-100845807` (Agregar, Guardar y Cancelar fila) quedan ocultos. La fila se confirma al guardar el registro, después del aviso "Hay grillas en edición". La grilla ya funcionaba así y queda fuera de este change.
- **[La lista queda duplicada respecto de `PROC_IMPORT_CARTOLA`]** Si alguien agrega un campo en la importación y no en el SP, ese campo no se podrá elegir. → La descripción del SP indica que hay que mantenerlos alineados. Unificarlos implica tocar `PROC_IMPORT_CARTOLA`, que queda fuera de alcance.
- **[Filas grabadas con valores inválidos (`AS`, `prueba`)]** Al editarlas, el combo aparece vacío. Si se guardan, el valor puede quedar en `NULL`. Hoy esos valores ya se descartan en la importación. → Corregir esos datos está fuera de alcance.
- **[`DEBE`/`HABER` cruzados en `PROC_IMPORT_CARTOLA`]** Al probar la importación puede parecer un error de este change. → Se aclara en proposal.md y en la task de prueba. No se corrige acá.

## Migration Plan

1. El SP `PROC_LIST_CAMPOS_REF_CARTOLA` se aplicó en DESARROLLO el 2026-11-04 (`aplicados/20261104-PROC_LIST_CAMPOS_REF_CARTOLA.sql`).
2. La columna ya está modificada y compilada.
3. Falta crear el webservice, linkearlo, crear los eventos `SCRIPTS` y `onSearch`, y compilar.
4. **Rollback:** no existe una tool para borrar eventos. Se vacía el cuerpo del `onSearch` (escribiendo el `.js` sin la llamada), así el combo vuelve a la búsqueda del servidor. Para volver a texto libre, `modificar_columna_grilla` con los valores de "Antes" de D5 y compilar. Por último, `DROP PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA` y quitar el link del webservice.
