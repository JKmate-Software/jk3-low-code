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
- **Ampliación (pedido del cliente en el ticket, 2026-11-25): mostrar el auditor en la grilla TITULARES.**
  - `PROC_BUSCAR_CERT_TEMP` (webservice `buscarCertificadoTemporal`) devuelve dos salidas nuevas:
    `FECHA_HORA_AUDITO` y `USUARIO_AUDITO` (nombre en `USUARIOS`), leídas de `CONFIG_CUOTAS_PERIODICAS`.
  - La columna "Fecha hora auditoria" (`FECHA_HORA_AUDITORIA`, cuándo el contrato entró a Auditoria) pasa a
    titularse **"Fecha envío a auditoría"**.
  - La columna "Ult. Resul. Auditoria" (`ULTRESULTADO`, siempre vacía: ningún SP la devuelve) pasa a
    `FECHA_HORA_AUDITO` / **"Fecha y hora Audit"**.
  - La columna `COD_CLIENTE` se oculta (sigue en los datos de la fila) y se agrega al final la columna
    `USUARIO_AUDITO` / **"Usuario Audito"**.
  - El export CSV (`BTN_EXPORTAR_CLICK`) reemplaza `Ult_Resul_Auditoria` por `Fecha_Hora_Audit` y
    `Usuario_Audito`.
  - **Ampliación (pedido del desarrollador, 2026-11-25):** el CSV sale con todos los encabezados legibles y
    en el orden de la grilla. Antes `SUCURSAL`, `TIPO_AUTORIZACION`, `NOMBRE_EMPRESA_CONTRATO_SS` y
    `FECHA_HORA_AUDITORIA`/`DEVUELTO`/`APROBADO` salían con el nombre crudo del SP (en mayúsculas). Ahora
    pasan a `Sucursal`, `Tipo_Autorizacion`, `Empresa_Convenio`, `Fecha_Envio_Auditoria`,
    `Fecha_Hora_Devolucion` y `Fecha_Hora_Aprobacion`. Con `PRJ_FUTURO` se siguen omitiendo, como antes.
    Además, la fila del CSV se arma en un objeto aparte: el código anterior borraba campos de las filas de
    la propia grilla (p. ej. `COD_CLIENTE`, `COD_CONFIGURACION`) al exportar.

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
- **Objetos existentes modificados**: `PROC_BUSCAR_CERT_TEMP` (solo se agregan campos de resultado).
  Consumidores según `JKMT_DONDE_SE_USA`: webservice `buscarCertificadoTemporal` →
  `abm/AutorizarVentaTemporal` (`CONTROL_FORM_100841909_CLICK`), riesgo BAJO (agregar campo de resultado).
  `PROC_CONFIR_VENTA_PRE_CONFIG` se deja intacto a propósito: lo usan además "Modificar contratos" y los
  pasos finales del CRM (`crm_paso6`, `sf_paso6`, `vss_paso5`, `cotizador_paso_4`), donde quien guarda es
  el vendedor, no un auditor.
- **Ampliación grilla**: BD `db-scripts/AutorizarVentaTemporal/pendientes/02-proc-buscar-cert-temp.sql` (con
  respaldo en `rollback/02-proc-buscar-cert-temp-rollback.sql`); columnas de la grilla `TITULARES`
  (`CONTROL_GRID_100841912_26`, `_30`, `_31` y una nueva `USUARIO_AUDITO`); eventos
  `eventos/100841144-100841909-CONTROL_FORM_100841909_CLICK.js` y
  `eventos/100841144-11185190-BTN_EXPORTAR_CLICK.js`. La grilla es la misma para todos los clientes:
  ocultar `COD_CLIENTE` también aplica a los que no son Plenitud.
