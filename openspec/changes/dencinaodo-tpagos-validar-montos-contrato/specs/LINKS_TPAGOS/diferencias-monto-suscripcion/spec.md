# Spec Delta

## Purpose

Detecta los contratos cobrados por TPago cuyo importe ya no coincide con el monto que cobra la suscripción de Bancard. Así se pueden corregir antes de que el cobro termine como pago parcial o como saldo a favor.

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
El monto de comparación SHALL ser `LINKS_TPAGOS.MONTO` de la suscripción vigente más reciente del cliente, vinculada por `LINKS_TPAGOS.NRO_DOCUMENTO = CLIENTES.NRO_DOCUMENTO`. Vigente significa `PERIODICIDAD = 1`, `FECHA_SUSCRIPCION` con valor y `FECHA_FIN >= CURRENT_DATE`. Más reciente es el de mayor `FECHA_HORA_CREADO` y, a igual fecha, el de mayor `COD_LINK_TPAGO`.

#### Scenario: Cliente con un link vigente
- **WHEN** el documento del cliente tiene un único link de suscripción vigente
- **THEN** la fila muestra el `LINK_ALIAS` y el `MONTO` de ese link

#### Scenario: Link no suscripto o vencido
- **WHEN** el único link del documento no tiene `FECHA_SUSCRIPCION` o tiene `FECHA_FIN` anterior a hoy
- **THEN** el contrato no aparece en el listado, porque no hay suscripción vigente que corregir

### Requirement: Solo se listan las diferencias
El listado SHALL mostrar únicamente las filas en que `LINKS_TPAGOS.MONTO` sea distinto de `CONFIG_CUOTAS_PERIODICAS.IMPORTE`, con una fila por contrato. Cada fila informa:
- el contrato y el cliente: `COD_CONFIGURACION`, `COD_CLIENTE`, `NOMBRE`, `NRO_DOCUMENTO`;
- los montos: `IMPORTE_CONTRATO`, `MONTO_LINK` y `DIFERENCIA` (`IMPORTE_CONTRATO - MONTO_LINK`);
- el link: `COD_LINK_TPAGO`, `LINK_ALIAS`.

#### Scenario: Monto distinto
- **WHEN** el contrato 143071 tiene `IMPORTE` 115.000 y el link vigente `PAPMF76014` tiene `MONTO` 105.000
- **THEN** la fila aparece con `DIFERENCIA` 10.000

#### Scenario: Monto igual
- **WHEN** el `IMPORTE` del contrato es igual al `MONTO` del link vigente
- **THEN** el contrato no aparece en el listado

### Requirement: Casos que no se pueden actualizar
Cada fila SHALL informar `CANT_LINKS_VIG`, `CANT_CONTRATOS_ACT`, `PERMITE_ACTUALIZAR` y `MOTIVO_BLOQUEO`. Contrato activo significa `FECHA_BAJA` nula y estado de deuda con `ESTADOS_DEUDAS.ACTIVA = 1`. `PERMITE_ACTUALIZAR` vale 1 solo si se cumplen las tres condiciones: el cliente tiene exactamente un link vigente, tiene exactamente un contrato activo y ese contrato es el de la fila, con importe mayor que 0. En otro caso vale 0 y `MOTIVO_BLOQUEO` dice por qué.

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
