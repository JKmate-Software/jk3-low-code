# Spec Delta

## ADDED Requirements

### Requirement: Registro automático de modificaciones en Futuro
Con `PRJ_FUTURO`, cuando Generar Certificado termina bien sobre una afiliación existente (`EDICION`), también en renovación, el sistema SHALL grabar sin intervención del usuario un mensaje en `MENSAJES_CLIENTES` vía `PROC_AGREGAR_MENSAJE_JK3_FUT` (`FUENTE` = 'CLIENTES'): cliente titular de la afiliación, `COD_CATEGORIA_MENSAJE` = 0 (SISTEMA), `COD_USUARIO` logueado y `COD_CONFIGURACION`. El panel `PANEL_DATOS_MODIF` MUST NOT mostrarse.

#### Scenario: Generar Certificado sobre afiliación existente
- **WHEN** con `PRJ_FUTURO` el usuario modifica una afiliación existente y Generar Certificado termina bien
- **THEN** queda una fila nueva en `MENSAJES_CLIENTES` con `COD_CATEGORIA_MENSAJE` = 0, el usuario logueado, el `COD_CONFIGURACION` de la afiliación y un texto que dice que se modificó la afiliación N° `COD_CONFIGURACION`, visible en la solapa Observaciones del cliente

#### Scenario: Renovación
- **WHEN** con `PRJ_FUTURO` el usuario genera el certificado con renovación sobre una afiliación existente y termina bien
- **THEN** se graba el mismo mensaje

#### Scenario: Alta nueva
- **WHEN** con `PRJ_FUTURO` se genera el certificado de una solicitud nueva (sin `EDICION`)
- **THEN** no se graba mensaje de modificación

#### Scenario: Guardado fallido
- **WHEN** Generar Certificado se corta antes de terminar, por ejemplo con `PROC_GUARDAR_CUOPER_DE_TEMPO` y `RESULTADO` distinto de 1
- **THEN** no se graba mensaje

#### Scenario: Falla la grabación del mensaje
- **WHEN** `PROC_AGREGAR_MENSAJE_JK3_FUT` falla o no devuelve filas
- **THEN** la afiliación queda guardada y se muestra un `BSAlert` avisando que no se pudo registrar la modificación

#### Scenario: Sin datos del usuario
- **WHEN** con `PRJ_FUTURO` el usuario carga una afiliación existente
- **THEN** no se le piden Causa ni N° Pedido y `PANEL_DATOS_MODIF` sigue oculto

#### Scenario: Plenitud sin cambios
- **WHEN** con `PRJ_PLENITUD` se genera el certificado
- **THEN** se registra en `LOG_MODIF_CONFIGS` como hasta ahora y no se graba este mensaje
