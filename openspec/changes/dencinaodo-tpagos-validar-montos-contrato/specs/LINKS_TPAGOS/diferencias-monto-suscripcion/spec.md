# Spec Delta

## Purpose

Detecta los contratos cobrados por TPago cuyo importe ya no coincide con el monto que Bancard debita en la suscripción (el monto real, consultado a Bancard). Así se pueden corregir antes de que el cobro termine como pago parcial o como saldo a favor.

## ADDED Requirements

### Requirement: Universo de contratos cobrados por TPago
El listado SHALL tomar los contratos (`CONFIG_CUOTAS_PERIODICAS`) que tengan alguna cuota (`CUOTAS_PERIODICAS`) con `FECHA_CUOTA` dentro de los últimos `P_DIAS` días e imputada con un comprobante cuyo tipo tenga `TIPOS_COMPROBANTES.CODIGO = 'TPAGO'`. `P_DIAS` lo indica el usuario en `TXT_DIAS` (30 por defecto).

#### Scenario: Contrato con cuota reciente imputada por TPago
- **WHEN** el contrato tiene una cuota con `FECHA_CUOTA` dentro de los últimos `P_DIAS` días, imputada con un comprobante de tipo `TPAGO`
- **THEN** el contrato entra en el universo que evalúa `PROC_LIST_DIF_MONTOS_TPAGO`

#### Scenario: Contrato sin cobros TPago en el período
- **WHEN** ninguna cuota del contrato dentro de los últimos `P_DIAS` días está imputada con un comprobante de tipo `TPAGO`
- **THEN** el contrato no aparece en el listado

### Requirement: Suscripción vigente del cliente
La suscripción a comparar SHALL ser la vigente más reciente del cliente, vinculada por `LINKS_TPAGOS.NRO_DOCUMENTO = CLIENTES.NRO_DOCUMENTO`. Vigente significa `PERIODICIDAD = 1`, `FECHA_SUSCRIPCION` con valor y `FECHA_FIN >= CURRENT_DATE`. Más reciente es el de mayor `FECHA_HORA_CREADO` y, a igual fecha, el de mayor `COD_LINK_TPAGO`.

#### Scenario: Cliente con un link vigente
- **WHEN** el documento del cliente tiene un único link de suscripción vigente
- **THEN** la fila muestra el `LINK_ALIAS` de ese link, su monto en el sistema (`MONTO_LINK`) y el monto que Bancard debita (`MONTO_BANCARD`)

#### Scenario: Link no suscripto o vencido
- **WHEN** el único link del documento no tiene `FECHA_SUSCRIPCION` o tiene `FECHA_FIN` anterior a hoy
- **THEN** el contrato no aparece en el listado, porque no hay suscripción vigente que corregir

### Requirement: Solo se listan las diferencias
El listado SHALL mostrar solo las filas en que el monto que Bancard debita (`MONTO_BANCARD`) difiere de `CONFIG_CUOTAS_PERIODICAS.IMPORTE`, una por contrato. Nunca se compara contra el monto del sistema: sin monto de Bancard (sin consultar o consulta fallida) la fila se lista bloqueada, con `MONTO_BANCARD` y `DIFERENCIA` vacíos. Cada fila trae contrato, cliente, link, `IMPORTE_CONTRATO`, `MONTO_LINK` (sistema, informativo), `MONTO_BANCARD` y `DIFERENCIA` (`IMPORTE_CONTRATO - MONTO_BANCARD`).

#### Scenario: Monto distinto
- **WHEN** el contrato 143071 tiene `IMPORTE` 115.000 y Bancard informa que el link vigente `PAPMF76014` debita 105.000
- **THEN** la fila aparece con `DIFERENCIA` 10.000, aunque `LINKS_TPAGOS.MONTO` del sistema diga otro valor

#### Scenario: Monto igual
- **WHEN** el `IMPORTE` del contrato es igual al monto que Bancard debita
- **THEN** el contrato no aparece en el listado, aunque el monto del sistema sea distinto

### Requirement: Casos que no se pueden actualizar
Cada fila SHALL informar `CANT_LINKS_VIG`, `CANT_CONTRATOS_ACT`, `PERMITE_ACTUALIZAR` y `MOTIVO_BLOQUEO`. `PERMITE_ACTUALIZAR` vale 1 solo con un único link vigente, un único contrato activo (el de la fila, con `FECHA_BAJA` nula y `ESTADOS_DEUDAS.ACTIVA = 1`), importe mayor que 0 y el monto de Bancard bien consultado. Si no, vale 0 y `MOTIVO_BLOQUEO` dice por qué.

#### Scenario: Cliente con dos contratos y dos links
- **WHEN** el cliente 666301 tiene dos contratos activos y dos links de suscripción vigentes
- **THEN** sus filas aparecen con `PERMITE_ACTUALIZAR = 0`, y `MOTIVO_BLOQUEO` indica que hay más de un link vigente o más de un contrato activo

#### Scenario: Contrato dado de baja
- **WHEN** el contrato listado ya no está activo y el cliente no tiene ningún otro contrato activo
- **THEN** la fila aparece con `PERMITE_ACTUALIZAR = 0` y `MOTIVO_BLOQUEO` "El cliente no tiene un contrato activo"

#### Scenario: Contrato dado de baja con otro contrato activo
- **WHEN** el contrato listado ya no está activo y el cliente tiene otro contrato activo
- **THEN** la fila aparece con `PERMITE_ACTUALIZAR = 0` y `MOTIVO_BLOQUEO` "El contrato no esta activo (el cliente tiene otro contrato activo)", para que no se mande a Bancard el importe de un contrato dado de baja

#### Scenario: Caso unívoco
- **WHEN** el cliente tiene un solo link vigente y un solo contrato activo
- **THEN** la fila aparece con `PERMITE_ACTUALIZAR = 1` y `MOTIVO_BLOQUEO` vacío

### Requirement: Última actualización registrada
Cada fila SHALL mostrar `ULT_FECHA_ACT` y `ULT_ESTADO_ACT`, tomados del último intento registrado en `ACT_MONTOS_TPAGOS` para ese link. Si el link nunca se intentó actualizar, los dos quedan vacíos.

#### Scenario: Intento previo con error
- **WHEN** el último intento sobre el link quedó en `ERROR_API`
- **THEN** la fila sigue apareciendo, porque el monto no cambió, y muestra `ULT_ESTADO_ACT = ERROR_API` con su fecha

### Requirement: Pantalla del listado
La solapa "Diferencias de monto" (`TAB_DIF_MONTOS`) del formulario `abm/LINKS_TPAGOS` SHALL llenar la grilla `GRILLA_DIF_MONTOS` al pulsar `BTN_BUSCAR_DIF`, con el valor de `TXT_DIAS`. La solapa "Links" (`TAB_LINKS`) conserva todo lo que el formulario hacía antes del change. Cualquier error de la consulta se muestra con `BSAlert`. Un listado vacío es un resultado válido: indica que no hay diferencias.

#### Scenario: Búsqueda sin diferencias
- **WHEN** el usuario pulsa `BTN_BUSCAR_DIF` y `PROC_LIST_DIF_MONTOS_TPAGO` no devuelve filas
- **THEN** la grilla queda vacía y se informa que no hay diferencias en el período

#### Scenario: Días inválidos
- **WHEN** `TXT_DIAS` está vacío o no es un entero mayor que 0
- **THEN** no se consulta y se muestra con `BSAlert` que los días son obligatorios y deben ser mayores que 0

#### Scenario: Solapa Links sin cambios
- **WHEN** el usuario abre `abm/LINKS_TPAGOS`
- **THEN** la solapa `TAB_LINKS` muestra los mismos filtros, botones (`BTNBUSCAR`, Reintentar, Agregar, `BTN_EXPORTAR`) y `GRILLALINK` que antes, y la búsqueda, el detalle, la reversa, los reintentos y la generación de links funcionan igual

#### Scenario: La solapa nueva no consulta sola
- **WHEN** el usuario entra a `TAB_DIF_MONTOS` sin pulsar `BTN_BUSCAR_DIF`
- **THEN** `GRILLA_DIF_MONTOS` queda vacía y no se llama a `PROC_LIST_DIF_MONTOS_TPAGO`
### Requirement: Monto real consultado a Bancard
Cada vez que el usuario busca, la solapa SHALL consultar a Bancard, desde el servidor y sin bloquear la pantalla, el monto que debita cada suscripción candidata, y guardarlo en `BANCARD_MONTOS_TPAGOS` con la fecha y el resultado de la consulta. La grilla muestra enseguida lo último guardado y se vuelve a leer al terminar. Las suscripciones consultadas hace menos de 15 minutos no se vuelven a consultar.

#### Scenario: Consulta automática al buscar
- **WHEN** el usuario pulsa `BTN_BUSCAR_DIF`
- **THEN** la grilla se llena con lo último guardado, `LBL_CONSULTA_BANCARD` dice "Consultando los montos en Bancard...", y al terminar se recarga la grilla y el mensaje informa cuántos montos se consultaron y cuántos dieron error

#### Scenario: Monto todavía sin consultar
- **WHEN** una suscripción nunca se consultó a Bancard o su última consulta falló
- **THEN** su fila muestra `MONTO_BANCARD` y `DIFERENCIA` vacíos, `ESTADO_CONSULTA_BANCARD` con el motivo y `PERMITE_ACTUALIZAR = 0` con `MOTIVO_BLOQUEO` "Sin monto de Bancard (consulta: <estado>)", donde el estado es `NO CONSULTADO` o el de la última consulta

#### Scenario: Link sin suscriptores en Bancard
- **WHEN** Bancard no informa suscriptores para el alias
- **THEN** la consulta queda `NO_ENCONTRADO`, no se inventa un monto y la fila queda bloqueada

#### Scenario: Se busca varias veces seguidas
- **WHEN** el usuario vuelve a buscar dentro de los 15 minutos de una consulta exitosa
- **THEN** no se repiten las llamadas a Bancard de esas suscripciones y se usa el último monto guardado

#### Scenario: La consulta se corta
- **WHEN** la petición de consulta se interrumpe a mitad de camino
- **THEN** los montos ya consultados quedan guardados y los demás se retoman en la próxima búsqueda
