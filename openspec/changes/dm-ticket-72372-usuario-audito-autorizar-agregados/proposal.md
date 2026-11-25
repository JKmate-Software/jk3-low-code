**Ticket JKmate:** #72372 -- Ajuste en auditoría de contratos

## Why

Plenitud necesita saber quién audita cada contrato, pero en `CONFIG_CUOTAS_PERIODICAS` los campos
`COD_USUARIO_AUDITO` y `FECHA_HORA_AUDITO` nunca se graban (0 filas en plenitud-test sobre ~17.000
pre-configuraciones aprobadas). La auditoría se hace en el formulario "Autorizar Agregados"
(`abm/AutorizarVentaTemporal`), cuyo botón Autorizar aprueba con `PROC_CONFIR_VENTA_PRE_CONFIG`, un SP
compartido que no recibe el usuario.

## What Changes

- Nuevo SP `PROC_SET_AUDITOR_CONFIG(P_COD_CONFIGURACION, P_COD_USUARIO)` que registra en
  `CONFIG_CUOTAS_PERIODICAS` el usuario auditor y la fecha/hora de auditoría, con contrato
  `RESULTADO`/`MENSAJE_ERROR`.
- Nuevo webservice homónimo `PROC_SET_AUDITOR_CONFIG`, linkeado al formulario 100841144.
- El evento `BTNAUTORIZAR_CLICK` lo invoca con el usuario de sesión (`_cod_usuario`) cuando
  `configVentaPreConfig` devuelve `RESULTADO == 1`.
- **No** se modifica `PROC_CONFIR_VENTA_PRE_CONFIG` ni el webservice `configVentaPreConfig`.

Fuera de alcance: el formulario "Modificar contratos" (`insertarDefinitivamenteBeneficiarios`), completar
los contratos ya aprobados (no existe el dato del auditor: `PRE_CONFIG_PENDIENTES.COD_USUARIO` es el
vendedor) y `PRE_CONFIG_PENDIENTES.FECHA_HORA_APROBADO`.

## Capabilities

### New Capabilities
- `AutorizarVentaTemporal/registro-auditor-contrato`: autorización (auditoría) de contratos pre-configurados en "Autorizar
  Agregados", con registro del usuario auditor.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Formulario**: `JK3-ADA/Forms/100841144-AutorizarVentaTemporal/` — evento
  `eventos/100841144-100841924-BTNAUTORIZAR_CLICK.js` (evento existente: se edita el `.js` con el código
  completo). Sin cambios de controles.
- **Tools MCP**: `crear_webservice_desde_procedure` (crea y linkea `PROC_SET_AUDITOR_CONFIG` a
  100841144), `compilar_y_previsualizar`.
- **BD**: SP nuevo `PROC_SET_AUDITOR_CONFIG` (`db-scripts/AutorizarVentaTemporal/pendientes/01-proc-set-auditor-config.sql`).
  Sin cambios de esquema: las columnas `COD_USUARIO_AUDITO` (`T_CLAVE_UNICA`) y `FECHA_HORA_AUDITO`
  (`TIMESTAMP`) ya existen.
- **Dependencias**: `PROC_SET_AUDITOR_CONFIG` se suma a `dependencias/dependencias.json` (lo linkea la
  propia tool).
- **Objetos existentes modificados**: ninguno, así que no hay consumidores afectados.
  `PROC_CONFIR_VENTA_PRE_CONFIG` se deja intacto a propósito: lo usan además "Modificar contratos" y los
  pasos finales del CRM (`crm_paso6`, `sf_paso6`, `vss_paso5`, `cotizador_paso_4`), donde quien guarda es
  el vendedor, no un auditor.
