**Ticket JKmate:** #75101 -- Al cerrar una caja el reporte muestra un N° de sesión en vez del N° de caja

## Why

Al confirmar el cierre en **Cierre Caja Jk3** (`1111210249`, `abm/CierreCaja`) se imprime
`CR_ConsultaCaja_JK3` con el título fijo `"Consulta de Caja, sesión: 2121 para Usuario: " + _usuario.ALIAS`:
el `2121` está escrito a mano en `btnAceptar_Click` y el usuario es quien opera, no la caja. Además, el
subtítulo formatea `HORA_APERTURA` (entero en segundos desde medianoche) con `moment(...)`, que lo toma
como milisegundos y muestra una hora de apertura falsa (p. ej. `21:00:32`, posterior al cierre). Los
usuarios de OASIS NORTE (y MAIPU) tienen que volver a **Consulta de Caja JK3** (`1111210224`) y reimprimir
para tener el N° de caja correcto. Validación de la necesidad:
`docs/explorations/75101-cierre-caja-nro-caja-vs-sesion-validacion.md`.

## What Changes

- Nuevo SP de solo lectura `PROC_GET_NRO_CAJA_X_MOV` que, dado el `COD_MOVIMIENTO` de una cuenta de
  la caja (`MOVIMIENTOS_CAJAS`), devuelve `NUMERO_CAJA` y el alias del usuario de caja
  (`USUARIOS.ALIAS`), con el contrato `RESULTADO`/`MENSAJE_ERROR`.
- Nuevo webservice homónimo `PROC_GET_NRO_CAJA_X_MOV`, linkeado a `1111210249`.
- En `FORM_SCRIPTS` de `1111210249`, `btnAceptar_Click`, después de `PROC_SET_CERRAR_CAJAS`:
  - `T_TITULO` = `"Consulta de Caja, sesión: " + NUMERO_CAJA + " para Usuario: " + <alias de la caja>`,
    igual que lo arma `Previsualizar_ConsultaCaja` en `1111210224`.
  - `T_SUB_TITULO`: la hora de apertura se formatea como entero en segundos → `HH:mm:ss`.
  - Si el SP no devuelve datos, el reporte sale igual, sin número inventado (no se bloquea el cierre ya
    realizado).
- Sin cambios en `PROC_SET_CERRAR_CAJAS`, `CONSULTA_CERRAR_CUENTAS_CAJA`, `PROC_GET_CONSULTACAJA_JK3` ni
  en el reporte `CR_ConsultaCaja_JK3`.

## Capabilities

### New Capabilities
- `cierre_caja/reporte-cierre-caja`: encabezado del reporte que se emite automáticamente al cerrar la
  caja (N° de caja, usuario de caja y horas de apertura/cierre) coincidente con el de Consulta de Caja.

### Modified Capabilities
- (ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1111210249-*` (Cierre Caja Jk3; hoy **no está
  montado** en esta instancia), evento de formulario `FORM_SCRIPTS` (tipo 1030), función
  `btnAceptar_Click`. Solo se modifica el JS de un evento existente.
- **Tools MCP**: `tomar_formulario_inspeccion` (montar el formulario), `crear_webservice_desde_procedure`
  (alta + link del webservice), `compilar_y_previsualizar`. Sin cambios de controles ni grillas.
- **Cambios de BD**: un SP nuevo (`CREATE`), sin cambios de esquema ni de objetos existentes →
  `db-scripts/cierre_caja/pendientes/PROC_GET_NRO_CAJA_X_MOV.sql`. No aplica `JKMT_DONDE_SE_USA` (no se
  modifica ningún objeto existente).
- **Dependencias nuevas**: webservice `PROC_GET_NRO_CAJA_X_MOV` en `dependencias/dependencias.json` de
  `1111210249` (queda declarado al linkearlo).
- **Clientes**: el arreglo llega a todas las cajas que usen `1111210249` (OASIS y MAIPU incluidos); el
  despliegue a bases de cliente es fuera de este flujo (`db-scripts` solo se aplica en DESARROLLO).
