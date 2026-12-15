**Tarea JKmate:** #7173 -- Perfil de usuario (abm/perfil_usuario_tickets): avatar con foto real, color+iniciales y ABM de foto

## Why

El formulario `abm/perfil_usuario_tickets` (170771190) está recién montado, sin ningún control ni
lógica. El usuario actual logueado no tiene ningún lugar donde ver ni gestionar su foto de perfil:
hoy el "avatar" (color + iniciales) solo existe para identificar a *otros* usuarios en el chat de
tickets/tareas (`detalleTicket`, `misTareas`), nunca para que el propio usuario vea o cambie su
propia foto.

## What Changes

- Nuevo stored procedure `PROC_GET_PERFIL_USUARIO_ACTUAL` que trae, para un único usuario: el
  nombre a mostrar (resuelto según la regla cliente/no-cliente), `COLOR_PERFIL_JK` (asignado al
  vuelo como fallback defensivo si viniera nulo, reusando `PRV_ASIG_COLOR_PERFIL_JK`) y la ruta de
  su foto de perfil si tiene una cargada.
- En el formulario: al cargar, si el usuario tiene foto cargada se muestra esa foto; si no, se
  muestra el círculo de color de fondo + iniciales (mismo criterio visual que ya usan
  `detalleTicket`/`misTareas` para otros usuarios en el chat).
- Modal de carga/recorte circular (1:1, con zoom y arrastre) para subir una foto nueva, replicando
  la UX ya prototipada en `abm/pruebaAdjuntos` (eventos `PERFIL_FOTO_*`), agregando persistencia
  real: la imagen recortada se sube como archivo físico (mismo mecanismo ya usado por
  `detalleTicket` para adjuntos: `WebapiJKMT.llamada` al controlador `archivos`/
  `recibirarchivobase64`) y la ruta resultante se guarda con un nuevo SP,
  `PROC_INS_FOTO_PERFIL_USUARIO`.
- Botón "Sacar foto": nuevo SP `PROC_DEL_FOTO_PERFIL_USUARIO` que limpia la ruta guardada; al
  confirmar, el avatar vuelve a mostrar color+iniciales.
- **Sin DDL de columna nueva:** se reusa la columna ya existente `USUARIOS.FOTO_USUARIO` (`BLOB`
  binario, sub_type 0, confirmado con `query_database` sobre `RDB$RELATION_FIELDS`/`RDB$FIELDS`)
  para guardar ahí la **ruta** (string) del archivo subido, en vez de crear una columna `VARCHAR`
  nueva. El mecanismo real de persistencia de archivos de este repo (`detalleTicket` /
  `Insertar_Archivo_SAC_Recl`) sube el archivo físico por un endpoint HTTP dedicado (`WebapiJKMT` →
  `archivos/recibirarchivobase64`) y solo persiste la **ruta** resultante — nunca el binario — así
  que esa ruta cabe sin problema en un campo `BLOB` (Firebird no distingue en escritura entre un
  `VARCHAR` y un string corto en un `BLOB`). No hace falta ningún `ALTER TABLE`: los 3 SPs nuevos
  leen/escriben directo sobre `USUARIOS.FOTO_USUARIO`.

## Capabilities

### New Capabilities
- `perfil_usuario_tickets/avatar-foto-o-iniciales-perfil`: carga inicial del avatar del usuario
  actual (foto si tiene, color+iniciales si no), resolviendo nombre a mostrar según regla
  cliente/no-cliente y color de perfil con fallback de asignación.
- `perfil_usuario_tickets/carga-recorte-foto-perfil`: modal de carga/recorte circular de una foto
  nueva y su persistencia real (subida a disco + guardado de ruta).
- `perfil_usuario_tickets/quitar-foto-perfil`: botón "Sacar foto" y su persistencia (limpieza de
  ruta), con reversión del avatar a color+iniciales.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de `usuarios/color-perfil-fijo-usuario` ni de
`prueba_adjuntos/prototipo-recorte-foto-perfil`, solo se reusa/consulta su lógica).

## Impact

- **Formulario afectado**: `abm/perfil_usuario_tickets` (170771190) — controles y eventos nuevos
  (sin estructura previa que tocar).
- **Tools MCP**: `crear_control` (avatar, botones, modal, canvas, slider), `crear_evento_formulario`
  (`onLoad`) y `crear_evento_control` (`PERFIL_FOTO_CLICK`, `PERFIL_FOTO_INPUT_CHANGE`,
  `PERFIL_FOTO_ZOOM`, `PERFIL_FOTO_CANCELAR_CLICK`, `PERFIL_FOTO_ELEGIR_CLICK`,
  `PERFIL_FOTO_CONFIRMAR_CLICK`, `PERFIL_FOTO_SIN_FOTO_CLICK`), `linkear_webservice_formulario`
  (los 3 SPs nuevos), `compilar_y_previsualizar` al final del lote.
- **Cambios de BD** (DDL — van como script a confirmar, ver `tasks.md`; sin `ALTER TABLE`, se reusa
  `USUARIOS.FOTO_USUARIO` existente):
  - `CREATE OR ALTER PROCEDURE PROC_GET_PERFIL_USUARIO_ACTUAL`.
  - `CREATE OR ALTER PROCEDURE PROC_INS_FOTO_PERFIL_USUARIO`.
  - `CREATE OR ALTER PROCEDURE PROC_DEL_FOTO_PERFIL_USUARIO`.
- **Dependencias nuevas a declarar** en
  `JK3-ADA/Forms/170771190-perfil_usuario_tickets/dependencias/dependencias.json`: los 3
  webservices de arriba (hoy el archivo está vacío).
- **No se modifica** `abm/pruebaAdjuntos` (170421180) ni `PROC_GET_USUARIOS_COLOR_PERFIL`/
  `PROC_GET_COLOR_PERFIL_USUARIO` — son solo referencia de patrón, se reusa `PRV_ASIG_COLOR_PERFIL_JK`
  tal cual existe (sin modificarlo), por lo que no aplica medir impacto con `JKMT_DONDE_SE_USA` (no
  se modifica ningún SP/webservice/browser/reporte existente, solo se crean objetos nuevos).
