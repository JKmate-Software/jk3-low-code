**Tarea JKmate:** #6792 -- Control de horarios 1 - Campo REQUIERE_CONTROL_HORARIO en USUARIOS y check en [JK3] Usuarios

## Why

La funcionalidad de control de horarios (botón flotante, diálogo de entrada, contador, cierre de sesión)
aplica solo a algunos usuarios, y hoy no hay forma de indicar en el sistema cuáles deben registrar
entrada y salida. Este change es la base de ese desarrollo (tarea 1 de 9): el resto de las tareas
(procedures de estado y marcación, `cControlHorarios.js`) leen este flag.

## What Changes

- Campo `USUARIOS.REQUIERE_CONTROL_HORARIO` (dominio `T_BOOLEAN_NULL`): `1` = requiere control de
  horario; `NULL` y `0` = no requiere. En la base de este checkout (AREVALO) la columna **ya existe**;
  el script se deja idempotente para el resto de las bases (crea la columna solo si falta).
- Nuevo check "Requiere control de horario" (`INPUT CHECK`, `CAMPO = REQUIERE_CONTROL_HORARIO`) en el
  ABM [JK3] Usuarios (`abm/usuarios`, `COD_PROCESO_SISTEMA` 1111111512), solapa "Configuraciones"
  (`100203077`), al final del DIV de checks `10084208`, con el mismo estilo que sus hermanos.
- Se persiste con el guardado estándar del ABM (sin operaciones propias ni eventos que armen el payload).

## Capabilities

### New Capabilities
- `usuarios/control-horario-usuario`: marcar por usuario si debe registrar entrada y salida desde el
  sistema (flag `REQUIERE_CONTROL_HORARIO`) y editarlo desde el ABM de Usuarios.

### Modified Capabilities
_(ninguna)_

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111111512-usuarios/` (`abm/usuarios`, tabla `USUARIOS`,
  clave `COD_USUARIO`, generador `GEN_USUARIOS`). Hoy **no está montado** en esta instancia: hay que
  tomarlo antes de implementar.
- **Tools MCP:** `crear_control` (check nuevo bajo el DIV `10084208`) y `compilar_y_previsualizar`.
  Sin eventos nuevos.
- **BD:** `ALTER TABLE USUARIOS ADD REQUIERE_CONTROL_HORARIO T_BOOLEAN_NULL`, envuelto en un
  `EXECUTE BLOCK` idempotente (`db-scripts/usuarios/pendientes/usuarios-requiere-control-horario.sql`).
  En AREVALO ya existe (742 usuarios, 1 con valor `1`), así que ahí el script es un no-op. Se agrega
  una columna nueva: no modifica SP, webservice, browser ni reporte existentes (no corresponde
  `JKMT_DONDE_SE_USA`).
- **Dependencias:** ninguna nueva en `dependencias.json`.
- **Fuera de alcance:** procedures `ESTADO_HORARIO_USUARIO` / `MARCAR_REGISTRO_HORARIO` y sus
  webservices, `cControlHorarios.js`, correcciones de `CONSULTA_HORARIOS` / `ACTUALIZAR_REGISTROS_*`,
  el formulario [JK3] Usuarios VCS (`1000010240`), `TIPO_OPTIMIZACION_REG_HORARIO` /
  `OPT_REGISTROS_HORARIOS` y cualquier carga masiva del flag.
