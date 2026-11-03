## Why

`abm/actualizardatos`, en la rama sin `PRJ_PROMED`, muestra el nombre del paciente en un solo texto fijo
(`NOMBRE_`) y, al guardar, `obtenervalores()` manda ese `NOMBRE` completo como `NOMBRE_SOLO` y no manda
`APELLIDO_SOLO`. Cada guardado deja el apellido paterno en `NULL`, guarda el nombre completo como
primer nombre, y `TR_CLIENTES_NOMBRES` rearma un `NOMBRE` con partes repetidas. Simulado sobre el
cliente 470825: `BANNER BAKER ELEANOR KAYLA` pasa a `BAKER BANNER BAKER ELEANOR KAYLA KAYLA`. Con un
`NOMBRE` de más de 60 caracteres, la grabación falla por truncamiento (`NOMBRE_SOLO VARCHAR(60)`). El
change `dm-registrocliente-nombre-desagregado` ya separó el nombre en cuatro partes de punta a punta
(trigger, `PROC_ACT_CLIENTE_TELEMED`, `PROC_GET_DATOS_CLIENTE_TELEMED` y el webservice
`actClienteTelmed`), pero este formulario sigue con el esquema viejo.

## What Changes

Todo aplica solo a la rama sin `PRJ_PROMED`. La rama PROMED queda igual.

- Se agregan cuatro campos editables al inicio del panel de datos personales (`CONTROL_FORM_10001708`),
  en 2×2: **Primer Nombre** (obligatorio), **Segundo Nombre**, **Apellido Paterno** (obligatorio) y
  **Apellido Materno**, con largo máximo 60/60/40/35.
- El texto fijo `NOMBRE_` se conserva (PROMED lo usa al guardar) y se oculta por JS.
- Los cuatro campos aceptan letras, espacio, ñ/Ñ y vocales acentuadas, y pasan a mayúsculas. Es el
  mismo filtro que `abm/registrocliente`.
- `CargarDatos()` precarga las cuatro partes desde `getDatosClienteXDoc`, que ya las devuelve.
- `validar()` exige primer nombre y apellido paterno. Esa validación del nombre corre también con
  `PRJ_TRELEW`, que hoy saltea `validar()` entero.
- `obtenervalores()` manda las cuatro partes y `ACTUALIZA_NOMBRES = 1`, en lugar del `NOMBRE` completo.
- Se reordena el panel: [Primer Nombre][Segundo Nombre], [Apellido Paterno][Apellido Materno],
  [Nro. Documento][Fecha de Nacimiento], [Dirección][Teléfono], [Mail][Repita Mail]. Fecha de
  Nacimiento y Dirección pasan a `col-md-6`.
- Fuera de alcance: la rama PROMED, la corrección de datos históricos y el blanqueo de `PESO`, `ALTURA`
  y `COD_DOMICILIO` al guardar. Por lectura de código, este formulario no los manda y el SP los asigna
  sin condición. Se anota aparte, sin probarlo en ejecución.

## Capabilities

### New Capabilities
- `actualizardatos/nombre-desagregado-paciente`: carga, validación, precarga y envío del nombre del
  paciente en cuatro partes en `abm/actualizardatos`, rama sin `PRJ_PROMED`.

### Modified Capabilities
- `actualizardatos/campos-no-editables-datos-personales`: en la rama sin `PRJ_PROMED`, el nombre deja
  de mostrarse como texto fijo. `NOMBRE_` se oculta y en su lugar aparecen las cuatro partes editables.
  Dirección, Nro. Documento y Fecha de Nacimiento siguen como STATIC.
- `actualizardatos/espaciado-panel-datos-personales`: cambia la distribución de controles por fila del
  panel.

## Impact

**Formulario afectado:** `JK3-ADA/Forms/1000110197-actualizardatos/`
- Controles nuevos en `CONTROL_FORM_10001708`: `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y
  `APELLIDO_MATERNO_SOLO` (INPUT TEXT).
- Controles modificados (`RESPONSIVE`/`ORDEN`): `FECHA_NACIMIENTO_` (10001696), `DIRECCION_` (10001700),
  `NRO_DOCUMENTO_` (10001705), `TELEFONO_` (10001863), `EMAIL_` (10001706), `EMAILREPITE_` (10001861) y
  el DIV del botón Guardar (`CONTROL_FORM_1117410906`). `NOMBRE_` (10001695) no cambia.
- Eventos existentes: `eventos/1000110197-FORM_SCRIPTS.js` (`InicioFormulario`, `CargarDatos`,
  `validar`, `obtenervalores` y la función nueva del filtro) y
  `eventos/1000110197-10001709-BTNGUARDAR_CLICK.js` (validación del nombre con `PRJ_TRELEW`).

**Tools MCP:** `crear_control` (x4), `modificar_control` (`RESPONSIVE`/`ORDEN`) y
`compilar_y_previsualizar`. Los eventos existentes se editan sobre el `.js`.

**Base de datos:** sin cambios de esquema. Ya están aplicados por `dm-registrocliente-nombre-desagregado`:
`PROC_ACT_CLIENTE_TELEMED` con `NOMBRE_SOLO_DOS`, `APELLIDO_MATERNO_SOLO` y `ACTUALIZA_NOMBRES`;
`PROC_GET_DATOS_CLIENTE_TELEMED` con las cuatro partes; y `TR_CLIENTES_NOMBRES` con recorte a 100 y sin
partes vacías. Ningún SP, webservice, browser ni reporte se modifica.

**Webservices:** `actClienteTelmed` (ya tiene sus 16 parámetros) y `getDatosClienteXDoc`, sin cambios.

**Dependencias nuevas en `dependencias.json`:** ninguna.

**Efecto aceptado:** en DESARROLLO, 57.858 clientes tienen `NOMBRE_SOLO` y no tienen `APELLIDO_SOLO`
(probablemente el nombre completo en el primer campo), y 1.459 no tienen ninguna parte. Para guardar
cualquier dato desde esta pantalla, esos clientes van a tener que completar o separar su nombre.

**Change relacionado:** `dm-registrocliente-nombre-desagregado`. Su verificación 8.6 controla solo que
segundo nombre y apellido materno no cambien al guardar desde `abm/actualizardatos`. Este change cambia
ese comportamiento: ahora se graban.
