## Context

Ver proposal.md (Why). Estado actual del formulario `1000810208-mayordecuentasfondos`:

- `getdts()` (`FORM_SCRIPTS.js`) arma los parámetros de Previsualizar, Reporte y Excel. Cada filtro
  tildado pasa por `cargarDtsFiltros(grilla, claveArt)`, que junta los códigos de las filas marcadas,
  llama a `PROC_LLENAR_TABLA_TEMP_FILTRO` (o a `PROC_LLENAR_TABLA_TEMP_FIL_ART` si `claveArt`) y
  devuelve el `FILTRO` generado.
- En multiselección, `FuncionesGrillas.seleccionado(id)` devuelve un array con el `_valores` de cada
  fila marcada (`cFuncionesGrillas.js:1264`). `_valores` es el valor de la(s) columna(s)
  `CLAVE_PRIMARIA` unido con `;`, o el índice de la fila si la grilla no tiene clave
  (`cFuncionesGrillas.js:169-188`).
- `cargarDtsFiltros` compara ese array con el índice (`seleccionados.includes(i.toString())`). Por eso
  funciona en `grid_cuenta` y `grid_agrupacion` (sin clave) y falla en `grid_talonarios`,
  `grid_tipo_comprobante` y `grid_usuario` (con clave).
- `grid_tipo` tiene solo la columna `CADENA`, aunque `WS_GET_TIPOS_CUENTAS_FONDOS` devuelve
  `COD_DOMINIO, CADENA`. `PROC_ARMAR_FILTRO_CUENTAS_FOND` espera en `TABLA_TEMPORAL_FILTRO` los
  `COD_DOMINIO` del filtro `FILTRO_TIPO_CUENTA`.
- Los parámetros registrados son `COD_EMPRESA` en el webservice `PROC_LIST_MAYOR_FONDOS_JK3`
  (111741210) y `COD_EMPRESA_ENTRADA` en `PROC_GET_EMPRESA_REPORT` (111121067).

## Goals / Non-Goals

**Goals:**
- Arreglar todo desde el formulario (JS, una columna y la baja de un control), sin tocar procedures
  compartidos.

**Non-Goals:**
- Cambiar `PROC_LIST_MAYOR_FONDOS_JK3`, `PROC_ARMAR_FILTRO_CUENTAS_FOND` o el diseño Stimulsoft de
  `reporteMayorDeCuentas`.
- Cambiar los `alert` de funciones que este change no toca.
- Formatear números dentro del diseño Stimulsoft del reporte o en el Excel exportado.

## Decisions

1. **Identificar las filas por `_valores`, no por índice.** En `cargarDtsFiltros`, filtrar
   `data.filas` con `seleccionados.includes(String(item._valores))`. Sirve para los dos casos: sin
   clave, `_valores` es el índice (igual que hoy); con clave, es el código. Se lee el código de la
   columna de `campo` de cada fila, como ahora.
   - Alternativa descartada: usar `FuncionesGrillas.seleccionadoDatos` u otra API para obtener las
     filas. Es más cambio y no está confirmado que exista igual en todas las versiones de la API.
   - Alternativa descartada: sacar la marca `CLAVE_PRIMARIA` a las columnas. Cambia la estructura sin
     necesidad, y la clave tiene sentido en esas grillas.
2. **Tipo de cuenta por `COD_DOMINIO`.** Agregar a `grid_tipo` la columna `COD_DOMINIO`, oculta, con
   `agregar_columna_grilla`. En `cargarDtsFiltros`, el campo de `grid_tipo` pasa a ser `COD_DOMINIO`
   y la llamada a `cargarDtsFiltros('grid_tipo', ...)` deja de pedir `PROC_LLENAR_TABLA_TEMP_FIL_ART`
   (`claveArt` = `false`).
   - Alternativa descartada: cambiar `PROC_ARMAR_FILTRO_CUENTAS_FOND` para que lea `CADENA` de
     `TABLA_TEMPORAL_FILTRO_ART`. Es un SP compartido, con impacto en otros listados de fondos.
3. **Empresa en los dos nombres.** `getdts` agrega `parametros.COD_EMPRESA` con el mismo valor que
   `COD_EMPRESA_ENTRADA`. Cada nombre está registrado en su webservice, así que no se mandan
   parámetros no definidos. `COD_EMPRESA_ENTRADA` se mantiene para el encabezado del reporte.
4. **Quitar Por módulo.** Eliminar el control `100081774` con `eliminar_control`. Su evento
   `CHK_POR_MODULO_CLICK` queda huérfano en la base (no hay tool para borrar eventos). Al no estar el
   control, no se dispara.
5. **Arreglo de `CHK_POR_TIPO_CLICK`.** En la rama de destildar, cambiar
   `FuncionesGrillas.limpiarGrilla("grid_agrupacion")` por `"grid_tipo"`. La línea vieja se comenta
   con fecha, según la convención de no borrar código.
6. **Formato de números por clase** (EVT-01, GRID-02, CTRL-02).
   - Con `modificar_columna_grilla`, poner `CLASE` = `jk_Numero` en las columnas
     `CONTROL_GRID_100081778_7/8/9`.
   - Con `modificar_control`, poner `CLASE` = `jk_Moneda` en los totales `DEBE` (111123233), `HABER`
     (111123232) y `SALDO` (111123234).
   - En `GRID_CUENTAS_DETALLE_ONPINTARCELDA`, comentar las ramas que devuelven
     `<th><div ...>formatearNumeroinicio(valor)</div></th>`. Las celdas vacías de Debe, Haber y Saldo
     devuelven `0`, y la rama de `FECHA` queda igual, porque es una fecha y no un número. Termina con
     `return valor;`.
   - En `calculartotales`, escribir `total_debe.toFixed(2)`, `total_haber.toFixed(2)` y `saldo` (ya
     con `toFixed(2)`) en lugar de `formatearNumeroinicio(...)`.
   - Hay que revisar si los totales, de tipo 6, aceptan `CLASE`: si la tool lo rechaza o la clase no
     se aplica a ese tipo, se para y se le consulta al desarrollador.
   - Alternativa descartada: dejar el formato por código. Queda fijo a una configuración regional y
     va contra EVT-01.

## Risks / Trade-offs

- [Al mandar `COD_EMPRESA`, el SP excluye los `TIPOS_COMPROBANTES` con `COD_EMPRESA` nulo
  (`COALESCE(T.COD_EMPRESA, -1) = COALESCE(:COD_EMPRESA, ...)`).] → Es el comportamiento que diseñó
  el SP. En trelew-test los 22 tipos son de la empresa 1 (la única), así que no se pierde nada. En
  DESARROLLO hay 2 tipos con empresa nula, que van a dejar de verse al filtrar por empresa: se revisa
  en la verificación.
- [Otros formularios pueden comparar `seleccionado()` contra el índice de la misma manera.] → Fuera
  de alcance; si aparece el mismo patrón, se señala.
- [Al sacar el `<th>` en negrita alineado a la derecha, cambia el aspecto de las columnas de
  importes.] → La alineación numérica la da `jk_Numero`. Si se pierde la negrita y molesta, se
  resuelve con una clase CSS, nunca con estilos en línea.
- [El reporte puede tener un defecto propio, de diseño o de runtime.] → La task de verificación de
  impresión lo detecta. Si pasa, se abre un ajuste aparte.

## Migration Plan

Es un cambio de formulario: se publica al compilar. No hay datos que migrar. Si hay que volver atrás,
el JS anterior queda en `PROCESOS_SISTEMAS_EVENTOS` (cada edición es una versión nueva). La columna
`COD_DOMINIO` se puede eliminar con `eliminar_columna_grilla`, y el checkbox se puede recrear con
`crear_control`.
