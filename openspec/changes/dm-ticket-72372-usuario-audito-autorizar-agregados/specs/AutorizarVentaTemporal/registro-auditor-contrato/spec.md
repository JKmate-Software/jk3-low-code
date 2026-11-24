## Purpose

Autorización (auditoría) de contratos pre-configurados desde el formulario "Autorizar Agregados"
(`abm/AutorizarVentaTemporal`), dejando registrado qué usuario auditó cada contrato y cuándo.

## ADDED Requirements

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

### Requirement: Los demás circuitos de aprobación no cambian
La aprobación desde "Modificar contratos" y desde los pasos finales del CRM (`crm_paso6`, `sf_paso6`,
`vss_paso5`, `cotizador_paso_4`) SHALL seguir comportándose igual: `PROC_CONFIR_VENTA_PRE_CONFIG` y sus
webservices no se modifican.

#### Scenario: Guardado final desde el CRM
- **WHEN** un vendedor guarda un contrato con `ws_crm_guardar_contrato_final` desde un paso final del CRM
- **THEN** `COD_USUARIO_AUDITO` no se completa (no es una auditoría) y el comportamiento es el mismo que antes del change
