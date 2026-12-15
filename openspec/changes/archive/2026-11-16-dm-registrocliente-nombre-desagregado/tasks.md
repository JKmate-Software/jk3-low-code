## 1. Respaldos previos (rollback)

Se hacen antes de aplicar cualquier script de BD del grupo 2. Base DESARROLLO (`ISO8859_1`).

- [x] 1.1 Extraer el DDL actual de `TR_CLIENTES_NOMBRES` con `isql -ch ISO8859_1 -x` (recortado al
      trigger; hecho desde `RDB$TRIGGERS`: tipo, secuencia y `RDB$TRIGGER_SOURCE` tal cual) a `db-scripts/registrocliente/rollback/01-tr_clientes_nombres-rollback.sql`. **No usar
      `extract_ddl`**: para este trigger devuelve mal el encabezado. Verificar que el respaldo diga
      `ACTIVE BEFORE INSERT OR UPDATE POSITION 1`.
- [x] 1.2 Extraer el DDL actual de `PROC_GET_DATOS_CLIENTE_TELEMED` a
      `db-scripts/registrocliente/rollback/02-proc_get_datos_cliente_telemed-rollback.sql`. Verificar
      que `RETURNS` termine en `TIENE_CLAVE INTEGER`.
- [x] 1.3 Extraer el DDL actual de `PROC_ACT_CLIENTE_TELEMED` a
      `db-scripts/registrocliente/rollback/03-proc_act_cliente_telemed-rollback.sql`. Verificar que
      tenga 13 parámetros de entrada y la línea `CL.NOMBRE = :NOMBRE_SOLO || ' ' || :APELLIDO_SOLO`.

## 2. Base de datos

Scripts en `db-scripts/registrocliente/pendientes/`, en este orden. `jkmate-apply` pide confirmación
explícita antes de aplicarlos. Son compatibles hacia atrás, así que se pueden aplicar antes que el
formulario y el C#.

- [x] 2.1 `01-tr_clientes_nombres.sql`: `TR_CLIENTES_NOMBRES` omite las partes vacías y recorta a
      100. Verificar en `RDB$TRIGGERS` que sigue con tipo 17, secuencia 1 y activo. Verificar también
      el resultado de la concatenación contra un cliente de prueba: con partes `PEREZ`/`''`/`JUAN`/`''`
      da `PEREZ JUAN`, y con partes que suman más de 100 caracteres graba sin error y queda
      `CHAR_LENGTH(NOMBRE) = 100`. Restaurar las partes originales del cliente de prueba al terminar.
      (2026-10-28: aplicado a mano; `RDB$TRIGGERS` con tipo 17, secuencia 1, activo y el cuerpo nuevo.
      La expresión, probada sobre `RDB$DATABASE`, da `PEREZ JUAN` y un tope de 100.
      2026-10-29: el desarrollador corrió `datos-prueba/pruebas-tasks-2.1-2.3.sql` sobre el cliente 17,
      con ROLLBACK, y dio OK: `PEREZ JUAN` con largo 10, y largo 100 sin error.)
- [x] 2.2 `02-proc_get_datos_cliente_telemed.sql`: `PROC_GET_DATOS_CLIENTE_TELEMED` devuelve las 4
      partes al final. Verificar con
      `SELECT FIRST 1 COD_CLIENTE, NOMBRE, NOMBRE_SOLO, NOMBRE_SOLO_DOS, APELLIDO_SOLO, APELLIDO_MATERNO_SOLO FROM PROC_GET_DATOS_CLIENTE_TELEMED('<dni de prueba>')`
      que las columnas existen y coinciden con `CLIENTES`, y que las columnas previas devuelven lo mismo
      que antes.
- [x] 2.3 `03-proc_act_cliente_telemed.sql`: `PROC_ACT_CLIENTE_TELEMED` suma 3 parámetros con
      `DEFAULT NULL` y la bandera. Verificar en `RDB$PROCEDURE_PARAMETERS` que hay 16 de entrada y que
      los 3 últimos tienen default. Verificar también que la llamada posicional de 13 argumentos de
      `actualizar_cliente_loteria` (`select * from PROC_ACT_CLIENTE_TELEMED(...)` con 13 valores, sobre
      el cliente de prueba) se prepara sin error y no modifica `NOMBRE_SOLO_DOS` ni
      `APELLIDO_MATERNO_SOLO`.
      (2026-10-28: aplicado a mano; verificados 16 parámetros de entrada, 3 con default.
      2026-10-29: `datos-prueba/pruebas-tasks-2.1-2.3.sql` dio OK. La llamada de 13 argumentos devolvió
      0 y conservó `CARLOS`/`GOMEZ`. La de 16 argumentos con la bandera dejó el segundo nombre en NULL
      y el materno en `DIAZ`.)

## 3. Webservice `actClienteTelmed` (`COD_METODO_WEBSERVICE` 10000101)

Antes de empezar, el desarrollador toma el webservice en el IDE.

- [x] 3.1 `agregar_parametro_webservice` (x3): `NOMBRE_SOLO_DOS` (`VarChar`, 60),
      `APELLIDO_MATERNO_SOLO` (`VarChar`, 35) y `ACTUALIZA_NOMBRES` (`Integer`, que es el tipo ya usado
      en este webservice). Verificar con `consultar_parametros_webservice(10000101)` que hay 16
      parámetros.
- [x] 3.2 `modificar_webservice`: el SSQL pasa a
      `SELECT * FROM PROC_ACT_CLIENTE_TELEMED(@COD_CLIENTE, @NOMBRE_SOLO, @APELLIDO_SOLO, @FECHA_NACIMIENTO, @PESO, @ALTURA, @COD_LOCALIDAD, @ALTURA_EXACTA, @DIRECCION, @PISO_DEPARTAMENTO, @TELEFONO,@EMAIL, @COD_DOMICILIO, @NOMBRE_SOLO_DOS, @APELLIDO_MATERNO_SOLO, @ACTUALIZA_NOMBRES)`.
      Verificar con `consultar_webservice_por_nombre("actClienteTelmed")` que el SSQL quedó así.

## 4. Formulario `abm/registrocliente`: estructura

Leer `JK3-ADA/Forms/1000010177-registrocliente/AGENTS.md` antes de empezar.

- [x] 4.1 `modificar_control` sobre el control 10001371 (`NOMBRE`): `ID` y `CAMPO` → `NOMBRE_SOLO`,
      `TITULO` → `Primer Nombre:`, `LONGITUD` → 60, `REQUERIDO` 1 y `RESPONSIVE` `col-md-6`.
- [x] 4.2 `crear_control` (x3, `COD_TIPO_CONTROL` 1 TEXT, `RESPONSIVE` `col-md-6`, padre 0):
      - `NOMBRE_SOLO_DOS`, `Segundo Nombre:`, 60, no requerido.
      - `APELLIDO_SOLO`, `Apellido Paterno:`, 40, requerido.
      - `APELLIDO_MATERNO_SOLO`, `Apellido Materno:`, 35, no requerido.
- [x] 4.3 `mover_control` para dejar el orden `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO`,
      `APELLIDO_MATERNO_SOLO`, `NRO_DOCUMENTO`. `nuevoControlAnteriorId` deja el control **antes**
      del indicado: cada control nuevo se mueve antes de `NRO_DOCUMENTO`, en orden.
      (2026-10-28: se reordenó con `modificar_control` + `ORDEN`, como indica `skills/move_control.md`;
      los 3 nuevos quedan en 2-4 y el resto se corre +3, conservando el empate previo NRO_DOCUMENTO/TELEFONOACTUAL.)
- [x] 4.4 `compilar_y_previsualizar(1000010177)` y esperar `exitoso: true`. Releer en frío `form.json`:
      ya no hay `"ID": "NOMBRE"`, y los 4 IDs aparecen con la `LONGITUD`, el `REQUERIDO` y el `ORDEN`
      esperados y antes de `NRO_DOCUMENTO`. Buscar cada ID en `form.html` y confirmar que es un
      `<input>` visible, no `type="hidden"`.
- [x] 4.5 (Agregado a pedido del desarrollador, 2026-10-28) Botones al mismo nivel también en pantallas
      angostas: `RESPONSIVE` `col-6 col-md-4` en Cancelar (10001656) y Siguiente (10001384), y
      `d-none d-md-block col-md-2` en el espaciador `CONTROL_FORM_100013494`. En pantalla grande,
      Siguiente bajaba porque los 3 campos nuevos dejaron impar la cantidad de medias filas (se corrían
      los pares actual/nuevo de teléfono y email). Se creó el DIV `Espaciador DNI` (1117412464,
      `d-none d-md-block col-md-6`) a la derecha del DNI, y se renumeró `ORDEN` del 5 al 16 (se
      desempató DNI/TELEFONOACTUAL). Compilado y verificado en `form.html`.

## 5. Formulario `abm/registrocliente`: eventos

Los eventos existentes se editan escribiendo el `.js` completo (nunca append por shell) y
releyéndolos en frío contra el original. El código que se reemplaza se deja comentado con fecha
(`// 2026-10-28 - dm-registrocliente-nombre-desagregado`).

- [x] 5.1 `eventos/1000010177-FORM_SCRIPTS.js`: mantener `var codCliente = "";` y agregar
      `function configurarCampoNombre(selector)`. Se registra en `keydown` y deja pasar las teclas de
      control (`Backspace`, `Delete`, `Tab`, flechas, `Home`/`End`, `Ctrl`/`Meta`+tecla, `Dead`), y
      admite un carácter solo si matchea `/^[A-Za-zÑñÁÉÍÓÚÜáéíóúü ]$/`. En `input` pasa a mayúsculas y
      descarta lo que no esté en el conjunto. Todo con jQuery, `let`/`var` y sin `alert`. Verificar
      releyendo que `codCliente` sigue declarada.
- [x] 5.2 `eventos/1000010177-10001371-NOMBRE_KEYDOWN.js` y `...-NOMBRE_KEYUP.js`: comentar el código
      completo con la nota de fecha ("reemplazado por configurarCampoNombre en FORM_SCRIPTS"), para
      que no filtre dos veces sobre `NOMBRE_SOLO`. Verificar que ningún código queda activo en esos
      archivos.
- [x] 5.3 `eventos/1000010177-FORM_ONLOAD.js`: llamar `configurarCampoNombre` para `#NOMBRE_SOLO`,
      `#NOMBRE_SOLO_DOS`, `#APELLIDO_SOLO` y `#APELLIDO_MATERNO_SOLO`. En el callback de la sesión,
      reemplazar `$("#NOMBRE").val(data.NOMBRE);` (comentado) por las 4 asignaciones
      `$("#X").val(data.X || "");`. Verificar releyendo que el resto del archivo (`ALTURA`, `PESO`,
      `TELEFONO`, `JKSelectInstances`, redirección de error) sigue igual al original.
- [x] 5.4 `eventos/1000010177-10001384-SIGUIENTE_CLICK.js`:
      - En `data`, reemplazar `NOMBRE` por `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y
        `APELLIDO_MATERNO_SOLO` tomados de los controles con `.trim()`.
      - Reemplazar la validación de `data.NOMBRE` por "Debe indicar su primer nombre" sobre
        `NOMBRE_SOLO`, y la rota de `data.APELLIDO` por "Debe indicar su apellido paterno" sobre
        `APELLIDO_SOLO`. Las dos originales quedan comentadas.
      - El resto no se toca.

      Verificar que no queda ninguna referencia activa a `#NOMBRE` ni a `data.APELLIDO`.
- [x] 5.5 `compilar_y_previsualizar(1000010177)`, esperar `exitoso: true` y releer en frío los 5 `.js`
      montados. Confirmar que siguen todas las funciones y bloques originales (comparar con los
      originales) y que no hay referencias a `#NOMBRE` fuera de comentarios
      (`grep -n '#NOMBRE"' eventos/*.js`).

## 6. Backend C#: funciones externas y `webcliente` (manual, a cargo del desarrollador)

Fuera de JK3. El agente no lo implementa: el desarrollador lo confirma.

- [x] 6.1 Clase de `dataRegistro`: agregar `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y
      `APELLIDO_MATERNO_SOLO`, deserializadas desde el JSON `CLIENTE` de `registroContinuar`.
- [x] 6.2 `registroFinalizar`: en la llamada a `actClienteTelmed`, mandar `NOMBRE_SOLO`,
      `APELLIDO_SOLO`, `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` desde `dataRegistro`, y
      `ACTUALIZA_NOMBRES = "1"`, en lugar de `NOMBRE_SOLO = dataRegistro.NOMBRE` y
      `APELLIDO_SOLO = ""`.
- [x] 6.3 Armado de la sesión `registro.CLIENTE` en la función externa `registroBuscarCliente`
      (`COD_FUNCION_EXTERNA` 4353; tomarla en el IDE antes de editar): junto a
      `dataCliente.NOMBRE`, AGREGAR `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y
      `APELLIDO_MATERNO_SOLO`, cada una desde su columna de `getDatosClienteXDoc`
      (`PROC_GET_DATOS_CLIENTE_TELEMED`). No quitar ni renombrar `NOMBRE`: lo usa
      `abm/buscarPacientePromed` (`CargarDatosAutoGestion` → `#taNombre`). Verificar en consola con
      `WebserviceJKMT.Sesion.obtener("registro.CLIENTE", d => console.log(d))` que trae las 4 claves.
      (2026-11-16: estaba marcada como hecha, pero la sesión seguía trayendo solo `NOMBRE`; esa
      función no copiaba las columnas nuevas. Confirmado por el desarrollador en consola.)
      (2026-11-16: aplicado por el desarrollador en `medellin-test` y en el VCS. Verificado en
      `medellin-test`: 4353 `COD_MODIFICACION` 11 (2026-10-28) copia las 4 claves y conserva
      `NOMBRE`. En DESARROLLO la 4353 sigue en `COD_MODIFICACION` 2, sin las claves.)
- [x] 6.4 Publicar el C# junto con el formulario. Si el formulario sale primero, el C# lee
      `dataRegistro.NOMBRE` vacío.

## 7. Testing automatizado (Playwright)

- [x] 7.1 `1000010177` ya está en `playwright/formularios.json` (`proceso: registropaciente`), así que
      el smoke genérico lo cubre y no hace falta spec nuevo. Correrlo desde `playwright/` con
      `npm test -- -g "registropaciente"`. Si el formulario redirige a `/abm/buscarcliente` por falta
      de sesión `registro.CLIENTE`, anotar el resultado y cubrir la carga con la verificación manual 8.1.
      (2026-10-28: corrido, 1 omitido. JK3 respondió "No existe el ABM solicitado" porque
      `formularios.json` tiene `proceso: registropaciente`, y en la base es `abm/registrocliente`; el
      manifiesto está desactualizado, se corrige fuera de este change. La carga queda cubierta por 8.1.)

## 8. Verificación manual (flujo completo, requiere el C# publicado)

Cada ítem lo confirma el desarrollador, preferentemente con captura.

- [x] 8.1 Entrar por `/abm/buscarcliente` con un cliente de prueba que tenga las 4 partes cargadas:
      `registrocliente` muestra los 4 campos en 2×2, con títulos *Primer Nombre:*, *Segundo Nombre:*,
      *Apellido Paterno:* y *Apellido Materno:*, precargados y sin `null`.
- [x] 8.2 Escribir `maría josé` / `de la peña`: queda `MARÍA JOSÉ` / `DE LA PEÑA`, y los dígitos no
      entran.
- [x] 8.3 Vaciar *Apellido Paterno* y presionar *Siguiente*: aparece "Debe indicar su apellido
      paterno" y no avanza. Lo mismo con *Primer Nombre*.
- [x] 8.4 Completar `JUAN` / `CARLOS` / `PEREZ` / `GOMEZ`, continuar y aceptar las condiciones. Con
      `SELECT NOMBRE_SOLO, NOMBRE_SOLO_DOS, APELLIDO_SOLO, APELLIDO_MATERNO_SOLO, NOMBRE FROM CLIENTES WHERE COD_CLIENTE = <prueba>`
      confirmar las 4 partes y `NOMBRE = 'PEREZ GOMEZ JUAN CARLOS'`.
- [x] 8.5 Repetir dejando vacío *Segundo Nombre*: `NOMBRE_SOLO_DOS` queda `NULL` y `NOMBRE` no termina
      en espacio.
- [x] 8.6 Guardar ese mismo cliente desde `abm/actualizardatos`: `NOMBRE_SOLO_DOS` y
      `APELLIDO_MATERNO_SOLO` no cambian.
      (2026-10-30: el change `dm-actualizardatos-nombre-desagregado` cambia este comportamiento. Sin
      `PRJ_PROMED`, `abm/actualizardatos` edita y graba las 4 partes con `ACTUALIZA_NOMBRES = 1`. Este
      ítem se verifica con 5.4 y 5.5 de ese change: guardar sin tocar el nombre deja las 4 partes y
      `NOMBRE` iguales, sin partes repetidas.)
      (2026-11-16: 8.1 a 8.6 confirmados por el desarrollador ("ok"), sin captura adjunta.)
