# AutorizarVentaTemporal/registro-auditor-contrato Specification

## Purpose

Autorización (auditoría) de contratos pre-configurados desde el formulario "Autorizar Agregados"
(`abm/AutorizarVentaTemporal`), dejando registrado qué usuario auditó cada contrato y cuándo.

## Requirements

### Requirement: Registrar el usuario auditor al autorizar un contrato
Cuando un usuario autoriza un contrato con el botón `BTNAUTORIZAR` y el webservice `configVentaPreConfig`
devuelve `RESULTADO == 1`, el evento `BTNAUTORIZAR_CLICK` SHALL invocar el webservice
`PROC_SET_AUDITOR_CONFIG` con `P_COD_CONFIGURACION` = valor de `#COD_CONFIGURACION_SEL` y
`P_COD_USUARIO` = usuario de sesión (`_cod_usuario`), de modo que en `CONFIG_CUOTAS_PERIODICAS` queden
`COD_USUARIO_AUDITO` = ese usuario y `FECHA_HORA_AUDITO` = fecha y hora del servidor.

#### Scenario: Autorización exitosa registra auditor
- **WHEN** el usuario selecciona un contrato en "Autorizar Agregados", pulsa `BTNAUTORIZAR`, confirma y `configVentaPreConfig` devuelve `RESULTADO == 1`
- **THEN** la fila de `CONFIG_CUOTAS_PERIODICAS` con ese `COD_CONFIGURACION` tiene `COD_USUARIO_AUDITO` igual al usuario logueado y `FECHA_HORA_AUDITO` no nula

#### Scenario: Autorización fallida no registra auditor
- **WHEN** `validarPreConfig` devuelve `VALIDO != 1` o `configVentaPreConfig` no devuelve `RESULTADO == 1`
- **THEN** `PROC_SET_AUDITOR_CONFIG` no se invoca y `COD_USUARIO_AUDITO`/`FECHA_HORA_AUDITO` no cambian

#### Scenario: Falla al registrar el auditor no deshace la autorización
- **WHEN** la autorización fue exitosa pero `PROC_SET_AUDITOR_CONFIG` devuelve `RESULTADO = 0` o el webservice falla
- **THEN** el formulario muestra con `BSAlert` un aviso de que el contrato quedó autorizado pero no se pudo registrar el auditor (con el `MENSAJE_ERROR` si lo hay), y el resto del flujo (mensaje de éxito, limpieza de grillas, correo/anexo) sigue igual

### Requirement: Validación del SP PROC_SET_AUDITOR_CONFIG
`PROC_SET_AUDITOR_CONFIG` SHALL devolver `RESULTADO = 0` con `MENSAJE_ERROR` descriptivo, sin modificar
datos, cuando `P_COD_CONFIGURACION` o `P_COD_USUARIO` son nulos o cuando no existe una fila de
`CONFIG_CUOTAS_PERIODICAS` con ese `COD_CONFIGURACION`; en caso contrario SHALL actualizar
`COD_USUARIO_AUDITO` y `FECHA_HORA_AUDITO` y devolver `RESULTADO = 1`.

#### Scenario: Parámetros nulos
- **WHEN** se ejecuta `PROC_SET_AUDITOR_CONFIG` con `P_COD_USUARIO` nulo
- **THEN** devuelve `RESULTADO = 0` y `MENSAJE_ERROR` indicando el parámetro faltante, sin cambios en `CONFIG_CUOTAS_PERIODICAS`

#### Scenario: Configuración inexistente
- **WHEN** se ejecuta `PROC_SET_AUDITOR_CONFIG` con un `P_COD_CONFIGURACION` que no existe en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** devuelve `RESULTADO = 0` y `MENSAJE_ERROR` indicando que la configuración no existe

#### Scenario: Registro correcto
- **WHEN** se ejecuta `PROC_SET_AUDITOR_CONFIG` con un `P_COD_CONFIGURACION` existente y un `P_COD_USUARIO` válido
- **THEN** devuelve `RESULTADO = 1` y la fila queda con `COD_USUARIO_AUDITO = P_COD_USUARIO` y `FECHA_HORA_AUDITO = CURRENT_TIMESTAMP`

### Requirement: Mostrar el auditor en la grilla de Autorizar Agregados
La grilla `TITULARES` de "Autorizar Agregados" SHALL mostrar, por contrato, la columna "Fecha y hora Audit"
(`FECHA_HORA_AUDITO` de `CONFIG_CUOTAS_PERIODICAS`, formato `DD/MM/YYYY HH:mm`) y, como última columna,
"Usuario Audito" (`USUARIO_AUDITO`: `USUARIOS.NOMBRE` de `COD_USUARIO_AUDITO`), ambas devueltas por
`PROC_BUSCAR_CERT_TEMP`. La columna de `PRE_CONFIG_PENDIENTES.FECHA_HORA_AUDITORIA` SHALL titularse
"Fecha envío a auditoría". La columna `COD_CLIENTE` SHALL quedar oculta, conservando el dato en la fila.

#### Scenario: Contrato auditado desde el formulario
- **WHEN** se buscan contratos y uno fue aprobado desde "Autorizar Agregados" después de este change
- **THEN** su fila muestra en "Fecha y hora Audit" la fecha y hora de auditoría (`DD/MM/YYYY HH:mm`) y en "Usuario Audito" el nombre del usuario que lo autorizó

#### Scenario: Contrato sin auditor registrado
- **WHEN** un contrato está en estado Auditoria, o fue aprobado antes de este change
- **THEN** "Fecha y hora Audit" y "Usuario Audito" se ven vacías, sin errores

#### Scenario: Fecha de envío a auditoría
- **WHEN** se muestra la grilla
- **THEN** la columna con `FECHA_HORA_AUDITORIA` se titula "Fecha envío a auditoría" y conserva sus datos

#### Scenario: COD_CLIENTE oculto sigue disponible
- **WHEN** el usuario selecciona una fila de la grilla
- **THEN** la columna `COD_CLIENTE` no se ve, pero `#COD_CLIENTE_SEL` se carga igual que antes

#### Scenario: Exportación
- **WHEN** el usuario exporta la grilla con `BTN_EXPORTAR`
- **THEN** el CSV incluye `Fecha_Hora_Audit` y `Usuario_Audito` y ya no incluye `Ult_Resul_Auditoria`

#### Scenario: Encabezados del CSV legibles y en el orden de la grilla
- **WHEN** el usuario exporta la grilla con `BTN_EXPORTAR` en una instalación sin `PRJ_FUTURO`
- **THEN** ningún encabezado sale con el nombre crudo del SP en mayúsculas: las columnas son, en orden, `Solicitud`, `Cliente`, `Estado`, `Tipo_Autorizacion`, `Nro_Documento`, `Fecha_Contrato`, `Fecha_Agregado`, `Fecha_Envio_Auditoria`, `Fecha_Hora_Devolucion`, `Empresa_Convenio`, `Fecha_Hora_Aprobacion`, `ResponsablePago`, `Zona_Cobranza`, `Vendedor`, `Sucursal`, `Estado_Deuda`, `Equipo`, `Gerencia`, `Fecha_Hora_Audit`, `Usuario_Audito`

#### Scenario: Exportar no altera la grilla
- **WHEN** el usuario exporta y después selecciona una fila de la grilla
- **THEN** la fila conserva todos sus datos (p. ej. `#COD_CLIENTE_SEL` se carga igual que antes de exportar)

### Requirement: Los demás circuitos de aprobación no cambian
La aprobación desde "Modificar contratos" y desde los pasos finales del CRM (`crm_paso6`, `sf_paso6`,
`vss_paso5`, `cotizador_paso_4`) SHALL seguir comportándose igual: `PROC_CONFIR_VENTA_PRE_CONFIG` y sus
webservices no se modifican.

#### Scenario: Guardado final desde el CRM
- **WHEN** un vendedor guarda un contrato con `ws_crm_guardar_contrato_final` desde un paso final del CRM
- **THEN** `COD_USUARIO_AUDITO` no se completa (no es una auditoría) y el comportamiento es el mismo que antes del change
