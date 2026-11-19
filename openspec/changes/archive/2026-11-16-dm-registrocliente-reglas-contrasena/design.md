## Context

Ver proposal.md (Why). Estado actual relevante de `1000010177-registrocliente`:

- `CONTRASEÑA` (100013492) y `CONFIRMAR_CONTRASEÑA` (100013493) son INPUT PASSWORD (tipo 36),
  `col-md-6`, `REQUERIDO` 0, sin eventos. En `form.html` cada uno se renderiza como
  `<div class="form-group ..."><label/><input id="CONTRASEÑA"/><div><small></small></div></div>`:
  la plataforma ya deja un `<small>` vacío debajo de cada input.
- `SIGUIENTE_CLICK` arma `data` (con `CLAVE: $("#CONFIRMAR_CONTRASEÑA").val()`), valida los demás
  datos con `BSAlert` + `return false` y llama a `WebserviceJKMT.FuncionExterna('registroContinuar', ...)`.
- `FORM_SCRIPTS` ya declara `codCliente` y `configurarCampoNombre` (change
  `dm-registrocliente-nombre-desagregado`).

## Goals / Non-Goals

**Goals:**
- Una sola definición de los límites (6 y 20) usada por la leyenda, el `maxlength` y la validación.
- Que el error aparezca en el mismo formulario, antes de seguir a condiciones del servicio.

**Non-Goals:**
- Cambiar `registroFinalizar`, `registroContinuar` o `CREAR_CLAVE_TELEMED`.
- Agregar reglas de complejidad (mayúsculas, números, símbolos) que la base no exige.

## Decisions

1. **Leyenda en el `<small>` que ya renderiza la plataforma, cargada por JS en `FORM_ONLOAD`.**
   `$("#CONTRASEÑA").closest(".form-group").find("small")` recibe el texto armado con las
   constantes.
   - Alternativa: un control STATIC/Título nuevo debajo con `crear_control`. Descartada: rompe la
     fila `col-md-6` + `col-md-6` de las dos contraseñas y el texto quedaría fijo en la BD, separado
     de los límites de la validación.
   - Alternativa: propiedad `AYUDA` (tooltip). Descartada: solo se ve al pasar el cursor; no es una
     leyenda y en celular no se ve.
   - Alternativa: `PLACEHOLDER`. Descartada: desaparece al escribir.

2. **Constantes y funciones en `FORM_SCRIPTS`; los eventos solo las llaman** (convención
   `jk3-javascript-conventions`: funciones en SCRIPT, eventos sin lógica extensa, jQuery, `let`).
   - `const`/`let` `CLAVE_LARGO_MINIMO = 6`, `CLAVE_LARGO_MAXIMO = 20`.
   - `configurarCampoContrasena()`: pone la leyenda y el atributo `maxlength` en ambos campos.
   - `validarContrasena(clave, confirmacion)`: devuelve el mensaje del primer error o `""`.
   `FORM_ONLOAD` llama a `configurarCampoContrasena()`; `SIGUIENTE_CLICK` llama a
   `validarContrasena(...)` después de la validación de `TELEFONO` y antes de `FuncionExterna`.

3. **`maxlength` por JS, no por la propiedad `LONGITUD` del control.** Así sale de la misma
   constante. La validación de máximo se mantiene igual (defensa si el atributo no se aplica).

4. **Validación duplicada en el cliente, pese a BD-01** (`preferencias-formularios.md`: la lógica
   de negocio va en SPs). La regla sigue definida por `CREAR_CLAVE_TELEMED`; el JS solo la adelanta
   para dar aviso en el paso correcto, porque el SP corre recién en `registroFinalizar` y su
   resultado no se revisa. La igualdad de las dos contraseñas es validación de pantalla, no de
   negocio.

5. **`CLAVE` se sigue tomando de `CONFIRMAR_CONTRASEÑA`.** Tras validar que coinciden es el mismo
   valor; no se toca para no mezclar cambios con el armado de `data`.

6. **Sin `trim` en el largo**: `STRLEN` en el SP cuenta espacios, y el valor se envía sin recortar.

## Risks / Trade-offs

- [Los límites en JS se desalinean si cambia `CREAR_CLAVE_TELEMED` o `CLIENTES.CLAVE`] → los
  comentarios de las constantes citan el SP y la columna de origen.
- [El `<small>` lo usa la plataforma para otra cosa (p. ej. mensaje de requerido) y pisa la
  leyenda] → los controles tienen `REQUERIDO` 0; se verifica en navegador que la leyenda sigue
  visible tras un error de validación.
- [`dm-registrocliente-nombre-desagregado` sigue abierto sobre los mismos eventos] → se edita
  partiendo del `.js` montado vigente y se relee en frío contra el original.
- [No se puede probar el registro completo en DESARROLLO (no existe `CREAR_CLAVE_TELEMED`)] → la
  validación se prueba en el formulario (no llega al SP si falla); el caso válido se prueba hasta
  `/abm/condicionesservicio`.
