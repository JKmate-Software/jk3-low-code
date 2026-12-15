## Why

En `abm/generacion_servicios_sociales`, el botón de renovación (`btnRenovacion`) invoca el
webservice/procedure `PROC_RENOVAR_CONFIG`, que calcula la próxima fecha de renovación pero
registra el usuario/host que la ejecutó infiriéndolo de `MON$ATTACHMENTS` (la conexión a la
base), no del usuario realmente logueado en la aplicación. Ya existe en la base un procedure
equivalente, `PROC_RENOVAR_CONFIG_USU`, que recibe `COD_USUARIO` como parámetro adicional,
registra ese usuario real en `CONFIG_CUOTA_PER_RENOVA` y genera notificaciones en
`MENSAJES_CLIENTES`/`MENSAJES_USUARIOS` mencionando quién renovó. Adoptarlo mejora la
trazabilidad de quién ejecuta cada renovación, sin cambiar el resultado funcional que ve el
usuario.

## What Changes

- Crear el webservice `PROC_RENOVAR_CONFIG_USU` (tipo `DATASET_SQL`), envolviendo el procedure
  homónimo ya existente en la base: `EXECUTE PROCEDURE PROC_RENOVAR_CONFIG_USU(@COD_CONFIGURACION, @COD_USUARIO)`.
- Linkear ese webservice como dependencia de `abm/generacion_servicios_sociales`.
- Modificar el evento `BTNRENOVACION_CLICK` (control `btnRenovacion`) para que invoque
  `PROC_RENOVAR_CONFIG_USU` en lugar de `PROC_RENOVAR_CONFIG`, agregando `COD_USUARIO` al
  payload (usando la variable de sesión ya disponible en el formulario, `_cod_usuario`).
- El webservice/procedure viejo `PROC_RENOVAR_CONFIG` no se modifica ni se elimina, aunque
  quede sin consumidores en este formulario tras el cambio.
- **Fuera de alcance explícito**: `abm/contratosserviciossociales` (control
  `btnRenovarContrato`), el otro único consumidor detectado de `PROC_RENOVAR_CONFIG`, no se
  toca en este change.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: la renovación de
  configuración de cuotas periódicas desde `abm/generacion_servicios_sociales` debe registrar
  el usuario de aplicación que la ejecutó (no un dato inferido de la conexión a la base).

### Modified Capabilities
(ninguna — no hay specs previas para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111161007-generacion_servicios_sociales/eventos/111161007-100841065-BTNRENOVACION_CLICK.js`
  (control `btnRenovacion`, COD_CONTROL 100841065, evento `BTNRENOVACION_CLICK`).
- **Tools MCP para el cambio estructural**: `crear_webservice_desde_procedure` (nuevo
  webservice `PROC_RENOVAR_CONFIG_USU`), `linkear_webservice_formulario` (dependencia del
  formulario 111161007). El JS del evento se edita directamente (evento ya existente).
- **Cambios de BD**: sin cambios de esquema. `PROC_RENOVAR_CONFIG_USU` ya existe en la base
  (verificado su DDL) — no se crea ni modifica ningún objeto de base de datos.
- **Dependencias nuevas a declarar en `dependencias.json`**: `webservices/PROC_RENOVAR_CONFIG_USU.md`
  en `JK3-ADA/Forms/111161007-generacion_servicios_sociales/dependencias/dependencias.json`
  (se mantiene también la entrada existente de `PROC_RENOVAR_CONFIG`, no se retira).
- **Impacto relevado con `JKMT_DONDE_SE_USA` sobre `PROC_RENOVAR_CONFIG`** (los dos únicos
  consumidores reales del webservice/procedure viejo):
  - `abm/generacion_servicios_sociales` (`btnRenovacion` → `BTNRENOVACION_CLICK`) — dentro de
    alcance de este change.
  - `abm/contratosserviciossociales` (`btnRenovarContrato` → `BTNRENOVARCONTRATO_CLICK`) —
    riesgo BAJO/no aplica: **fuera de alcance** a pedido explícito del desarrollador, sigue
    usando `PROC_RENOVAR_CONFIG` sin ningún cambio.
  - Nota: la misma consulta también trajo `PROC_RENOVAR_CONFIG_X_CONT_SS` en el mismo control
    de `contratosserviciossociales` — es un procedure distinto (firma `@PCOD_CONTRATO`), falso
    positivo por nombre parecido, no relacionado a este change.
