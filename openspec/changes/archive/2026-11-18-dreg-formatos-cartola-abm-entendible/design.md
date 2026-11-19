# Design

## Context

- `PROC_IMPORT_CARTOLA` (DESARROLLO, versión D-6617) busca el detalle por
  `DET_FORMATOS_CARTOLAS_BANCOS.NUMERO_COLUMNA`. Lee `TIPO_DATO`, `CAMPO_REFERENCIA`,
  `CAMPO_REFERENCIA_NEGATIVO`, `FORMATO_FECHA`, los separadores, `USAR_VALOR_ABSOLUTO`,
  `VALOR_DEBE` y `VALOR_HABER`. Graba invirtiendo el idioma: la columna de destino `DEBE` (débito
  del banco) va a `CARTOLAS_BANCOS.HABER`, y si `TIPO_MOVIMIENTO = VALOR_HABER` la fila va a
  `HABER`. Este change **no lo toca**: solo hace que la pantalla describa esa semántica en el
  idioma del banco.
- `GRILLA_DETALLE` es un DATAGRID inline. Los controles de cada fila tienen id
  `<ID>_ROW_<i>` (`api/cFuncionesGrillas.js:638`). El `onSelectItem` de una columna recibe
  `(value, text, framepadre)`, con la fila en `framepadre.data.row`
  (`api/cFuncionesGrillas.js:643-664`). `cJKSelect.selectItem(valor, texto)` fija un combo y
  dispara su `onSelectItem` (`api/jkselect.js:243`).
- El combo `CAMPO_REFERENCIA` ya se llena desde `FORM_SCRIPTS` (`buscarCampoReferencia`, que cachea
  `PROC_LIST_CAMPOS_REF_CARTOLA`) para esquivar el tope de 12 opciones del buscador.

## Goals / Non-Goals

**Goals:**
- Que todas las reglas de configuración que hoy solo aparecen al importar se validen al guardar, en
  la base (BD-01).
- Que el usuario no tenga que elegir el tipo de dato ni entender columnas que no hacen nada.

**Non-Goals:**
- Cambiar `PROC_IMPORT_CARTOLA` o el esquema de `FORMATOS_CARTOLAS_BANCOS` /
  `DET_FORMATOS_CARTOLAS_BANCOS` (paso 2 y paso 4).
- Migrar o corregir formatos existentes. Los de prueba de DESARROLLO (5, 6, 7, 9, 10) van a fallar
  la validación la próxima vez que se guarden; es el comportamiento buscado.

## Decisions

### D1. El ABM habla el idioma del banco; la inversión queda dentro del SP de importación
Los rótulos y descripciones usan "débito/cargo del banco" y "crédito/abono del banco", que es lo que
el usuario ve en su archivo. `VALOR_HABER` se rotula "código de débito" porque es lo que hace el SP
hoy (las filas con ese código terminan como débito del banco).
*Alternativa descartada:* rotular en óptica de la empresa (ingreso/egreso). Obligaría a mapear la
columna "Débito" del archivo a un destino llamado de otra forma, que es la confusión que se quiere
eliminar en este paso.

### D2. `PROC_LIST_CAMPOS_REF_CARTOLA` es la única fuente de destinos, descripciones y tipos
Se agregan las salidas `DESCRIPCION VARCHAR(100)` y `TIPO_DATO VARCHAR(8)`, con el mismo dominio de
valores que `PROC_GET_DOMINIO('TIPO_DATO')`: `Fecha`, `Numérico`, `Entero`, `Caracter`. Las
filas se emiten en orden de uso: `FECHA`, `CONCEPTO`, `DEBE`, `HABER`, `COD_MOVIMIENTO_BANCO`,
`TIPO_MOVIMIENTO`, `SERIAL`, … El mismo SP alimenta tres cosas:
- el combo `CAMPO_REFERENCIA`, que pasa a usar `DESCRIPCION` como texto;
- el desplegable `CAMPO_REFERENCIA_NEGATIVO`, con un dataset que filtra
  `WHERE P.CAMPO_REFERENCIA IN ('DEBE', 'HABER')`;
- la validación de destinos de `PROC_VAL_FORMATO_CARTOLA`.
*Alternativa descartada:* listas fijas en JS. Viola CTRL-01 y BD-01 y duplica la lista.

### D3. Validación en un SP con el detalle en un BLOB
`PROC_VAL_FORMATO_CARTOLA(P_COD_BANCO INTEGER, P_CARACTER_SEPARADOR VARCHAR(1), P_DETALLE BLOB SUB_TYPE TEXT)`
devuelve `RESULTADO SMALLINT` y `MENSAJE_ERROR VARCHAR(500)`, según firebird-conventions.
- **Formato de `P_DETALLE`:** una línea por fila (`LF`), con campos separados por `|` en este orden:
  `NUMERO_COLUMNA|CAMPO_REFERENCIA|CAMPO_REFERENCIA_NEGATIVO|SEPARADOR_FECHA|SEPARADOR_DECIMAL|VALOR_DEBE|VALOR_HABER`.
  `|` no es un valor válido de ningún separador de este formato.
- **Recorrido:** el SP recorre con `SPLIT_STRING3` (líneas) y `SPLIT_STRING_DELIMITADOR` (campos,
  que conserva las partes vacías). Las repeticiones las detecta acumulando cadenas `|4|5|` y
  buscando con `POSITION`.
- **Errores:** junta todos los mensajes, separados por `LF` y con "Fila n: …"; se trunca a 500
  caracteres terminando en "…".
- Sin `WHEN ANY`: es de solo lectura, así que no hay cambios que deshacer.

Del lado JS, `validarFormatoCartola()` (en `FORM_SCRIPTS`) se llama desde los dos `ONBEFORE*`:
1. Si hay una fila en edición, la guarda primero con `FuncionesGrillas.guardarFilaGrilla`.
2. Arma el BLOB en una sola llamada (sin loop de webservice).
3. Ejecuta `WebserviceJKMT.Ejecutar(..., false)` en modo **síncrono**, para que el `onBefore*` pueda
   devolver `false`.
4. Muestra `MENSAJE_ERROR` con `BSAlert`, reemplazando los saltos por `<br>`.
5. Ante un `callbackError` también cancela y avisa.

En los combos de la grilla, el valor de la fila puede venir como `"valor;texto"`
(`FuncionesGrillas.setValorControl`); el JS toma lo anterior al `;`.
*Alternativas descartadas:*
- Validar solo en JS: viola BD-01.
- Constraint `UNIQUE (COD_FORMATO_CARTOLA_BANCO, NUMERO_COLUMNA)`: el formato 5 de DESARROLLO tiene
  duplicados y la creación fallaría; además el error llegaría como excepción cruda.

### D4. `TIPO_DATO` sigue visible pero se completa solo
El nuevo `CAMPO_REFERENCIA_ONSELECTITEM` busca el destino en el caché de `FORM_SCRIPTS` y ejecuta
`JKSelectInstances["TIPO_DE_DATO_ROW_" + framepadre.data.row].selectItem(tipo, tipo)`. Eso dispara
`TIPO_DE_DATO_ONSELECTITEM`, que habilita o deshabilita los campos de la misma fila.
*Alternativa descartada:* ocultar `TIPO_DATO`. Una columna oculta podría no tener instancia de
combo en la fila; además, ver el tipo ayuda a entender por qué se pide el separador.

### D5. `TIPO_DE_DATO_ONSELECTITEM` reescrito sobre la fila del evento
Usa `framepadre.data.row` y los ids `SEPARADOR_DECIMAL_ROW_<i>`, `SEPARADOR_MILES_ROW_<i>`,
`USA_VALOR_ABSOLUTO_ROW_<i>`, `SEPARADOR_FECHA_ROW_<i>` y `FORMATO_FECHA_ROW_<i>`. Declara la fila
fuera del `if`, de modo que el caso sin tipo también tenga `i`. Habilita o deshabilita según el
tipo: Fecha → solo campos de fecha; Numérico → separadores numéricos y valor absoluto; Entero → sin
decimal ni fecha. Los literales comparados (`'Numérico'`) quedan en ISO-8859-1, igual que el dominio.

### D6. `FORMATO_FECHA` desde un SP con ejemplo
El nuevo `PROC_LIST_FMT_FECHA_CARTOLA` (27 caracteres) devuelve `CODIGO VARCHAR(3)` y
`DESCRIPCION VARCHAR(40)`, por ejemplo `'DMA'` → `'DMA · día/mes/año (05/01/2026)'`. Reemplaza el
dataset `UNION ... FROM RDB$DATABASE`, que viola CTRL-01, y respeta el `CHECK` de la columna.

### D7. Cabecera y grilla con tools de estructura, sin tocar el esquema
- Títulos y `REQUERIDO` con `modificar_control`.
- Columnas con `modificar_columna_grilla`:
  - `OCULTA = 1` en las 4 sin efecto;
  - `ORDEN` con título "Fila", editable como antes;
  - `CAMPO_REFERENCIA_NEGATIVO` a `COD_TIPO_CONTROL` 17 con su `DATASET`;
  - `CAMPO_DESC_DATASET` del combo de destinos a `DESCRIPCION`.
- La ayuda va en un HTMLBOX nuevo, ubicado con `mover_control` entre la cabecera y la grilla. Es solo
  texto, sin estilos en línea de ancho.

## Risks / Trade-offs

- **[Riesgo]** `FuncionesGrillas.guardarFilaGrilla` o el formato `"valor;texto"` de los combos no
  se comportan como se supone. → **Mitigación:** la task de eventos incluye verificar en pantalla,
  con un formato de prueba, que el BLOB llega bien (filas en edición y combos).
- **[Riesgo]** Llamada síncrona en el `onBefore*`: bloquea la pantalla mientras valida. →
  **Mitigación:** el SP no toca tablas; es una validación de pocos milisegundos.
- **[Trade-off]** Quitar destinos de la lista no limpia los formatos que ya los usan. → Lo señala la
  validación al guardar; la migración, si hace falta, va en el paso 4.
- **[Riesgo]** F-08 sigue vigente hasta el paso 2: el SP de importación lee `VALOR_DEBE` y
  `VALOR_HABER` de la última columna procesada. La validación exige los códigos en la fila
  `TIPO_MOVIMIENTO`, pero hasta el paso 2 el formato solo funciona si se repiten en todas las filas.
  → **Mitigación:** la ayuda lo dice explícitamente hasta que el paso 2 lo corrija.
- **[Riesgo]** Formatos de FUTURO64 (columna en `ORDEN`) abiertos con este ABM. → Fuera de
  alcance; este change se despliega solo en DESARROLLO.

## Migration Plan

1. Aplicar en DESARROLLO, con confirmación, el respaldo y los 3 scripts de
   `db-scripts/formatos_cartolas_bancos/pendientes/`.
2. Crear el webservice de `PROC_VAL_FORMATO_CARTOLA` linkeado al formulario.
3. Cambios de estructura y eventos, compilar y verificar.
4. **Rollback:**
   - `PROC_LIST_CAMPOS_REF_CARTOLA`: re-aplicar el respaldo.
   - SP nuevos: `DROP PROCEDURE` (en el encabezado de cada script).
   - Formulario: revertir rótulos y propiedades con las mismas tools, y los eventos con la versión
     anterior de cada `.js`.
