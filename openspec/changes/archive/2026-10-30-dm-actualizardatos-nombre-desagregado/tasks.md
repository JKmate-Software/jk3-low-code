## 1. Formulario `abm/actualizardatos`: estructura

Leer `JK3-ADA/Forms/1000110197-actualizardatos/AGENTS.md` antes de empezar. Formulario 1000110197,
panel padre `CONTROL_FORM_10001708`.

- [x] 1.1 `crear_control` (x4, `COD_TIPO_CONTROL` 1 INPUT TEXT, padre 10001708, `RESPONSIVE`
      `col-md-6`), con `ID` y `CAMPO` iguales:
      - `NOMBRE_SOLO`, `Primer Nombre`, `LONGITUD` 60, `REQUERIDO` 1, `ORDEN` 2.
      - `NOMBRE_SOLO_DOS`, `Segundo Nombre`, 60, `REQUERIDO` 0, `ORDEN` 3.
      - `APELLIDO_SOLO`, `Apellido Paterno`, 40, `REQUERIDO` 1, `ORDEN` 4.
      - `APELLIDO_MATERNO_SOLO`, `Apellido Materno`, 35, `REQUERIDO` 0, `ORDEN` 5.
      Anotar el `COD_PROCESO_SISTEMA_CONTROL` que devuelve cada uno.
      (2026-10-30: creados 1117412466/67/68/69. `crear_control` ignoró el `ORDEN` pasado y los
      agregó al final; se corrigió con `modificar_control` + `ORDEN`.)
- [x] 1.2 `modificar_control` para dejar el orden y ancho de la tabla D6 de `design.md`:
      `NRO_DOCUMENTO_` (10001705) `ORDEN` 6; `FECHA_NACIMIENTO_` (10001696) `ORDEN` 7 y `RESPONSIVE`
      `col-md-6`; `DIRECCION_` (10001700) `ORDEN` 8 y `RESPONSIVE` `col-md-6`; `TELEFONO_` (10001863)
      `ORDEN` 9; `EMAIL_` (10001706) `ORDEN` 10; `EMAILREPITE_` (10001861) `ORDEN` 11; DIV Guardar
      `CONTROL_FORM_1117410906` `ORDEN` 12. `NOMBRE_` (10001695) y el DIV Cancelar (1117410907) no
      se tocan.
      (2026-10-30: la renumeración dejó el DIV Cancelar en `ORDEN` 13 (era 80); sigue después de Guardar.)
- [x] 1.3 `compilar_y_previsualizar(1000110197)` y esperar `exitoso: true`. Releer en frío
      `form.json`: los 4 IDs nuevos con la `LONGITUD`, el `REQUERIDO`, el `ORDEN` y el padre
      esperados, `NOMBRE_` sin cambios, y el resto con el `ORDEN`/`RESPONSIVE` de 1.2. En `form.html`,
      buscar cada ID nuevo y confirmar que es un `<input type="text">` con `maxlength`, dentro de
      `CONTROL_FORM_10001708` y antes de `NRO_DOCUMENTO_`, y que el DIV de `btnguardar` queda
      después de `EMAILREPITE_`.

## 2. Formulario `abm/actualizardatos`: eventos

Los eventos existentes se editan escribiendo el `.js` completo (nunca append por shell) y releyéndolos
en frío contra el original. El código que se reemplaza se deja comentado con la nota
`// 2026-10-30 - dm-actualizardatos-nombre-desagregado`. Todo lo nuevo, con jQuery, `let`/`var` y
`BSAlert`.

- [x] 2.1 `eventos/1000110197-FORM_SCRIPTS.js`, funciones nuevas:
      - `configurarCampoNombre(selector)`, copiada de `eventos/1000010177-FORM_SCRIPTS.js`
        (`registrocliente`) sin cambios de lógica.
      - `validarNombre()`: si `$("#NOMBRE_SOLO").val().trim()` está vacío, muestra "Debe indicar su
        primer nombre" y devuelve `false`; lo mismo con `APELLIDO_SOLO` y "Debe indicar su apellido
        paterno". Si no, devuelve `true`.
      Verificar releyendo que siguen todas las funciones originales (`abrirmodalfoto`,
      `DisabledFechaMenor`, `btnvolver`, `InicioFormulario`, `CargarDatos`,
      `configuracionPantallaPromed`, `validar`, `obtenervalores`, `obtenervaloresisapre`,
      `actualizarisapre`, `Edad`, `check`, `checkrut`, `mayus`, `letraynumero`, `esEmailValido`,
      `botonGuardarClick`, `botonCancelarClick`, `cargarddl`) y los handlers `keypress`/`keydown`/`blur`
      del final.
- [x] 2.2 `eventos/1000110197-FORM_SCRIPTS.js`, funciones existentes, solo en la rama sin `PRJ_PROMED`:
      - `InicioFormulario()`: en el bloque `!existePrecompilador("PRJ_PROMED")`, ocultar
        `$("#NOMBRE_").closest(".form-group")` y llamar `configurarCampoNombre` para `#NOMBRE_SOLO`,
        `#NOMBRE_SOLO_DOS`, `#APELLIDO_SOLO` y `#APELLIDO_MATERNO_SOLO`.
      - `CargarDatos()`: en el callback, si `!existePrecompilador("PRJ_PROMED")`, cargar las 4
        partes con `$("#X").val(data[0].X || "")`. Las líneas de `#NOMBRE`/`#NOMBRE_` quedan como
        están, porque PROMED las usa.
      - `validar()`: sin `PRJ_PROMED`, reemplazar el chequeo `NOMBRE === ""` por
        `if (!validarNombre()) { return false; }`. Con `PRJ_PROMED`, el chequeo original queda igual.
      - `obtenervalores()`: sin `PRJ_PROMED`, `NOMBRE_SOLO` y `APELLIDO_SOLO` toman `.val().trim()` de
        sus controles; `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` toman `.val().trim() || undefined`;
        y se agrega `ACTUALIZA_NOMBRES = 1`. Con `PRJ_PROMED`, la línea actual
        `NOMBRE_SOLO = $("#NOMBRE_").val() || $("#NOMBRE").val()` queda igual y no se mandan las
        partes nuevas ni la bandera.
      Verificar releyendo que la rama PROMED de cada función es idéntica al original.
- [x] 2.3 `eventos/1000110197-10001709-BTNGUARDAR_CLICK.js`: con `PRJ_TRELEW` y sin `PRJ_PROMED`,
      llamar `validarNombre()` y cortar con `return` si devuelve `false`. Sin `PRJ_TRELEW`, sigue
      `validar()` como hoy. El resto del archivo (llamada a `actClienteTelmed` y mensajes) no se toca.
- [x] 2.4 `compilar_y_previsualizar(1000110197)`, esperar `exitoso: true` y releer en frío los dos `.js`
      montados contra los originales. Confirmar que no se perdió ninguna función ni bloque, y que
      `grep -n "ACTUALIZA_NOMBRES\|validarNombre\|configurarCampoNombre" eventos/*.js` muestra las
      apariciones esperadas.
      (2026-10-30: compilado OK; los `.js` montados coinciden byte a byte con lo escrito (19 funciones
      originales + 2 nuevas). Persistencia confirmada en la BD: `PROCESOS_SISTEMAS_EVENTOS` 172582 y
      `PROCESOS_SIS_CONTROL_EVENTOS` 352133 con el código nuevo.)

## 3. Change relacionado

- [x] 3.1 En `openspec/changes/dm-registrocliente-nombre-desagregado/tasks.md`, ajustar la verificación
      8.6: con este change, guardar desde `abm/actualizardatos` ya no deja `NOMBRE_SOLO_DOS` y
      `APELLIDO_MATERNO_SOLO` sin cambios. Pasa a remitir a la verificación 5.x de este change.
      Verificar releyendo el ítem.

## 4. Testing automatizado (Playwright)

- [x] 4.1 **No hace falta**, por decisión del desarrollador (2026-10-30). `1000110197` ya está en `playwright/formularios.json` (`proceso: actualizardatos`), así que el
      smoke genérico lo cubre y no hace falta spec nuevo. Correrlo desde `playwright/` con
      `npm test -- -g "actualizardatos"` y anotar el resultado. Es un smoke: no valida el guardado, que
      queda cubierto por la sección 5.
      (2026-10-30: corrido en DESARROLLO, 1 falla. El formulario abre, pero el ritual corta por dos
      errores de consola: `CallWebService is not defined` y `reCAPTCHA has already been rendered in
      this element`. Ninguno de los dos está en `eventos/` ni en `form.html` de este formulario: vienen de la
      página contenedora de webcliente, que este smoke abre con login de administrador y sin sesión de
      paciente (misma limitación anotada en `2026-09-09-dm-actualizardatos-espaciado-static-repita-mail`,
      4.1). El desarrollador la anuló: la cobertura queda en la verificación manual de la sección 5.)

## 5. Verificación manual (rama sin `PRJ_PROMED`, con un cliente de prueba logueado)

(2026-10-30: el desarrollador confirmó 5.1 a 5.5 como OK y anuló 5.6 y 5.7. La rama PROMED quedó
idéntica al original, verificado por diff en 2.4.)

Cada ítem lo confirma el desarrollador, preferentemente con captura.

- [x] 5.1 Con un cliente de prueba con las 4 partes cargadas, se ven Primer/Segundo Nombre y Apellido
      Paterno/Materno precargados sin `null`, `NOMBRE_` no se ve y el panel queda en filas de a dos:
      [Nro. Documento][Fecha de Nacimiento], [Dirección][Teléfono], [Mail][Repita Mail], con Guardar
      debajo. En una pantalla angosta, todo se apila.
- [x] 5.2 Escribir `maría josé` / `de la peña`: queda `MARÍA JOSÉ` / `DE LA PEÑA`, y los dígitos no
      entran (tampoco al pegar).
- [x] 5.3 Vaciar *Apellido Paterno* y guardar: aparece "Debe indicar su apellido paterno" y no se graba.
      Lo mismo con *Primer Nombre*.
- [x] 5.4 Cambiar solo el teléfono y guardar. Con
      `SELECT NOMBRE_SOLO, NOMBRE_SOLO_DOS, APELLIDO_SOLO, APELLIDO_MATERNO_SOLO, NOMBRE FROM CLIENTES WHERE COD_CLIENTE = <prueba>`
      confirmar que las 4 partes y `NOMBRE` no cambiaron (sin partes repetidas).
- [x] 5.5 Cargar `JUAN` / `CARLOS` / `PEREZ` / `GOMEZ` y guardar: `NOMBRE = 'PEREZ GOMEZ JUAN CARLOS'`.
      Después vaciar *Segundo Nombre* y guardar: `NOMBRE_SOLO_DOS` queda `NULL` y `NOMBRE` no termina en
      espacio.
- [x] 5.6 **Anulada**, por decisión del desarrollador (2026-10-30); queda sin probar. Con `PRJ_TRELEW` activo, si se puede probar en DESARROLLO: vaciar *Primer Nombre* y guardar.
      Aparece "Debe indicar su primer nombre" y no se graba.
- [x] 5.7 **Anulada**, por decisión del desarrollador (2026-10-30); queda sin probar. Con `PRJ_PROMED` activo, si se puede probar en DESARROLLO: la pantalla se ve igual que antes
      del cambio, sin los 4 campos. Al guardar, en la pestaña Red del navegador, el pedido a
      `actClienteTelmed` no lleva `NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO` ni `ACTUALIZA_NOMBRES`.
