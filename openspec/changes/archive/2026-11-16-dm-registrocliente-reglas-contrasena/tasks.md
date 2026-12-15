## 1. Funciones compartidas en FORM_SCRIPTS

- [x] 1.1 Editar `JK3-ADA/Forms/1000010177-registrocliente/eventos/1000010177-FORM_SCRIPTS.js`
      (evento existente, código completo): agregar `CLAVE_LARGO_MINIMO = 6` y `CLAVE_LARGO_MAXIMO = 20`
      (comentario con origen: `CREAR_CLAVE_TELEMED` y `CLIENTES.CLAVE VARCHAR(20)`),
      `configurarCampoContrasena()` (leyenda en el `<small>` de `#CONTRASEÑA` y `maxlength` en
      `#CONTRASEÑA` y `#CONFIRMAR_CONTRASEÑA`) y `validarContrasena(clave, confirmacion)` (devuelve el
      mensaje del primer error o `""`, en el orden del spec). Comentario con fecha y change, sin borrar
      código existente. Verificar releyendo en frío que `codCliente` y `configurarCampoNombre` siguen
      intactos.

## 2. Leyenda al cargar

- [x] 2.1 Editar `eventos/1000010177-FORM_ONLOAD.js` (código completo): llamar a
      `configurarCampoContrasena()` junto a las llamadas de `configurarCampoNombre`. Verificar
      releyendo en frío contra el original que no se perdió ninguna línea.

## 3. Validación en Siguiente

- [x] 3.1 Editar `eventos/1000010177-10001384-SIGUIENTE_CLICK.js` (código completo): después de la
      validación de `TELEFONO` y antes de `WebserviceJKMT.FuncionExterna('registroContinuar', ...)`,
      llamar a `validarContrasena($("#CONTRASEÑA").val(), $("#CONFIRMAR_CONTRASEÑA").val())`; si
      devuelve mensaje, `BSAlert(mensaje)` y `return false`. Verificar releyendo en frío contra el
      original.

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar` del formulario `1000010177` y confirmar `exitoso: true`.
- [x] 4.2 Lectura fresca de `form.html`/`form.json`: `CONTRASEÑA` (100013492) y
      `CONFIRMAR_CONTRASEÑA` (100013493) siguen como `input type="password"` sin cambios de
      estructura (este change no toca controles).

## 5. Testing automatizado (Playwright)

- [x] 5.1 `1000010177-registrocliente` está en `playwright/formularios.json` como
      `proceso: registropaciente` (nombre desactualizado; en la base es `abm/registrocliente`), y el
      smoke genérico igual no puede cubrirlo: sin sesión `registro.CLIENTE` el `FORM_ONLOAD` redirige
      a `/abm/buscarcliente`. No se agrega spec en este change; la cobertura queda en 6.1 y 7.1.

## 6. Testing con Claude in Chrome

- [x] 6.1 Entrar por `/abm/buscarcliente` con un cliente de prueba hasta `/abm/registrocliente` y
      ejercitar los escenarios del spec `registrocliente/reglas-contrasena-registro`: leyenda visible
      al cargar, vacía, `abc12` (corta), `abc123`/`abc124` (distintas), pegar 25 caracteres (queda en
      20), límites de 6 y 20 aceptados, y `abc123`/`abc123` llegando a `/abm/condicionesservicio`.
      (2026-11-16: probado por el desarrollador en navegador, sin Claude in Chrome; confirmado "ok".)

## 7. Verificación manual

- [x] 7.1 Con captura del desarrollador: la leyenda queda dentro de la columna de `CONTRASEÑA`, sin
      romper la fila con `CONFIRMAR_CONTRASEÑA`, en escritorio y en celular, y sigue visible después
      de que aparece un `BSAlert` de validación.
      (2026-11-16: confirmado por el desarrollador ("ok"), sin captura adjunta.)
