# consulta_llamadas_cc/conversion-llamada-baja-solicitud-ss Specification

## Purpose

Al convertir una llamada de call center en servicio de sepelio, dar de baja automáticamente la solicitud de servicio
social (`CONFIG_CUOTAS_PERIODICAS`) que queda sin integrantes activos, y permitir completar la conversión desde el modal
de titular nuevo de `abm/consulta_llamadas_cc`.

## Requirements

### Requirement: Baja automática de la solicitud sin integrantes activos
Al convertir una llamada con solicitud de servicio social asociada (`CALL_CENTER_LLAMADAS.COD_CONFIGURACION_SS`,
`COD_CLIENTE_SS` y `ORDEN_SS` informados), `PROC_LLAMADA_A_SERVICIO_SEP` SHALL, después de dar de baja al integrante
fallecido, dar de baja la cabecera `CONFIG_CUOTAS_PERIODICAS` si ningún registro de `CONFIG_CUOTA_PER_CLIENTES` de esa
configuración queda con `FECHA_SALIDA` nula. La baja MUST registrar `COD_ESTADO_DEUDA` = valor de la macro `SOLEDOBAJA`
de `CONFIGURACION_GENERAL`, `FECHA_BAJA` = la mayor `FECHA_SALIDA` de los integrantes de la configuración y
`COD_USUARIO_BAJA` = `COD_USUARIO_ENT` de la conversión.

#### Scenario: Único integrante activo, que es el titular
- **WHEN** se convierte una llamada cuyo afiliado (`COD_CLIENTE_SS`/`ORDEN_SS`) es el único integrante activo de la
  configuración `COD_CONFIGURACION_SS`, con `SOLEDOBAJA` configurada en un estado inactivo
- **THEN** `CONFIG_CUOTA_PER_CLIENTES` del afiliado queda con `FECHA_SALIDA` = `FECHA_DECESO` y motivo `CCPC_FAL`
- **AND** `CONFIG_CUOTAS_PERIODICAS` queda con `COD_ESTADO_DEUDA` = `SOLEDOBAJA`, `FECHA_BAJA` = `FECHA_DECESO` (la mayor
  `FECHA_SALIDA`) y `COD_USUARIO_BAJA` = usuario que convierte
- **AND** se genera el servicio de sepelio y la llamada queda en `ESTADO_LLAMADA` = 'Conv.a Servicio'

#### Scenario: Quedan otros integrantes activos
- **WHEN** se convierte una llamada cuyo afiliado no es el único integrante activo de la configuración
- **THEN** solo se da de baja al afiliado y `CONFIG_CUOTAS_PERIODICAS` conserva su `COD_ESTADO_DEUDA`, `FECHA_BAJA` y
  `COD_USUARIO_BAJA`

#### Scenario: Llamada sin solicitud de servicio social
- **WHEN** se convierte una llamada sin `COD_CONFIGURACION_SS`
- **THEN** la conversión funciona igual que antes y no se lee ni se exige `SOLEDOBAJA`

#### Scenario: Solicitud ya dada de baja
- **WHEN** la configuración `COD_CONFIGURACION_SS` ya tiene `FECHA_BAJA` informada
- **THEN** la cabecera no se modifica

### Requirement: Validación de la macro SOLEDOBAJA antes de convertir
Cuando la conversión vaya a dejar la configuración sin integrantes activos, `PROC_LLAMADA_A_SERVICIO_SEP` SHALL validar,
antes de crear el extinto, el servicio o cualquier otro registro, que `SOLEDOBAJA` exista con un valor que corresponda a
un `ESTADOS_DEUDAS` con `ACTIVA = 0`. Si no se cumple, MUST devolver `COD_ERROR = -17` y un `MSG_ERROR_OS` que indique
que falta configurar el estado de baja de la solicitud, sin grabar nada, y `abm/consulta_llamadas_cc` MUST mostrar ese
mensaje con `BSAlert`.

#### Scenario: Macro sin configurar y solicitud que queda sin integrantes
- **WHEN** se convierte una llamada cuyo afiliado es el único integrante activo y `SOLEDOBAJA` no existe, no tiene valor
  o apunta a un estado con `ACTIVA = 1`
- **THEN** `Insertar_Llamada_a_Ser_Sep` devuelve `COD_ERROR = -17` con el mensaje de configuración faltante
- **AND** no se crean `EXTINTOS`, `SERVICIO_SEPELIO` ni artículos, y la llamada conserva su `ESTADO_LLAMADA`
- **AND** el formulario muestra el `MSG_ERROR_OS` en un `BSAlert` en lugar del mensaje de servicio generado

#### Scenario: Macro sin configurar y solicitud que conserva integrantes
- **WHEN** se convierte una llamada cuyo afiliado no es el único integrante activo y `SOLEDOBAJA` no está configurada
- **THEN** la conversión se completa normalmente

### Requirement: Errores de la conversión visibles al usuario
Los 7 callbacks de éxito de `Insertar_Llamada_a_Ser_Sep` en `FORM_SCRIPTS` de `abm/consulta_llamadas_cc`
(`insertarLlamadaModal` y los 6 de `logicaConvertir`) SHALL revisar `COD_ERROR` de la respuesta mediante
`mostrarResultadoConversion(resultados)`: con `COD_ERROR` informado MUST mostrar `MSG_ERROR_OS` (o un texto genérico con
el código, si viene vacío) en un `BSAlert` y no mostrar el mensaje de éxito; sin `COD_ERROR`, MUST mantener el
comportamiento actual (alerta con `CODIGO_SER_SEP` y `buscarLlamadas()`). Sus callbacks de error MUST usar `BSAlert`.

#### Scenario: Conversión con error del SP
- **WHEN** `PROC_LLAMADA_A_SERVICIO_SEP` devuelve cualquier `COD_ERROR` (por ejemplo -15 o -17)
- **THEN** se muestra el error y no aparece "Se genero el servicio sepelio exitosamente con nro: undefined"

#### Scenario: Conversión exitosa
- **WHEN** `PROC_LLAMADA_A_SERVICIO_SEP` no devuelve `COD_ERROR`
- **THEN** se muestra "Se genero el servicio sepelio exitosamente con nro: <CODIGO_SER_SEP>" y se refresca la lista de
  llamadas

### Requirement: Conversión desde el modal de titular nuevo
El click del control 100382891 "Actualizar y convertir" (modal `MODTIT`) SHALL enviar a `Set_Cliente_Nuevo_SS_Llamada` y
a `logicaConvertir` el código de la llamada seleccionada, que `convertirLlamada()` guarda en el hidden `#lblCodLLamada` al
abrir el modal, y MUST informar errores con `BSAlert`.

#### Scenario: Fallece el titular y se elige titular nuevo
- **WHEN** en el modal `MODTIT` se selecciona en `GRIDTIT` un integrante distinto del titular y se pulsa "Actualizar y
  convertir"
- **THEN** `CALL_CENTER_LLAMADAS.COD_CLIENTE_NUEVO_SS` de esa llamada queda con el integrante elegido
- **AND** la conversión se completa: se genera el servicio de sepelio con su número y, si la llamada tiene
  `ES_TITULAR_SS = 1`, `PROC_CAMBIO_TIT_CONFIG` pasa `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` al titular nuevo

#### Scenario: Error del webservice de titular nuevo
- **WHEN** `Set_Cliente_Nuevo_SS_Llamada` falla
- **THEN** el error se muestra con `BSAlert` (no con `alert()`) y no se intenta convertir
