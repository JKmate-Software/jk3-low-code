**Tarea JKmate:** #D-6022

## Why

Hoy `ConsultaCaja` solo permite elegir usuarios activos en `Cb_Usuario` porque
`PROC_GET_USUARIOS_ACTIVOS` filtra `FECHA_BAJA >= 'TODAY' OR FECHA_BAJA IS NULL`. Quien tiene
permiso `VER_TODAS_CAJAS` no puede consultar las cajas de un usuario ya dado de baja, aunque
`PROC_GET_CONSULTA_CAJA` sí las devolvería sin problema (no valida que el usuario esté activo).
Además, `CargarUsuarios()` hoy resuelve el combo con tres llamadas al backend (una a
`PROC_GET_USUARIOS_ACTIVOS` y dos a `PROC_GET_USUARIO_X_COD` solo para leer el permiso), lo que
conviene concentrar en un único SP.

## What Changes

- Nuevo stored procedure `PROC_GET_USUARIOS_CONSULTA_CAJA(COD_USUARIO_LOGUEADO, COD_USUARIO_CAJA,
  INCLUIR_BAJAS)` que resuelve en un solo llamado: la lista de usuarios (activos o + de baja según
  `INCLUIR_BAJAS`) y el permiso `VER_TODAS_CAJAS` (OR entre ambos códigos de usuario).
- Control `Cb_Usuario` pasa de SELECT estático (`COD_TIPO_CONTROL` 15) a SELECT AJAX
  (`COD_TIPO_CONTROL` 17), con búsqueda asíncrona al tipear en vez de precarga completa.
- Checkbox nuevo "Incluir usuarios dados de baja", visible solo cuando el permiso
  `VER_TODAS_CAJAS` resuelto da 1. Al tildarlo, el combo permite elegir usuarios de baja; al
  destildarlo, se limpia cualquier selección de un usuario de baja.
- Ajustes en `FORM_SCRIPTS` de `ConsultaCaja` para adaptar el combo a la API de SELECT AJAX
  (`SelectJKMT()`), reconstruir el título del reporte sin depender de `option:selected`, y corregir
  una validación de presencia del combo que hoy no valida nada.
- **BREAKING** (interno al formulario, no a consumidores externos): `Cb_Usuario` deja de ser un
  `<select>` con `<option>`; cualquier código que dependiera de esa estructura HTML deja de
  funcionar (ya cubierto en el punto anterior).

## Capabilities

### New Capabilities

- `consulta_caja/cajas-usuarios-dados-de-baja`: permitir, detrás de un checkbox opt-in visible solo
  para quien tiene `VER_TODAS_CAJAS`, incluir usuarios dados de baja en la búsqueda AJAX de
  `Cb_Usuario` y consultar sus cajas.

### Modified Capabilities

(ninguna — `ConsultaCaja` no tiene specs previas archivadas en `openspec/specs/`; el capability de
arriba nace nuevo en este change.)

## Impact

- **Código/formulario afectado**: `ConsultaCaja` (`COD_PROCESO_SISTEMA` 1111210224,
  `abm/ConsultaCaja`). Control `Cb_Usuario` (`COD_PROCESO_SISTEMA_CONTROL` 111121572), nuevo control
  CHECK dentro del DIV 111121573, y `FORM_SCRIPTS` (funciones `CargarUsuarios()`,
  `BT_Actualizar_Click`, `Previsualizar_ConsultaCaja`; `CargarDdl()` queda sin uso, ya estaba
  duplicada).
- **Tools MCP para el cambio estructural**: `modificar_control` (tipo y dataset de `Cb_Usuario`),
  `crear_control` (checkbox nuevo), y edición directa del `.js` en `eventos/` para los puntos de
  `FORM_SCRIPTS` que rompe el pasaje a AJAX. `compilar_y_previsualizar` obligatorio después de los
  cambios estructurales.
- **Cambios de BD**: sí — SP nuevo `PROC_GET_USUARIOS_CONSULTA_CAJA`. Script pendiente en
  `db-scripts/consulta_caja/pendientes/`, requiere confirmación explícita del desarrollador antes de
  ejecutarse. No se modifica ningún objeto existente (`PROC_GET_USUARIOS_ACTIVOS` y
  `PROC_GET_CONSULTA_CAJA` quedan intactos — ver Fuera de alcance en la tarea de origen).
- **Dependencias nuevas a declarar en `dependencias.json`**: el nuevo SP se expone detrás de un
  webservice nuevo (a definir su naming siguiendo `jk3-javascript-conventions` al implementar) que
  hay que linkear al formulario — no hay dependencia previa que reemplazar, ya que
  `PROC_GET_USUARIOS_ACTIVOS`/`PROC_GET_USUARIO_X_COD` no se tocan y sus webservices actuales quedan
  sin uso en este formulario puntual (se evalúa al implementar si conviene deslinkearlos).
