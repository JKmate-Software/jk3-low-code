## Why

En `/abm/registrocliente` (form `1000010177`) el cliente elige su contraseña sin saber qué reglas
debe cumplir, y el formulario no la valida: no comprueba que esté cargada ni que `CONTRASEÑA` y
`CONFIRMAR_CONTRASEÑA` coincidan (se envía solo el valor de la confirmación). La única regla real
vive en el SP `CREAR_CLAVE_TELEMED` (visto en `medellin-test`): mínimo 6 caracteres
(`RESULTADO = -3`) y máximo 20 (parámetro `CLAVE_NUEVA` y columna `CLIENTES.CLAVE` son
`VARCHAR(20)`). Ese SP se ejecuta recién en `registroFinalizar`, después de pasar por condiciones
del servicio, y su `RESULTADO` no se revisa: una clave corta termina el registro y se envía por mail
una clave que no quedó guardada.

## What Changes

- Leyenda debajo del campo `CONTRASEÑA`: "La contraseña debe tener entre 6 y 20 caracteres."
- Validación al presionar *Siguiente* (`SIGUIENTE_CLICK`), antes de llamar a `registroContinuar`:
  contraseña cargada, largo entre 6 y 20 caracteres, y `CONTRASEÑA` igual a `CONFIRMAR_CONTRASEÑA`.
  Si falla, se avisa con `BSAlert` y no se avanza.
- Los límites 6 y 20 se definen una sola vez y los usan tanto la leyenda como la validación.

## Capabilities

### New Capabilities
- `registrocliente/reglas-contrasena-registro`: reglas que debe cumplir la contraseña elegida en el
  registro de cliente, cómo se informan en pantalla y cómo se validan antes de continuar.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010177-registrocliente/`
  - `eventos/1000010177-FORM_SCRIPTS.js` (constantes y funciones nuevas).
  - `eventos/1000010177-FORM_ONLOAD.js` (muestra la leyenda).
  - `eventos/1000010177-10001384-SIGUIENTE_CLICK.js` (valida la contraseña).
  Los tres son eventos existentes: se editan los `.js` escribiendo el código completo.
- **Tools MCP**: ninguna de estructura (no se crean ni modifican controles); `compilar_y_previsualizar`
  al cerrar la tanda.
- **BD**: sin cambios de esquema ni de SPs.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Change relacionado abierto**: `dm-registrocliente-nombre-desagregado` (23/29 tasks, quedan solo
  pruebas) modificó los mismos `FORM_ONLOAD`, `FORM_SCRIPTS` y `SIGUIENTE_CLICK`. Este change parte
  de esa versión y no la revierte.
- **Fuera de alcance** (anotado, no se toca):
  - `registroFinalizar` (función externa 27) ignora el `RESULTADO` de `crear_clave_telemed`: con una
    clave que el SP rechaza, el registro sigue y se envía el mail.
  - La clave viaja en texto plano en el mail `SIGNUPAUTOG`.
  - El SP `CREAR_CLAVE_TELEMED` no existe en DESARROLLO.
