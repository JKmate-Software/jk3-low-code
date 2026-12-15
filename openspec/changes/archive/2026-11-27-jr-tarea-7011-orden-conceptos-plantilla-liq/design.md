# Design

## Context

Motivación y alcance: ver `proposal.md`. Requisitos: ver
`specs/plantilla_liquidacion_haberes/orden-conceptos-plantilla/spec.md`.

Estado actual relevante del formulario `100924740-plantilla_liquidacion_haberes`:

- La grilla de conceptos es el SELGRID `CONTROL_FORM_100921053` (padre `CONTROL_FORM_100921041`, DIV
  `col-md-12`), con `MULTISELECCION = 0`. `FORM_ONLOAD` le oculta la columna de selección con
  `FuncionesGrillas.ocultarSeleccion("CONTROL_FORM_100921053")`.
- Ninguna columna de la grilla es clave primaria, y `COD_CONCEPTO` no es columna (aunque
  `PROC_GET_DET_PLANTILLA_LIQ` lo devuelve). `FuncionesGrillas.seleccionado(id)` devuelve
  `_valores`, que se arma con las columnas `CLAVE_PRIMARIA = 1`: sin una, la selección no identifica la
  fila.
- `getDETALLES_PLANTILLAS()` (en `FORM_SCRIPTS`) recarga la grilla de forma sincrónica
  (`asincrono = false`) con `PROC_GET_DET_PLANTILLA_LIQ`, que ya ordena por `ORDEN ASC`. También recarga
  la grilla de conceptos disponibles `CONTROL_FORM_100921065` con `PROC_GET_CONCEPTOS`.
- La plantilla se identifica por `RequestJKMT.Query.get("clave")` (= `COD_PLANTILLA_LIQUIDACION`).
- `DET_PLANTILLAS_LIQUIDACIONES` tiene PK `(COD_PLANTILLA_LIQUIDACION, ORDEN)`. En DESARROLLO: sin
  triggers, sin FKs que referencien esa PK, ningún `ORDEN <= 0` y ningún concepto repetido dentro de una
  plantilla.
- El `ORDEN` puede tener huecos: `PROC_DEL_DET_PLANTILLA_LIQ` borra sin renumerar y
  `PROC_INSERTAR_DET_PLANT_LIQJK3` agrega con `MAX(ORDEN) + 1`.

## Goals / Non-Goals

**Goals:**
- Intercambiar el `ORDEN` de dos conceptos vecinos en una sola llamada atómica, sin violar la PK.
- Reutilizar la grilla y la recarga existentes, con el menor cambio de estructura posible.

**Non-Goals:**
- Renumerar el `ORDEN` para eliminar huecos (no cambia el orden relativo y el desktop no lo hace).
- Arrastrar y soltar filas.
- Tocar `PROC_INSERTAR_DET_PLANTILLA_LIQ`, `PROC_DEL_DET_PLANTILLA_LIQ` o el flujo de agregar conceptos.

## Decisions

### 1. Intercambio con el vecino real, no con `ORDEN ± 1`
El SP busca el vecino con `MAX(ORDEN) < actual` (subir) o `MIN(ORDEN) > actual` (bajar) dentro de la
plantilla, porque puede haber huecos. Alternativa descartada: `ORDEN ± 1`, que falla o no hace nada con
huecos.

### 2. Valor transitorio negativo para no chocar con la PK
Tres `UPDATE` dentro del mismo SP: el concepto movido pasa a `-ORDEN_ACTUAL`, el vecino toma
`ORDEN_ACTUAL` y el movido toma `ORDEN_VECINO`. El valor negativo no existe en la tabla (los `ORDEN` son
positivos y los dos SPs de alta solo generan positivos) y además es único por plantilla. Como todo ocurre
en la invocación del SP, una excepción deshace los tres `UPDATE` (undo automático de Firebird).
Alternativas descartadas: un `UPDATE` con `CASE` sobre las dos filas (Firebird valida la PK fila por fila
y puede chocar en el medio); renumerar toda la plantilla (más filas tocadas sin necesidad).

### 3. SP público con contrato `RESULTADO`/`MENSAJE_ERROR`, sin privado
`PROC_UPD_ORDEN_DET_PLANT_LIQ` (28 caracteres) lo llama el webservice directamente, así que devuelve el
contrato. Valida con `IF` los parámetros nulos, `P_DIRECCION` fuera de `-1`/`1`, el concepto que no está
en la plantilla y la falta de vecino (primero/último). No usa `WHEN ... DO`: los errores de la base se
propagan. No se separa en `PRV_*` porque la lógica es corta y no tiene otro llamador. Parámetros con
prefijo `P_` (convención vigente, aunque los SPs viejos del formulario no lo usen):
`P_COD_PLANTILLA_LIQUIDACION`, `P_COD_CONCEPTO`, `P_DIRECCION` (`-1` subir, `1` bajar). El prefijo
`PROC_UPD_` no figura en la lista de prefijos de `firebird-conventions` fuera del patrón SEMI; se usa
porque es una actualización y ninguno de los listados (`GET`/`LIST`/`INS`/`DEL`/`VAL`) corresponde.

### 4. El concepto se identifica por `COD_CONCEPTO`
El front no conoce el `ORDEN` de forma confiable (puede estar desactualizado si otro usuario movió algo).
`COD_CONCEPTO` es único dentro de una plantilla (lo garantiza el alta y está verificado en los datos), así
que el SP lee el `ORDEN` actual de la base.

### 5. Selección nativa del SELGRID + columna clave oculta
Se agrega la columna `COD_CONCEPTO` a `CONTROL_FORM_100921053` con `CLAVE_PRIMARIA = 1` y `OCULTA = 1`,
y se comenta en `FORM_ONLOAD` la línea `ocultarSeleccion` (no se borra, por convención). Con
`MULTISELECCION = 0`, `seleccionado()` devuelve un solo `COD_CONCEPTO`. Esta es la variante elegida por
el desarrollador (como en desktop), frente a botones subir/bajar por fila.

### 6. Botones bajo la grilla
Dentro de `CONTROL_FORM_100921041`, después del SELGRID: un DIV `col-md-12` con un texto "Desplazar
conceptos" y dos BUTTON (`btnSubirConcepto`, `btnBajarConcepto`) con íconos de flecha arriba/abajo, con
anchos solo por `RESPONSIVE` (sin estilos en línea). Cada `CLICK` llama a `moverConcepto(-1)` o
`moverConcepto(1)`, declarada en `FORM_SCRIPTS`: los eventos no llevan lógica.

### 7. `moverConcepto` y la reselección
`moverConcepto(direccion)`:
1. Toma `FuncionesGrillas.seleccionado("CONTROL_FORM_100921053")`. Si es vacío, `BSAlert` "Seleccione un
   concepto de la plantilla." y sale.
2. Llama a `WebserviceJKMT.Ejecutar('PROC_UPD_ORDEN_DET_PLANT_LIQ', {...}, ok, error, false)`.
3. En `ok`: si no hay filas o `RESULTADO != 1`, `BSAlert(MENSAJE_ERROR)` y sale. Si no, recarga con
   `getDETALLES_PLANTILLAS(codConcepto)`. Con ese parámetro opcional, la grilla se llena con
   `FuncionesGrillas.llenarGrillaConPost` y en su callback se vuelve a seleccionar la fila
   (`seleccionarConcepto`: `buscarFila` convertido a número + `FuncionesGrillas.seleccion`). Hace falta
   así porque la grilla se dibuja recién en el evento `init` de DataTables, que es asíncrono: carga el
   idioma desde `/lib/datatables/es.json`. Seleccionar justo después de `llenarGrilla` no encontraba la
   fila. Sin el parámetro, `getDETALLES_PLANTILLAS()` se comporta como antes.
4. En `error`: `BSAlert` con el detalle.
La recarga reutiliza `getDETALLES_PLANTILLAS()` aunque también recargue `CONTROL_FORM_100921065`: es
una consulta chica y evita duplicar el armado de los botones de cada fila.

## Risks / Trade-offs

- [La reselección depende de cómo marca la fila el SELGRID] -> si la selección de DataTables no
  alcanza para que `seleccionado()` la vea (checkbox `_CLAVE_PRIMARIA`), marcar también ese checkbox. Se
  verifica en la prueba manual de "mover varias posiciones seguidas". Si no se logra, el requisito de
  continuidad se cumple igual seleccionando de nuevo (degradación aceptable, avisar en el apply).
- [Mostrar la columna de selección cambia el aspecto de la grilla] -> aceptado: es lo que pidió el
  desarrollador, igual que en desktop.
- [Dos usuarios moviendo la misma plantilla a la vez] -> cada llamada lee el `ORDEN` actual de la base y
  el intercambio es atómico; el peor caso es un orden distinto al esperado, nunca una violación de PK.
- [Un futuro alta con `ORDEN` negativo rompería el valor transitorio] -> hoy no existe ni hay forma de
  generarlo; queda documentado en el encabezado del SP.

## Migration Plan

1. Aplicar `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_UPD_ORDEN_DET_PLANT_LIQ.sql` en
   DESARROLLO (con la confirmación del programador, vía `jkmate-apply`).
2. Dar de alta el webservice, la columna, los controles y los eventos; compilar.
3. Rollback: `DROP PROCEDURE PROC_UPD_ORDEN_DET_PLANT_LIQ;` (en el encabezado del script), eliminar
   los controles y la columna nuevos, y descomentar `ocultarSeleccion` en `FORM_ONLOAD`. Los datos no
   necesitan rollback: los intercambios ya hechos son órdenes válidos.
