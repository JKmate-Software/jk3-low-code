## Context

Todo el comportamiento vive en `eventos/1002011568-FORM_SCRIPTS.js` (evento `SCRIPT` del formulario):

- `inicializarGrillaProcesos` arma la columna `AUTORIZACION` de `GRILLA_PROCESOS` con
  `<input type='checkbox' id='id-checkbox-<i>'>`, donde `i` es el índice de la fila tal como se llenó la grilla.
- `ActualizarGrillas` (evento `ACTUALIZAR_CLICK`) trae el dataset de `listUsuariosProcesosFormAsigProcUsua`
  (`COD_PROCESO`, `COD_SUCURSAL`, `COD_USUARIO`, `AUTORIZA`), una fila por estación, y llama a
  `SeleccionarItemsEnGrilla` para cada grilla; para `GRILLA_PROCESOS` lo llama dos veces (por `COD_PROCESO` y por
  `AUTORIZA`).
- `SeleccionarItemsEnGrilla('GRILLA_PROCESOS', ...)` recorre fila por fila: `FuncionesGrillas.seleccionar` del proceso
  y, si `AUTORIZA == 1`, tilda `#id-checkbox-<index>`. Un mismo proceso se re-selecciona una vez por estación; si
  `seleccionar` redibuja la fila, el tilde puesto antes se pierde (no verificable sin el código de `FuncionesGrillas`).
- `GUARDAR_CLICK` usa `obtenerDatosSelsGrilla('GRILLA_PROCESOS', true)` para saber qué procesos llevan "Autoriza";
  esa función lee `#id-checkbox-<i>` con `i` = posición dentro de `FuncionesGrillas.seleccionado(...)`, no el índice
  de fila (`sels[i]`).

`GRILLA_PROCESOS` es un DataTable de 10 filas por página con renderizado diferido (DESARROLLO: 13 filas, 2 páginas;
las filas de la página 2 no existen en el DOM hasta mostrarse). Las filas que oculta el buscador también salen del
documento. Por eso `$("#id-checkbox-N")` no encuentra esos checks ni para tildarlos al consultar ni para leerlos al
guardar (confirmado en plenitud-test con HPOSADA: procesos 29, 30, 32 y 33 en la página 2, sin tildar estando en 1).

Existe además `eventos/1002011568-100201459-3-FORM_SCRIPTS.js` (script del control `GRILLA_PROCESOS`) que redefine
`inicializarGrillas`/`inicializarGrillaProcesos` sin la columna de checkbox. En producción la columna se ve, por lo que
hoy gana la definición del `FORM_SCRIPTS` del formulario; se confirma en la prueba.

## Goals / Non-Goals

**Goals:**
- Que el valor grabado y el mostrado de "Autoriza" correspondan al proceso correcto (ver specs).
- Que el caso mixto por sucursal sea visible antes de guardar.

**Non-Goals:**
- Cambiar el modelo a un check por proceso + sucursal.
- Cambiar el guardado (borrado por filtros de los combos + regrabado del producto cartesiano).
- Tocar el script del control `GRILLA_PROCESOS`, salvo que la prueba muestre que su definición pisa a la del
  formulario.

## Decisions

1. **Índice de fila en `obtenerDatosSelsGrilla`**: leer `#id-checkbox-<sels[i]>`, el mismo índice que ya se usa para
   `data[sels[i]]`. Alternativa descartada: leer el check desde los datos de la fila (la columna guarda HTML, no el
   estado del input).
2. **Selección en dos pasadas para `GRILLA_PROCESOS`**: primero agrupar el dataset por `COD_PROCESO` acumulando si
   todas las filas tienen `AUTORIZA == 1`; luego, por cada proceso, `FuncionesGrillas.seleccionar` una sola vez; al
   final, tildar los checks que correspondan. Tildar después de todas las selecciones evita depender de si
   `seleccionar` redibuja la fila. `ActualizarGrillas` llama a `SeleccionarItemsEnGrilla('GRILLA_PROCESOS', ...)` una
   sola vez (se comenta el segundo llamado por `AUTORIZA`).
3. **Criterio "todas las sucursales"** (confirmado por el desarrollador): coincide con lo que se grabaría al guardar
   con esa consulta, porque el check se aplica a todas las sucursales seleccionadas. Alternativa descartada: "alguna
   sucursal", que mostraría tildado algo que al guardar se extendería a sucursales que hoy están en 0.
4. **Aviso armado en una función aparte** (`armarAvisoAutorizaMixto(dataSet)`, llamada al final de
   `ActualizarGrillas`): agrupa por `COD_USUARIO` + `COD_PROCESO`; un grupo es mixto si tiene filas con `AUTORIZA == 1`
   y con `0`. Nombres desde `FuncionesGrillas.data(...).filas` de `GRILLA_USUARIOS` (`ALIAS`), `GRILLA_PROCESOS`
   (`NOMBRE`) y `GRILLA_SUCURSALES` (`NOMBRE`); si no se encuentra el nombre, se usa el código. Línea con plantilla
   `[MARCADOR]` + `.replace()` (convención JS); más de 5 sucursales marcadas → solo la cantidad. Un único `BSAlert`
   con las líneas separadas por `<br>`.
5. **Código reemplazado**: se comenta con fecha (no se borra), según `jk3-javascript-conventions`. Variables con
   `let`, DOM con jQuery, líneas ≤ 120 caracteres.
6. **Estado de "Autoriza" en memoria** (elegido por el desarrollador, manteniendo el paginado): un mapa
   `COD_PROCESO → marcado` en `FORM_SCRIPTS` es la fuente de verdad del check.
   - Un evento `change` delegado sobre los checks cuyo id cumple `^id-checkbox-\d+$` (no toca los de usuarios ni
     sucursales) traduce el índice de fila a `COD_PROCESO` con `FuncionesGrillas.data('GRILLA_PROCESOS').filas` y
     actualiza el mapa.
   - `SeleccionarItemsEnGrilla('GRILLA_PROCESOS', ...)` vacía el mapa, lo carga con el criterio "todas" (decisión 3) y
     lo aplica a las filas visibles.
   - Un manejador del evento `draw` de la tabla de `GRILLA_PROCESOS` vuelve a aplicar el mapa a los checks visibles en
     cada cambio de página o filtro. Se engancha después de cada `llenarGrilla` de procesos, con namespace
     (`draw.autoriza`, `off` antes de `on`) para no duplicarlo.
   - `obtenerDatosSelsGrilla(idGrilla, true)` toma los procesos seleccionados cuyo valor en el mapa es `true`; deja de
     leer el DOM (reemplaza la lectura por `sels[i]` de la decisión 1).
   - `limpiarFormulario` vacía el mapa.
   Alternativa descartada: mostrar todas las filas en una página (`page.len(-1)`), más simple pero el desarrollador
   prefiere mantener el paginado.
7. **Indicador de carga al guardar**: control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38) con `ID` `spinner` en la
   raíz del formulario (`col-md-12`, último orden), creado con `crear_control`; el JS lo muestra con
   `$("#spinner").show()` y lo oculta con `$("#spinner").hide()` (patrón del proyecto: reactivacion_masiva_ss,
   crm_cotizaciones, ingreso_asientos, refinanciaciones). El guardado llama a los webservices en modo sincrónico, así
   que el navegador no dibuja el spinner si se graba enseguida: el código de grabación pasa de `GUARDAR_CLICK` a
   `guardarAsignaciones(...)` en `FORM_SCRIPTS`; el evento valida, muestra `#spinner` y ejecuta la función con
   `setTimeout(..., 50)`, que lo oculta en un `finally` antes de los mensajes finales.
   Alternativas descartadas: `showLoading()`/`hideLoading()` de la plataforma (primera versión, reemplazada a pedido
   del desarrollador) y pasar los webservices a asincrónicos (cambio mayor y altera el orden borrado → inserción).

## Risks / Trade-offs

- [El script del control `GRILLA_PROCESOS` podría ganar en algún escenario y dejar la grilla sin checks] → se verifica
  en la prueba que la columna "Autoriza" exista y los ids `id-checkbox-<i>` coincidan con las filas.
- [Si la grilla se ordena o filtra con el buscador, el índice `i` del id podría no coincidir con la fila visible] →
  `FuncionesGrillas.seleccionado`/`data` trabajan sobre el índice de datos, igual que el id; se prueba con el buscador
  activo.
- [Si `FuncionesGrillas` recrea la tabla al llenarla, se pierde el manejador `draw`] → se engancha después de cada
  `llenarGrilla` de procesos y se prueba cambiando de página después de una consulta y de un "sin datos".
- [Al diferir el guardado con `setTimeout`, `GUARDAR_CLICK` termina antes de grabar] → el evento ya devolvía `false`
  y no hay nada que dependa de su retorno; los mensajes y `limpiarFormulario` pasan a la función diferida.
- [El usuario tilda "Autoriza" en un proceso no seleccionado] → el mapa lo guarda, pero al guardar solo cuentan los
  procesos seleccionados, igual que antes.
- [Con el criterio "todas", un guardado sin filtrar por sucursal sigue pisando la marca de un caso mixto] → lo mitiga
  el aviso; el rediseño queda fuera de alcance.

## Migration Plan

Solo JS: editar el evento, compilar y probar en DESARROLLO; enviar el formulario a la central. Rollback: restaurar la
versión anterior del `.js` (queda comentada en el mismo evento). Pase a Plenitud con el siguiente despliegue.
