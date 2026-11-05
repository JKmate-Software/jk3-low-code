# Design

## Context

- `FuncionesGrillas.seleccionado('GRIDFORMS')` devuelve el `_valores` de la fila seleccionada
  cuando la grilla no es multiselección, y un **array** de `_valores` cuando lo es
  (`api/cFuncionesGrillas.js`). Hoy el evento de Asignar Proveedor lo usa como índice de
  `data.filas`; la grilla no tiene columna `CLAVE_PRIMARIA`, por lo que `_valores` coincide con el
  índice de fila. Hay que verificarlo en runtime al implementar (ver Riesgos).
- `BrowsersJKMT.Iniciar(nombre, params, onSeleccion, onCancelar)` es asincrónico: el callback llega
  cuando el usuario elige o cancela. El browser `Get_Convenio_Articulo`
  (`PROC_CONVENIO_ARTICULO(@COD_ARTICULO_ENT)`) se autoselecciona si devuelve un único registro.
- `PROC_GENE_ORDENES_SERV_SEP_JK3` ya agrupa por `COD_PROVEEDOR` y hace un `SUSPEND` por orden
  generada. No se modifica.

## Goals / Non-Goals

**Goals:**
- Recorrido secuencial de las filas seleccionadas sin abrir dos browsers a la vez.
- Que una fila sin datos no corte el recorrido.

**Non-Goals:**
- Pasar `Actualizar_Convenio_Art_sep` a una sola llamada BLOB (ver Decisiones).
- Browser que muestre solo los convenios comunes a todos los artículos seleccionados.

## Decisiones

1. **Recorrido con una cola y recursión por callback.** En `FORM_SCRIPTS.js` se agrega una función
   (p. ej. `asignarProveedorFilas(indices, resumen)`) que toma el primer índice pendiente, abre el
   browser y, desde `onSeleccion`/`onCancelar`, se vuelve a llamar con el resto. Cuando la cola se
   vacía, muestra el resumen y, si había una sola fila asignada, el confirm de propagación.
   *Alternativa descartada:* un `for` que abra todos los browsers juntos. Se pisan entre sí porque
   el browser no es bloqueante.
2. **La lógica va en `FORM_SCRIPTS.js` y los eventos solo la llaman.** Así lo pide la convención JS
   de JK3. Los dos eventos CLICK quedan reducidos a validar y delegar.
3. **La grilla se actualiza después de cada selección.** En cada `onSeleccion` se modifica la fila
   en `FuncionesGrillas.data('GRIDFORMS').filas` y se reasigna. Así, si el recorrido se corta, lo
   asignado hasta ese momento no se pierde. No se graba en la BD: la persistencia sigue en Guardar
   Cambios.
4. **Propagación (una sola fila): se mantiene `Get_Datos_ArticuloxConvenio` por fila, con control
   de vacío.** Es el comportamiento actual. Se agrega `resultados.length > 0` antes de indexar y las
   filas sin datos van al aviso.
5. **`Actualizar_Convenio_Art_sep` sigue en un loop.** La convención prohíbe invocar un webservice
   en loop y pide BLOB, pero cumplirla exige un SP nuevo y el alcance acordado es sin cambios de BD.
   Se mantiene el loop actual (llamadas sincrónicas, `asincrono=false`) y se registra como deuda.
   La validación de comprobante y talonario se mueve **antes** de ese loop.
6. **Aviso de Guardar:** se arma con `resultados.map(r => r.NRO_COMPROBANTE)`. Si viene vacío, se
   avisa que no se generaron órdenes.
7. **Mensajes con `BSAlert`/`BSConfirm`.** Los `alert(error)` de los eventos que se tocan pasan a
   `BSAlert(error)`.

## Riesgos / Trade-offs

- [`_valores` no es el índice de fila] → al implementar, verificar en preview cuánto vale
  `seleccionado()` contra `data.filas`. Si no coincide, mapear buscando
  `filas[i]._valores === valor`, como hace `cFuncionesGrillas.js`.
- [Muchas filas = muchos browsers] → es lo que pidió el cliente. Si hay un solo convenio por
  artículo, el browser se autoselecciona y no hace falta intervención.
- [El browser no llama `onCancelar` al cerrarse] → el recorrido se detiene en esa fila. Lo ya
  asignado se conserva (Decisión 3). Verificarlo en preview al implementar.
- [Loop de `Actualizar_Convenio_Art_sep`] → deuda técnica aceptada (Decisión 5).
