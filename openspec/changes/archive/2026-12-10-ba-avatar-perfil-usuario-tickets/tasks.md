## 1. Base de datos

- [x] 1.1 Escribir el script con los 3 procedures (sin `ALTER TABLE` — se reusa
      `USUARIOS.FOTO_USUARIO`, BLOB existente, ver `design.md` - Decisions):
      `CREATE OR ALTER PROCEDURE PROC_GET_PERFIL_USUARIO_ACTUAL`,
      `CREATE OR ALTER PROCEDURE PROC_INS_FOTO_PERFIL_USUARIO`,
      `CREATE OR ALTER PROCEDURE PROC_DEL_FOTO_PERFIL_USUARIO`, en
      `db-scripts/perfil_usuario_tickets/pendientes/avatar-perfil-usuario.sql` — NO ejecutar contra
      la base todavía. Verificar: el archivo existe en esa ruta con el DDL completo.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
      aplicarlo. Si el agente puede ejecutarlo (`query_database` no sirve para DDL — requiere el
      camino que el desarrollador indique), aplicarlo recién tras la confirmación y mover el
      archivo a `db-scripts/perfil_usuario_tickets/aplicados/AAAAMMDD-avatar-perfil-usuario.sql`;
      si no puede, esperar a que el desarrollador confirme que lo aplicó él mismo y recién ahí mover
      el archivo. Verificar: el script queda en `aplicados/` con el prefijo de fecha, y los 3
      procedures existen en la base (`query_database` de solo lectura sobre `RDB$PROCEDURES`).

## 2. Webservices

- [x] 2.1 Dar de alta `PROC_GET_PERFIL_USUARIO_ACTUAL`, `PROC_INS_FOTO_PERFIL_USUARIO` y
      `PROC_DEL_FOTO_PERFIL_USUARIO` como webservices con `crear_webservice_desde_procedure` y
      linkearlos a `abm/perfil_usuario_tickets` (170771190) en la misma llamada. Verificar: los 3
      aparecen en `dependencias/dependencias.json` del formulario.

## 3. Controles del formulario

- [x] 3.1 Crear con `crear_control` el bloque de avatar: `PERFIL_FOTO_AVATAR_WRAP` (contenedor
      circular, color de fondo dinámico), `PERFIL_FOTO_AVATAR` (imagen, oculta por defecto),
      `PERFIL_FOTO_AVATAR_INICIALES` (texto de iniciales). Verificar: los 3 controles aparecen en
      `form.json` con los `ID` esperados.
- [x] 3.2 Crear con `crear_control` la modal `PERFIL_MODAL_FOTO` con: `PERFIL_FOTO_INPUT` (input
      file oculto), `PERFIL_FOTO_CANVAS`, slider `PERFIL_FOTO_ZOOM`, y los botones
      `PERFIL_FOTO_ELEGIR`, `PERFIL_FOTO_CANCELAR`, `PERFIL_FOTO_CONFIRMAR`,
      `PERFIL_FOTO_SIN_FOTO` (replicando el layout ya probado en `abm/pruebaAdjuntos`). Verificar:
      la modal y sus controles aparecen en `form.json`.

## 4. Eventos del formulario

- [x] 4.1 Adaptar en `eventos/170771190-FORM_SCRIPTS.js` las funciones `perfilFoto*` de
      `abm/pruebaAdjuntos` (iniciales, dibujo/zoom/arrastre del canvas) sin modificar el archivo
      original de `pruebaAdjuntos`. Verificar: el formulario compila sin errores de JS en consola.
- [x] 4.2 `crear_evento_formulario` para `onLoad`: invoca `cargarPerfilUsuarioActual()`, que llama a
      `PROC_GET_PERFIL_USUARIO_ACTUAL` por `WebserviceJKMT.Ejecutar` y pinta el avatar (foto o
      color+iniciales) según la respuesta. Verificar: cumple los escenarios de
      `specs/perfil_usuario_tickets/avatar-foto-o-iniciales-perfil/spec.md`.
- [x] 4.3 `crear_evento_control` para `PERFIL_FOTO_CLICK` (abre la modal),
      `PERFIL_FOTO_INPUT_CHANGE` (carga y recorte en memoria), `PERFIL_FOTO_ZOOM` (slider + rueda
      del mouse) y `PERFIL_FOTO_CANCELAR_CLICK`. Verificar: cumple los escenarios de apertura/carga/
      cancelación de `specs/perfil_usuario_tickets/carga-recorte-foto-perfil/spec.md`.
- [x] 4.4 `crear_evento_control` para `PERFIL_FOTO_CONFIRMAR_CLICK`: implementa
      `perfilFotoConfirmarYGuardar()` (sube el recorte vía `archivos/recibirarchivobase64`, con
      `folder = "perfiles"`, y persiste la ruta con `PROC_INS_FOTO_PERFIL_USUARIO`). Verificar:
      cumple el escenario de persistencia de
      `specs/perfil_usuario_tickets/carga-recorte-foto-perfil/spec.md`.
- [x] 4.5 `crear_evento_control` para `PERFIL_FOTO_SIN_FOTO_CLICK`: implementa
      `perfilFotoDejarSinFotoYGuardar()` (invoca `PROC_DEL_FOTO_PERFIL_USUARIO` y revierte el avatar
      a color+iniciales). Verificar: cumple los escenarios de
      `specs/perfil_usuario_tickets/quitar-foto-perfil/spec.md`.

## 5. Compilación y verificación

- [x] 5.1 Llamar `compilar_y_previsualizar(170771190)` y esperar `exitoso: true`. Verificar: una
      lectura fresca de `form.html` muestra el `<img>`/`<div>` del avatar y la modal con sus
      controles.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/perfil_usuario_tickets.spec.js` cubriendo: carga inicial sin foto
      (color+iniciales visibles, iniciales correctas), carga inicial con foto ya cargada (se ve la
      foto, no el placeholder), asignación de color cuando el usuario de prueba no tenía uno
      previo, resolución del nombre a mostrar para un usuario cliente vs. uno no cliente, subir una
      foto nueva y verificar que persiste (recargar y seguir viéndola), y sacar la foto y verificar
      que vuelve a color+iniciales. Verificar: `npx playwright test perfil_usuario_tickets` (sin
      `npm install` dentro de `playwright/`, ver `playwright/README.md`) pasa en verde.
