# cajas-usuarios-dados-de-baja Specification

## Purpose

Permitir que un usuario con permiso `VER_TODAS_CAJAS` consulte las cajas de usuarios dados de baja
en `ConsultaCaja`, sin afectar a quienes no tienen ese permiso ni a otros formularios que listan
usuarios activos.

## Requirements

### Requirement: Resolución de usuarios y permiso en un único stored procedure
El sistema SHALL resolver, en una sola llamada a `PROC_GET_USUARIOS_CONSULTA_CAJA`, tanto la lista
de usuarios candidatos para `Cb_Usuario` como el permiso `VER_TODAS_CAJAS` (OR entre
`COD_USUARIO_LOGUEADO` y `COD_USUARIO_CAJA`).

#### Scenario: Usuario sin permiso VER_TODAS_CAJAS en ninguno de los dos códigos
- **WHEN** `PROC_GET_USUARIOS_CONSULTA_CAJA` se invoca con `COD_USUARIO_LOGUEADO` y
  `COD_USUARIO_CAJA` sin `VER_TODAS_CAJAS = 1` en ninguno de los dos
- **THEN** devuelve únicamente la fila correspondiente al usuario propio, con
  `VER_TODAS_CAJAS_RESUELTO = 0`, e ignora el valor recibido en `INCLUIR_BAJAS`

#### Scenario: Usuario con permiso VER_TODAS_CAJAS, sin incluir bajas
- **WHEN** `PROC_GET_USUARIOS_CONSULTA_CAJA` se invoca con `VER_TODAS_CAJAS = 1` resuelto y
  `INCLUIR_BAJAS = 0`
- **THEN** devuelve todos los usuarios con `FECHA_BAJA >= 'TODAY' OR FECHA_BAJA IS NULL` (mismo
  criterio que `PROC_GET_USUARIOS_ACTIVOS`), ordenados por `ALIAS`, con `VER_TODAS_CAJAS_RESUELTO = 1`

#### Scenario: Usuario con permiso VER_TODAS_CAJAS, incluyendo bajas
- **WHEN** `PROC_GET_USUARIOS_CONSULTA_CAJA` se invoca con `VER_TODAS_CAJAS = 1` resuelto y
  `INCLUIR_BAJAS = 1`
- **THEN** devuelve todos los usuarios sin filtrar por `FECHA_BAJA`, ordenados por `ALIAS`, con
  `VER_TODAS_CAJAS_RESUELTO = 1`

### Requirement: Checkbox opt-in para incluir usuarios de baja
El control `Cb_Usuario` de `ConsultaCaja` SHALL mostrar un checkbox "Incluir usuarios dados de baja"
únicamente cuando `VER_TODAS_CAJAS_RESUELTO = 1`, y SHALL usarlo para controlar el parámetro
`INCLUIR_BAJAS` del dataset AJAX del combo. El checkbox `Chk_IncluirBajas` SHALL ubicarse dentro del
bloque de filtros `CONTROL_FORM_111121573` por encima del combo `Cb_Usuario`, de modo que el usuario
lo vea antes de abrir el combo.

#### Scenario: Ubicación del checkbox respecto del combo
- **WHEN** `ConsultaCaja` se renderiza para un usuario con `VER_TODAS_CAJAS_RESUELTO = 1`
- **THEN** `Chk_IncluirBajas` aparece por encima de `Cb_Usuario` dentro del bloque de filtros
  `CONTROL_FORM_111121573`, y `Cb_Usuario` queda por encima de `Cb_Empresa` y de los radios
  `OP_Abierta` / `OP_Cerrada`

#### Scenario: Usuario sin permiso no ve el checkbox
- **WHEN** `ConsultaCaja` carga para un usuario con `VER_TODAS_CAJAS_RESUELTO = 0`
- **THEN** el checkbox "Incluir usuarios dados de baja" no se muestra —`CargarUsuarios` oculta su
  `.form-group` contenedor— y `Cb_Usuario` queda deshabilitado con el usuario propio preseleccionado,
  sin dejar un hueco por encima del combo

#### Scenario: Tildar el checkbox amplía la búsqueda
- **WHEN** un usuario con `VER_TODAS_CAJAS_RESUELTO = 1` tilda "Incluir usuarios dados de baja"
- **THEN** las búsquedas subsiguientes en `Cb_Usuario` incluyen usuarios con `FECHA_BAJA` vencida

#### Scenario: Destildar el checkbox limpia una selección de baja
- **WHEN** hay un usuario dado de baja seleccionado en `Cb_Usuario` y el checkbox "Incluir usuarios
  dados de baja" se destilda
- **THEN** la selección de `Cb_Usuario` se limpia (no queda un `COD_USUARIO` de baja seleccionado
  fuera del universo de búsqueda vigente)

### Requirement: Consulta de cajas de un usuario dado de baja
El sistema SHALL permitir seleccionar un usuario dado de baja en `Cb_Usuario` (cuando el checkbox
está tildado) y traer sus movimientos de caja igual que para un usuario activo.

#### Scenario: Consultar cajas de un usuario de baja
- **WHEN** un usuario con permiso selecciona un usuario dado de baja en `Cb_Usuario` y presiona
  "Actualizar"
- **THEN** la grilla de `ConsultaCaja` trae los movimientos de caja de ese usuario mediante
  `PROC_GET_CONSULTA_CAJA`, sin cambios respecto al comportamiento con un usuario activo

#### Scenario: Título del reporte con usuario de baja
- **WHEN** se previsualiza el reporte `CR_ConsultaCaja_JK3` con un usuario de baja seleccionado
- **THEN** `Previsualizar_ConsultaCaja` arma `T_TITULO` con el `ALIAS` del usuario seleccionado,
  obtenido de la respuesta del SELECT AJAX (no de `option:selected`)

### Requirement: No degradar formularios que consumen PROC_GET_USUARIOS_ACTIVOS
El sistema SHALL dejar `PROC_GET_USUARIOS_ACTIVOS` y `PROC_GET_CONSULTA_CAJA` sin modificar, de
forma que ningún otro proceso consumidor de `PROC_GET_USUARIOS_ACTIVOS` cambie de comportamiento.

#### Scenario: Otro formulario sigue viendo solo usuarios activos
- **WHEN** un formulario distinto de `ConsultaCaja` (por ejemplo `ArqueoCaja` o
  `asignacion_procesos_usuarios`) invoca `PROC_GET_USUARIOS_ACTIVOS`
- **THEN** el resultado es idéntico al que devolvía antes de este change
