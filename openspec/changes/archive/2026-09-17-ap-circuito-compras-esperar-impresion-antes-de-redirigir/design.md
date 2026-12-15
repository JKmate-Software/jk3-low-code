## Context

Ver `proposal.md` — Why para la motivación y la evidencia de descarte del lado de datos.

Lo que condiciona el diseño es la firma real de la librería de plataforma, que es read-only
(`api/cReporteJKMT.js`, permisos `-r--r--r--`):

```js
async stimulsoft(reporte, parametros, titulo, modal, pdf = false) {   // :5
    return this.conSpinnerResport(async () => {
        if (!pdf) {
            const data_report = await this.callWebServiceReport("getreportexnombre", { NOMBRE: reporte })
            ...
        }
        ...
        if (modal) { $("#modal-reporte-iframe").attr("src", url); ... }
        else { window.open(url); }                                     // :35
    }, "Error al guardar el comprobante");
}
```

Tres hechos de esa librería mandan sobre el diseño:

1. El método es `async` y **devuelve una promesa** — hoy los formularios la descartan.
2. Entre la invocación y el `window.open(url)` hay un `await` a `getreportexnombre`, o sea al menos
   un turno del event loop.
3. `conSpinnerResport` (`:79-91`) captura el error, muestra `BSAlert` y **vuelve a lanzarlo**
   (`throw error` en `:87`), así que la promesa devuelta puede rechazar.

Del lado consumidor, los 5 puntos del circuito comparten la misma forma: llaman a `stimulsoft(...)`
sin `await` y en las líneas siguientes leen `$("#perfil")` / `$("#perfil_JKSEARCH")` y asignan
`location.href`. Dos de ellos (`ordenescompra`) ya están dentro de funciones del `FORM_SCRIPTS`; los
otros tres tienen el bloque de navegación inline dentro del evento del botón.

## Goals / Non-Goals

**Goals:**

- Un único patrón, idéntico en los 5 puntos, para que el próximo que lea cualquiera de los tres
  formularios reconozca la forma sin tener que reconstruir el razonamiento.
- Que el error de impresión nunca deje al operador encerrado en un formulario cuyo comprobante ya se
  grabó.
- Dejar registrada por escrito la alternativa `modal = true`, para que si el bloqueador de popups
  resulta ser un segundo factor no haya que volver a investigar desde cero.

**Non-Goals:**

- No se unifica la lógica de impresión de los tres formularios en una función compartida: no existe
  un lugar común donde vivirla (cada formulario tiene su propio `FORM_SCRIPTS`) y forzarlo agregaría
  acoplamiento entre formularios que hoy son independientes.
- No se toca `api/cReporteJKMT.js`, ni siquiera para corregir el bug de condición
  (`if (!Array.isArray(data_report) || data_report.length > 0)`, `:9`).
- No se cambia el destino ni los parámetros de la navegación: sigue siendo
  `/abm/circuitosposibles?VCODPERFIL=...&VDESPERFIL=...`.

## Decisions

### D1 — Encadenar con `.then(fn, fn)`, no con `await` ni con `.finally()`

La navegación se encadena a la promesa que `stimulsoft()` ya devuelve, pasando la **misma** función
como handler de éxito y de error:

```js
ReporteJKMT.stimulsoft(reporteJK3, parametros, '', false)
    .then(volverACircuitosPosibles, volverACircuitosPosibles);
```

- **`.then(fn, fn)` en vez de `.finally(fn)`**: `conSpinnerResport` re-lanza el error, y `.finally()`
  no consume el rechazo — dejaría un unhandled rejection en consola además de la navegación. Con el
  segundo handler el rechazo queda consumido y el operador vuelve igual a `circuitosposibles`, que
  es exactamente el requisito "El operador vuelve a circuitosposibles aunque el reporte falle" de
  las tres specs.
- **`.then()` en vez de `await`**: convertir a `async` los callbacks donde viven estos llamados
  (callbacks de `WebserviceJKMT.Ejecutar` y de `BSAlert`/`BSConfirm`) cambiaría el valor de retorno
  de esos handlers, que en varios casos la plataforma interpreta (`return false` para cortar flujo).
  `.then()` es el cambio mínimo que no toca la forma del handler que lo contiene.

### D2 — La navegación vive en una función del `FORM_SCRIPTS`, no inline en el evento

La convención de JK3 (`convenciones-jkmate:jk3-javascript-conventions`) es explícita: las funciones
camelCase se declaran en el `SCRIPT`/`FORM_SCRIPTS` y los eventos solo las llaman, sin lógica
extensa inline. Además, acá hay una razón práctica: `.then(fn, fn)` necesita **una referencia a
función**, y repetir el cuerpo dos veces inline sería peor que nombrarlo una vez.

La función queda con el mismo cuerpo que hoy está inline, en español y con jQuery, tal como ya está:

```js
function volverACircuitosPosibles() {
    let codPerfil = $("#perfil").val();
    let descPerfil = $("#perfil_JKSEARCH").val();
    location.href = "/abm/circuitosposibles?VCODPERFIL=" + codPerfil + "&VDESPERFIL=" + descPerfil;
}
```

Se declara una vez por formulario, en su propio `FORM_SCRIPTS`:

- `1002011537-FORM_SCRIPTS.js` — la usan `continuarGuardarOrdenCompra` e `imprimirComprobante`.
- `1002011641-FORM_SCRIPTS.js` — la usan `BTNACEPTAR_CLICK` y `BTNCANCELAR_CLICK`.
- `1002011643-FORM_SCRIPTS.js` — la usa `BTNGENERARORDENCOMPRA_CLICK`.

Se evaluó pasar una arrow function inline en cada punto (`.then(() => {...}, () => {...})`) y se
descartó: duplica el cuerpo, rompe la convención de "eventos sin lógica inline" y deja cinco copias
que hay que mantener sincronizadas.

### D3 — La grafía correcta es `ReporteJKMT.stimulsoft` (singular, minúscula)

`convenciones-jkmate:jk3-javascript-conventions` advierte una contradicción documental entre
`ReporteJKMT.stimulsoft` y `ReportesJKMT.Stimulsoft`. Para este repo quedó verificado contra el
runtime: `api/cReporteJKMT.js` termina en `ReporteJKMT = new cReporteJKMT();`. Se usa esa grafía, que
además es la que ya está en los 5 puntos — no hay nada que renombrar.

### D4 — El plan B (`modal = true`) queda documentado, no implementado

Ver R1. Se registra acá para no re-investigarlo, pero no se ejecuta en este change: cambia la
experiencia del operador (visor embebido en vez de pestaña nueva) y no hay evidencia todavía de que
el bloqueador de popups esté interviniendo.

## Risks / Trade-offs

- **[R1] El bloqueador de popups de Chrome puede suprimir el `window.open()` igual** → El `await` a
  `getreportexnombre` rompe la cadena con el gesto del usuario, así que Chrome puede considerar la
  pestaña nueva como un popup no solicitado. El `.then()` no cambia eso: son dos causas
  independientes y este change corrige solo la primera. Mitigación: la verificación post-fix incluye
  mirar la barra de direcciones buscando el ícono de popup bloqueado. Si aparece, el plan B es pasar
  `modal = true` en los 5 llamados (visor en el iframe `#modal-reporte-iframe`, que no depende del
  bloqueador) y mover la navegación al evento `hidden.bs.modal` de `#modal-reporte`, para que el
  operador pueda cerrar el visor antes de volver a `circuitosposibles`.

- **[R2] El change toca tres formularios, con tres compilaciones independientes** → Si una
  compilación falla, los otros dos formularios ya quedaron modificados y el circuito queda a medio
  arreglar (aunque nunca peor que hoy: el patrón nuevo es estrictamente superior al actual en cada
  punto). Mitigación: las tasks están agrupadas por formulario, cada grupo con su
  `compilar_y_previsualizar` y su verificación, para poder frenar después de cualquiera de los tres
  sin dejar un formulario editado y sin compilar.

- **[R3] El comportamiento en el caso de error cambia** → Hoy, ante un fallo de impresión, el
  operador podía quedarse en el formulario; con este change siempre vuelve a `circuitosposibles`.
  Es intencional y está en las specs, pero es un cambio observable: si alguien dependía de quedarse
  en el formulario para reintentar la impresión, ya no puede. Se consideró aceptable porque el
  comprobante ya está grabado en ese punto — reintentar desde el formulario no re-imprime, y la
  reimpresión tiene su propio camino desde `circuitosposibles`.

- **[R4] `1002011537-FORM_SCRIPTS.js` es un archivo grande con dos puntos a tocar** → Hay riesgo de
  editar el `location.href` equivocado: el archivo tiene varios. Mitigación: las tasks identifican
  cada punto por la función que lo contiene (`continuarGuardarOrdenCompra`, `imprimirComprobante`),
  no solo por número de línea, que se corre apenas se edita el archivo.
