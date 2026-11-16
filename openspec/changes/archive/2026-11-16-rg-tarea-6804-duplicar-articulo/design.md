## Context

Ver proposal.md (Why) y `specs/articulos/duplicar-articulo/spec.md` (requisitos). Estado relevado en
DESARROLLO (Firebird 3.0.11) el 2026-11-13:

- No existen `PROC_DUPLICAR_ARTICULOS`, `SIS_DUPLICAR_REGIS_TABLA_CHAR` ni
  `SIS_DUPLICAR_REGIS_PARAM_CHAR` (solo en Tepic). Existen `SIS_DUPLICAR_REGISTRO_TABLA/PARAM`, que
  concatenan los valores en el SQL sin comillas ni escape y usan otros procesos.
- De las 28 tablas satélite activas del SP de Tepic, falta `PROVEEDORES_ARTICULOS`.
- Clave primaria sin `COD_ARTICULO`: `DET_LISTAS_PRECIOS_ARTICULOS` (`COD_DET_LISTA_PRECIO_ARTICULO`,
  sin trigger BEFORE INSERT; generador `GEN_DET_LISTA_PRECIO_ART`), `NIVEL_IMPUTACION` y
  `ORDEN_IMPRESION` (triggers `CRE_*` que asignan la clave solo si viene NULL). Ninguna de las tres
  tiene constraints UNIQUE. `CONFIG_COMISIONES_TEPIC_UI_ART` (PK `COD_CONFIGURACION, ORDEN`) se salva
  porque su trigger BI siempre recalcula `ORDEN`.
- `ARTICULOS` tiene PK `COD_ARTICULO` VARCHAR(50), `DESCRIPCION` VARCHAR(100) NOT NULL, 169
  columnas, y triggers AFTER INSERT (`TR_ARTICULOS_INS`, `TR_ARTICULOS_INS_HIST`) que crean filas en
  `DET_ARTICULOS` e `HIST_MOVIMIENTOS_ARTICULOS`: no chocan con la copia porque esas tablas no están
  en la lista.
- Navegación del ABM (`api/cABMForm.js`): `$('#clave-abm')`, `$('#estado-abm')` y el submit de
  `#browser-abm`, con estados `ABMEstadoNavegando = "1"`, `ABMEstadoInsertando = "2"`,
  `ABMEstadoEditando = "3"`.

## Goals / Non-Goals

**Goals:**
- Un SP portable (cualquier base de cliente) que no dependa de helpers de Tepic.
- SQL dinámico sin concatenar valores de usuario.

**Non-Goals:**
- Reescribir o unificar `SIS_DUPLICAR_REGISTRO_*` / `SIS_DUPLICAR_REGIS_*_CHAR`.
- Cambiar la lista de tablas satélite de Tepic.
- Ocultar o cambiar el duplicar nativo.

## Decisions

### D1. SP público + privado propio, en lugar de portar los helpers `*_CHAR`
`PROC_DUPLICAR_ARTICULOS` (público: valida, orquesta, contrato `RESULTADO`/`MENSAJE_ERROR`) delega
cada copia en `PRV_DUPLICAR_ARTICULO_TABLA` (privado, 27 caracteres; señaliza error con excepción).
El privado arma la lista de columnas desde `RDB$RELATION_FIELDS` (sin columnas calculadas,
`RDB$COMPUTED_BLR IS NULL`) y ejecuta:

```sql
INSERT INTO <T> (COD_ARTICULO, <cols>) SELECT :NUEVO, <cols> FROM <T> WHERE COD_ARTICULO = :ORIG
```

con `EXECUTE STATEMENT (...) (NUEVO := ..., ORIG := ...)`: los valores van como parámetros, así una
comilla en la descripción o el código no rompe nada.

- *Alternativa descartada*: traer `SIS_DUPLICAR_REGIS_TABLA_CHAR`/`PARAM_CHAR`. Concatenan valores
  (problema de comillas), copian la PK siempre (`PEXCLUIR_PK = 0`) y fallan con tablas inexistentes.
  Arreglarlos para todos los casos es más trabajo y riesgo que un privado chico y específico.
- *Alternativa descartada*: reutilizar `SIS_DUPLICAR_REGISTRO_*` de DESARROLLO: mismos problemas, y
  modificarlos impacta a sus consumidores.

### D2. Parámetros del privado para los casos especiales
`PRV_DUPLICAR_ARTICULO_TABLA(P_TABLA, P_COD_ORIGEN, P_COD_NUEVO, P_CAMPO_CLAVE, P_EXPR_CLAVE,
P_DESCRIPCION, P_CAMPOS_NULOS)` RETURNS `(CANTIDAD)`:

- Si la tabla no existe en `RDB$RELATIONS` → `CANTIDAD = 0`, sin error (tablas propias de Tepic y
  `PROVEEDORES_ARTICULOS`).
- `P_CAMPO_CLAVE` / `P_EXPR_CLAVE`: columna de clave propia y expresión SQL fija (no viene del usuario)
  para el valor nuevo: `'NULL'` para `NIVEL_IMPUTACION` y `ORDEN_IMPRESION` (lo asigna su trigger
  `CRE_*`), `'GEN_ID(GEN_DET_LISTA_PRECIO_ART, 1)'` para `DET_LISTAS_PRECIOS_ARTICULOS`.
- `P_DESCRIPCION`: si viene, la columna `DESCRIPCION` toma el parámetro `:DESC` (solo `ARTICULOS`).
- `P_CAMPOS_NULOS`: lista `;` de columnas que se insertan en NULL (solo `ARTICULOS`:
  `FECHA_BAJA;CODIGO_BARRA;ULTIMA_COMPRA;ULTIMO_MOVIMIENTO`).

Los parámetros que son nombres o expresiones (tabla, columnas, expresión) los pasa solo el SP
público como literales fijos; nunca vienen del webservice.

### D3. Atomicidad con un bloque `WHEN ANY`
Después de validar, el público ejecuta todas las copias dentro de un `BEGIN ... WHEN ANY DO ... END`.
En Firebird, cuando un manejador atrapa la excepción, se deshacen los cambios del bloque (savepoint
implícito) antes de ejecutar el handler, que arma `RESULTADO = 0` y `MENSAJE_ERROR` (`SQLCODE`/
`GDSCODE` + nombre de la tabla en curso). No queda un artículo a medio crear.

### D4. SP ejecutable con `SUSPEND`, una fila de salida
Igual que el resto de los SPs llamados por `WebserviceJKMT.Ejecutar`, devuelve una fila
(`RESULTADO`, `MENSAJE_ERROR`, `COD_ARTICULO`, `CANTIDAD`) con `SUSPEND`. Se mantiene el nombre y los
parámetros de entrada de Tepic (`COD_ARTICULO_ORIG`, `COD_ARTICULO_NUEVO`, `PDESC_ARTICULO_NUEVO`) para
que el reemplazo en esa base sea directo. El webservice se registra con el mismo nombre (convención).

### D5. Formulario
- Fila superior: DIV `col-md-12` hijo directo del formulario, con `ORDEN` menor al primer DIV actual
  (`CONTROL_FORM_100012712`, orden 1), y dentro el BUTTON `BTN_DUPLICAR_ARTICULO` con `RESPONSIVE`
  `col-12 col-md-3 ml-auto` (alineado a la derecha solo con clases Bootstrap). Si el motor no respeta
  `ORDEN 0`, se usa `mover_control` para dejarlo primero.
- `MODAL_DUPLICAR` (tipo 33), con `txtDupCodigo` (INPUT TEXT, LONGITUD 50, `col-md-6`),
  `txtDupDescripcion` (INPUT TEXT, LONGITUD 100, `col-md-6`), `BTN_DUP_CANCELAR` y `BTN_DUP_ACEPTAR`.
  Los inputs no tienen `CAMPO` (no se graban con el ABM).
- En navegación (`"1"`) el ABM deja deshabilitados todos los controles del formulario, incluidos los
  de `MODAL_DUPLICAR`: los inputs (prueba manual del 2026-11-16) y también `BTN_DUP_ACEPTAR`/
  `BTN_DUP_CANCELAR` (segunda prueba del mismo día). `abrirModalDuplicar()` destraba todos los
  controles de la modal (`$("#MODAL_DUPLICAR").find("input, button")` con `prop("disabled", false)` y
  `prop("readonly", false)`) antes de abrirla, el mismo recurso que ya usa el formulario con
  `dar_baja_amort` y `COD_ARTICULO`.
  - *Alternativa descartada*: mostrar el botón en edición (`"3"`). El SP copia lo guardado en la base,
    no lo que hay en pantalla: los cambios sin guardar no se copiarían, y el submit al artículo nuevo
    los descartaría sin aviso. Además obligaría a apretar Modificar solo para duplicar.
- Lógica en `FORM_SCRIPTS` (funciones `actualizarBotonDuplicar`, `abrirModalDuplicar`,
  `aceptarDuplicar`); los eventos `click` solo llaman a esas funciones. `FORM_ONLOADRECORD` llama a
  `actualizarBotonDuplicar()` (visible solo con `ABMForm.estado == "1"`).
- Éxito: `$('#clave-abm').val(codNuevo); $('#estado-abm').val(ABMEstadoEditando);
  $('#browser-abm').submit();` (mismo mecanismo que `ABMForm.editar()`/`seleccionar()`).
- Validación de vacíos en JS solo para no llamar en vano; la validación real está en el SP (BD-01).

## Risks / Trade-offs

- [El formato de `#clave-abm` puede no ser solo el código si la definición de clave cambia] →
  verificar en la prueba que el submit abre el artículo nuevo; si no, usar el formato que deja
  `ABMForm.seleccionar()`.
- [Una tabla satélite de otra base con columnas o restricciones distintas puede hacer fallar la copia]
  → el error vuelve con el nombre de la tabla en `MENSAJE_ERROR` y no queda nada a medias.
- [Copia sin tope de largo de lista de columnas] → variables `VARCHAR(16000)`; `ARTICULOS` (la más
  ancha, 169 columnas) entra holgado.
- [En Tepic cambia la firma de salida de `PROC_DUPLICAR_ARTICULOS`] → sin consumidores conocidos ahí
  (`RDB$DEPENDENCIES` vacío). Si hubiera un webservice registrado con ese nombre en Tepic, se
  regenera al subir el formulario.
- [Se copian `ORDEN_IMPRESION`/`NIVEL_IMPUTACION` con clave nueva: si alguna lógica espera un único
  registro por artículo, seguirá viendo uno por artículo] → es el comportamiento buscado.

## Migration Plan

1. Aplicar los dos scripts de `db-scripts/articulos/pendientes/` en DESARROLLO (privado, luego
   público), con el ok del programador en `jkmate-apply`.
2. Estructura del formulario, webservice, eventos, compilar.
3. Rollback: `DROP PROCEDURE PROC_DUPLICAR_ARTICULOS; DROP PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA;`
   (en ese orden; están en el encabezado de cada script). Los controles se quitan con
   `eliminar_control`.
