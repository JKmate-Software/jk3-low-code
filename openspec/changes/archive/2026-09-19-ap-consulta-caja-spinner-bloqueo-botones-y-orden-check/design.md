## Context

Ver `proposal.md` - Why. Lo que condiciona el diseño es el estado actual del código del formulario
`1111210224-ConsultaCaja`:

- `btn_exportar` (`BTN_EXPORTAR_CLICK`) arma los filtros, llama
  `WebserviceJKMT.Ejecutar("PROC_GET_CONSULTACAJA_JK3", dsdatos, ok, err, false)` — el último `false`
  es `asincrono`, o sea **llamada bloqueante** — y después arma el `.xlsx` con `XLSX.writeFile`, todo
  en el mismo tick del handler.
- `CONTROL_FORM_111121586` (Reporte) es un one-liner: `Previsualizar_ConsultaCaja();`. Esa función
  vive en `FORM_SCRIPTS`, valida y termina llamando a `MostrarReporte("CR_ConsultaCaja_JK3", dsdatos)`.
- `MostrarReporte` ya tiene dos ramas: con `existePrecompilador("PRJ_PLENITUD")` sale por
  `ReporteJKMT.stimulsoft(...)` con un `return true` que **no toca el spinner**; sin ese
  precompilador hace `$(".spinner2").show()` y `WebapiJKMT.llamada({ asincrono: false, ... })`,
  ocultándolo en `completado` y en `error`.
- `.spinner2` es un elemento del layout global de JK3, no del `form.html` de este formulario: ~17
  eventos de la plataforma lo usan con el idioma `$(".spinner2").show()` / `$(".spinner2").hide()`.
- Tanto `btn_exportar` como `Previsualizar_ConsultaCaja` tienen cortes tempranos por validación
  (`BSAlert(...)` + `return`) **antes** de llegar a la llamada larga.
- Los filtros viven en el DIV `CONTROL_FORM_111121573` (`111121573`), con `ORDEN` actual:
  `Cb_Usuario` 1, `Cb_Empresa` 2, "Todas" 3 (inactivo), `OP_Abierta` 4, `OP_Cerrada` 5,
  `Chk_IncluirBajas` 6.

## Goals / Non-Goals

**Goals:**
- Un único punto de verdad para "hay una salida larga en curso": mismo mecanismo para Exportar y para
  Reporte, sin duplicar `show()`/`hide()` desperdigados.
- Que el spinner y el estado deshabilitado sean *efectivamente visibles* pese a que las llamadas son
  sincrónicas.
- Que ningún camino de salida — éxito, error, o corte por validación — deje el formulario bloqueado.

**Non-Goals:**
- Convertir `PROC_GET_CONSULTACAJA_JK3` ni la llamada a `stimulsoft` a asincrónicas. Es un refactor
  mucho mayor (el código posterior asume `data` ya poblada) y no hace falta para lo pedido.
- Tocar el botón "Actualizar" (`CONTROL_FORM_111121581`) ni `llenargrilla()`.
- Arreglar el selector muerto `$("#op_Det_Cheque")` (ver "Fuera de alcance" en `proposal.md`).
- Rediseñar el bloque de filtros más allá de subir `Chk_IncluirBajas`.

## Decisions

### 1. Reusar el spinner global `.spinner2` en lugar de crear un control propio

Se usa `$(".spinner2").show()/hide()`, el mismo idioma que ya emplea `MostrarReporte` en este mismo
formulario y ~17 eventos más de la plataforma.

*Alternativa descartada*: agregar un control HTMLBOX con un spinner propio al formulario. Sumaría un
control nuevo, un estilo nuevo y una segunda convención de "cargando" conviviendo con la existente en
el mismo archivo, sin ninguna ventaja.

### 2. Un par de helpers en `FORM_SCRIPTS`, no código repetido en cada handler

Se agregan a `FORM_SCRIPTS` dos funciones — `IniciarSalidaLarga()` y `FinalizarSalidaLarga()` — que
concentran: mostrar/ocultar `.spinner2`, deshabilitar/rehabilitar `#btn_exportar` y
`#CONTROL_FORM_111121586`, y una bandera de módulo `_salidaEnCurso` que hace de guarda de reentrada.
`IniciarSalidaLarga()` devuelve `false` si ya había una salida en curso, y el handler corta ahí.

La bandera es redundante con `prop("disabled", true)` en el caso normal (un BUTTON de JK3 renderiza
un `<button>` real, que sí respeta `disabled`), pero cubre el caso de una invocación programática de
la función — p. ej. otro código llamando `Previsualizar_ConsultaCaja()` directo — donde el atributo
del botón no interviene.

*Alternativa descartada*: sólo `prop("disabled", true)` sin bandera. Más corto, pero deja la puerta
abierta a la doble invocación por código y no sirve como condición legible en los tests.

### 3. Bloquear **ambos** botones, no sólo el clickeado

Exportar y Reporte corren sobre la misma selección (`Cb_Usuario` + fila de `GRILLACAJAS`) y ambos son
sincrónicos: mientras uno corre, el otro no podría arrancar de todas formas, pero el click quedaría
encolado y se dispararía apenas se libera el hilo — exactamente el disparo duplicado que se quiere
evitar. Bloquear los dos hace explícito ese comportamiento en vez de dejarlo librado al encolado del
navegador. Es también la lectura literal del pedido ("bloquea los botones", en plural).

*Alternativa descartada*: bloquear sólo el botón presionado. Deja vivo el caso "clickeo Exportar, me
impaciento, clickeo Reporte".

### 4. Diferir el trabajo pesado con `setTimeout(..., 0)` para que el navegador repinte

Es la decisión central. `$(".spinner2").show()` sólo marca el DOM; el repintado ocurre cuando el hilo
de UI queda libre. Como la llamada al webservice es sincrónica y arranca en el mismo tick, hoy el
usuario no vería nada hasta que todo terminó — el spinner "aparecería y desaparecería" sin llegar a
pintarse. El patrón queda:

```
if (!IniciarSalidaLarga()) return;
setTimeout(function () {
    try {
        // …validaciones y trabajo pesado existente, sin cambios…
    } finally {
        FinalizarSalidaLarga();
    }
}, 0);
```

El `try/finally` es lo que hace que los `return` de validación (`BSAlert("Favor Seleccionar una
caja")`, `BSAlert("Favor Seleccionar un Usuario")`) y cualquier excepción inesperada liberen igual el
spinner y los botones, sin tener que tocar cada camino de salida a mano.

*Alternativas descartadas*: (a) `requestAnimationFrame` anidado — equivalente en efecto, menos usado
en el resto del repo; (b) pasar las llamadas a asincrónicas — ver Non-Goals.

### 5. Centralizar el spinner del reporte en el wrapper y sacarlo de `MostrarReporte`

`MostrarReporte` deja de manejar `.spinner2` por su cuenta; el ciclo completo lo gobierna el wrapper
del handler de `CONTROL_FORM_111121586`. Así la rama `PRJ_PLENITUD` queda cubierta sin duplicar
lógica, y desaparece el riesgo de un `hide()` de la rama con `WebapiJKMT.llamada` apagando un spinner
que el wrapper todavía considera activo. `MostrarReporte` es local a este `FORM_SCRIPTS`, así que el
cambio no afecta a ningún otro formulario.

*Alternativa descartada*: dejar el `show()/hide()` dentro de `MostrarReporte` y agregarle el par
faltante a la rama `PRJ_PLENITUD`. Deja dos dueños del mismo spinner y no cubre las validaciones de
`Previsualizar_ConsultaCaja`, que cortan antes de llegar a `MostrarReporte`.

### 6. Reordenar por `ORDEN` con las tools MCP, sin tocar `RESPONSIVE`

`Chk_IncluirBajas` pasa a `ORDEN = 1` dentro de `CONTROL_FORM_111121573` y el resto baja un lugar:
`Cb_Usuario` 2, `Cb_Empresa` 3, "Todas" 4, `OP_Abierta` 5, `OP_Cerrada` 6. Se hace con
`mover_control` / `modificar_control` (nunca editando `form.json`, que es de solo lectura) y se
cierra con `compilar_y_previsualizar(1111210224)`.

`Chk_IncluirBajas` conserva `col-md-10`, igual que `Cb_Usuario` y `Cb_Empresa`, así que cada uno
sigue ocupando su propia fila y el bloque no se reacomoda de forma inesperada. `CargarUsuarios` sigue
mostrando/ocultando el check con `$("#Chk_IncluirBajas").closest(".form-group")`, que es relativo al
propio control y no depende de su posición.

## Risks / Trade-offs

- **La descarga del `.xlsx` pasa a ocurrir dentro de un `setTimeout`** → algunos navegadores tratan
  con más recelo las descargas fuera del gesto del usuario. `XLSX.writeFile` genera un blob y un
  anchor sintético, y el timeout es de 0 ms dentro del mismo gesto, por lo que en la práctica se
  sigue considerando iniciada por el usuario. Mitigación: verificar la descarga real en la vista
  previa, en Chrome y en el navegador que use el cliente, antes de dar la tarea por cerrada.
- **`.spinner2` no existe en el layout** (instalación con master page distinta) → jQuery no falla,
  simplemente no hace nada; el bloqueo de botones sigue funcionando. Es el mismo comportamiento que
  ya tiene hoy `MostrarReporte`, así que no se introduce un modo de falla nuevo.
- **El handler deja de ser sincrónico de punta a punta** → quien verifique el comportamiento no puede
  asumir que al volver del click ya está el archivo. Mitigación: tomar la rehabilitación de
  `#btn_exportar` y `#CONTROL_FORM_111121586` como la señal de fin de la operación, en lugar del
  retorno del click.
- **Una excepción dentro de `IniciarSalidaLarga` o `FinalizarSalidaLarga` dejaría el formulario
  trabado** → ambas se mantienen mínimas (jQuery sobre selectores fijos + una bandera), sin lógica de
  negocio adentro.
- **Subir el check cambia la primera lectura del formulario para usuarios habituales** → es
  exactamente lo pedido; se documenta en la spec para que el cambio de layout quede trazado y no se
  lea como una regresión.
