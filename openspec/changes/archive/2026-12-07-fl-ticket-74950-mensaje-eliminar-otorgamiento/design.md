# Design

## Context

Ver proposal.md (Why). Estado actual del formulario `100385092-funeraria_contratos`:

- `GRIDPRENECESIDAD` se alimenta de `jsonPrenecesidad`. `cargarData()` la rearma desde
  `Get_Contrato_Ser_Sep_Prenecesidad` (`PROC_GET_CONTRATOS_SERV_SEPELIO`) con link "Eliminar" -> `eliminarCon()`.
  El buscador (click del control 100382274, browser `buscarContratosDisponibles`) hace `push` de la fila con link
  "Eliminar" -> `eliminarConTem()`, que solo la saca del array.
- `PROC_DEL_SER_SEP_CONTRATO` devuelve `SALIDA`/`MENSAJE_SALIDA` (0 ok, 1 sin código o inexistente, 2 facturado
  en liquidación) como fila, no como excepción.
- Guardar (control 100382275) recorre **todo** `jsonPrenecesidad` y llama `Insertar_Contrato_Prenecesidad`
  (`EXECUTE PROCEDURE PROC_AGREGAR_CONTRATO_SERV_SEP`, sin `RETURNS`) por fila, con el último parámetro de
  `Ejecutar` en `false` (asincrono = false, llamada síncrona). Para los contratos ya guardados el `INSERT` en
  `SERVICIOS_SEPELIOS_CONTRATOS` viola `PK_SERVICIOS_SEPELIOS_CONTRATOS (COD_CONTRATO, COD_SERVICIO_SEPELIO)`;
  la excepción deshace el resto del SP y hoy no se ve porque el callback de error está comentado.
- Fuera de `PRJ_ECUADOR`, antes del loop se pregunta "¿Desea eliminar los artículos y coberturas existentes?" y
  se llama `Eliminar_Art_Cob_Sepelio` (`PROC_ELIM_ART_ENT_SEPELIOS`, devuelve `OUTPUT_PARAM = 1`, no tiene
  rechazos de negocio).

## Goals / Non-Goals

**Goals:**
- Que cada aviso al usuario corresponda al resultado real del SP (ver spec).
- Que Guardar deje de reenviar contratos ya guardados, para que mostrar errores no genere falsos positivos.

**Non-Goals:**
- Pasar Guardar a una sola llamada con BLOB (exigiría un SP nuevo; el change es solo JS).
- Cambiar qué borra `PROC_ELIM_ART_ENT_SEPELIOS` o qué estados restaura `PROC_DEL_SER_SEP_CONTRATO`.

## Decisions

### D1 - Marca de contrato nuevo en la fila
El click del control 100382274 agrega `ES_NUEVO: 1` a la fila que hace `push`; `cargarData()` no la pone. Guardar
filtra `jsonPrenecesidad` por `ES_NUEVO == 1`. Si no queda ninguno, avisa "No hay contratos nuevos para guardar"
(si la grilla está vacía se mantiene "No se encontraron contratos").
- Alternativa descartada: comparar contra una copia de lo que devolvió `cargarData()`. Agrega estado paralelo
  que hay que mantener sincronizado; la marca viaja con la fila y `eliminarConTem()` ya la descarta al quitarla.
- Alternativa descartada: reenviar todo e ignorar los errores de PK por texto. Depende del mensaje del motor.

### D2 - `eliminarCon()` con `BSConfirmAsync` y callbacks
`eliminarCon` pasa a `async` y usa `BSConfirmAsync` (ya usado en Guardar de este formulario) con el texto
"¿Desea desasociar el contrato de este servicio de sepelio?". La llamada a `Eliminar_Cont_Sepelio` sigue con
callbacks (no `await Ejecutar(nombre, params)`: en webs de clientes sin el wrapper de Promise resuelve
`undefined`). En el callback de éxito:
- respuesta vacía o sin `SALIDA` -> tratarlo como error ("No se obtuvo respuesta al desasociar el contrato");
- `SALIDA != 0` -> `BSAlert(MENSAJE_SALIDA)`, sin recargar;
- `SALIDA == 0` -> `BSAlert("Contrato desasociado del servicio")` y `cargarData()`.
El callback de error muestra `BSAlert` con el detalle. El SP usa `SALIDA`/`MENSAJE_SALIDA` en vez del contrato
`RESULTADO`/`MENSAJE_ERROR`; se respeta tal cual porque el SP queda fuera del change.

### D3 - Guardar acumula errores y decide el mensaje al final
Se mantienen las llamadas síncronas (`asincrono = false`) y el loop por contrato (desvío consciente de la regla
"sin loop de webservice": corregirlo requiere un SP nuevo). Cada callback de error agrega a un array
`"<PROPUESTA o COD_CONTRATO>: <detalle>"`. Al terminar: sin errores -> "Cambios Guardados"; con errores -> un solo
`BSAlert` con la lista. En ambos casos `cargarData()`. Aplica igual a `Insertar_Contrato_PrenecesidadEC`
(`PRJ_ECUADOR`).

### D4 - Si falla el borrado de artículos y coberturas, no se inserta
Si el usuario aceptó borrar y `Eliminar_Art_Cob_Sepelio` falla, se corta el guardado (no se llama
`Insertar_Contrato_Prenecesidad`) y se muestra el error: insertar sobre un borrado fallido duplicaría artículos
y coberturas. Hoy el error se ignora y el loop sigue.

### D5 - `alert()` nativos
En las funciones tocadas (`eliminarCon`, Guardar y su callback de `Get_Serv_Sep_Fecha`) los `alert(error)` pasan
a `BSAlert`. Los de funciones no tocadas (`cargarData`, `FORM_ONLOAD`, click 100382274) quedan como están.

## Risks / Trade-offs

- [Desasociar un contrato recarga la grilla y descarta contratos nuevos aún no guardados] -> comportamiento
  previo, sin cambio. Se deja anotado; el usuario los vuelve a agregar o guarda antes.
- [Al aceptar el borrado de artículos y coberturas, los contratos ya guardados pierden sus artículos sin
  sentido de reinsertarse] -> también pasa hoy (sus reinserciones fallaban por PK). Fuera de alcance; se
  menciona en el cierre de la tarea para evaluarlo aparte.
- [El texto de `MENSAJE_SALIDA` viene del SP con su ortografía actual ("esta facturado en liquidación ,")] ->
  se muestra tal cual; corregirlo es cambiar el SP.
- [La web del cliente podría no tener `BSConfirmAsync`] -> ya lo usa Guardar en este formulario, incluida la
  versión que corre Tepic; se verifica en la prueba.
