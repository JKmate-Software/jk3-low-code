# barra-adeudado-venta Specification

## Purpose

Define qué muestra la barra roja "Adeudado" de cada venta de abono periódico en la grilla de ventas
del vendedor de `abm/crm_ventas`: la porción del importe ya vencido que el cliente todavía no pagó,
junto con ese importe.

## Requirements

### Requirement: Cálculo de la deuda vencida por venta en PROC_GET_CONTRATOS_VENDEDOR_CRM
`PROC_GET_CONTRATOS_VENDEDOR_CRM` SHALL devolver, para cada fila del bloque `CONFIG_CUOTAS_PERIODICAS`,
dos columnas de salida nuevas, calculadas sobre las filas de `CUOTAS_PERIODICAS` con
`COD_CONFIGURACION` igual al `COD_CONTRATO` de la fila, `ANULADO = 0` y
`FECHA_VENCIMIENTO <= CURRENT_DATE` ("cuotas vencidas"):

- `IMPORTE_ADEUDADO`: suma de `TOTAL` de las cuotas vencidas con `FECHA_PAGO IS NULL`. Vale `0`
  cuando no hay ninguna.
- `PORCENTAJE_ADEUDADO`: `IMPORTE_ADEUDADO * 100 / suma de TOTAL de las cuotas vencidas`, redondeado
  a entero, siempre entre 0 y 100. Vale `0` cuando la suma de cuotas vencidas es `0` o no hay cuotas
  vencidas.

Las cuotas con vencimiento futuro, pagadas o no, MUST NOT afectar ninguno de los dos valores. Las
columnas existentes (`PORCENTAJE_PAGADO`, `PORCENTAJE_COMISION` y las demás) y los parámetros de
entrada MUST conservar su nombre y tipo.

#### Scenario: Cliente al día
- **WHEN** todas las cuotas vencidas no anuladas de la configuración tienen `FECHA_PAGO` cargada
- **THEN** la fila devuelve `IMPORTE_ADEUDADO = 0` y `PORCENTAJE_ADEUDADO = 0`

#### Scenario: Cliente con una de cuatro cuotas vencidas impaga
- **WHEN** la configuración tiene 4 cuotas vencidas no anuladas de `TOTAL` 1000 cada una y solo la
  última tiene `FECHA_PAGO IS NULL`
- **THEN** la fila devuelve `IMPORTE_ADEUDADO = 1000` y `PORCENTAJE_ADEUDADO = 25`

#### Scenario: Cuota emitida pero todavía no vencida
- **WHEN** la configuración tiene 2 cuotas vencidas pagadas y 1 cuota impaga con `FECHA_VENCIMIENTO`
  posterior a hoy
- **THEN** la fila devuelve `IMPORTE_ADEUDADO = 0` y `PORCENTAJE_ADEUDADO = 0`

#### Scenario: Cuota anulada impaga
- **WHEN** una cuota vencida tiene `ANULADO = 1` y `FECHA_PAGO IS NULL`
- **THEN** esa cuota no suma ni en `IMPORTE_ADEUDADO` ni en la base del `PORCENTAJE_ADEUDADO`

#### Scenario: Venta sin cuotas vencidas
- **WHEN** la configuración no tiene ninguna cuota vencida no anulada (venta recién emitida)
- **THEN** la fila devuelve `IMPORTE_ADEUDADO = 0` y `PORCENTAJE_ADEUDADO = 0`, sin error de división

### Requirement: Cantidad de cuotas y vendedor correctos en PROC_GET_CONTRATOS_VENDEDOR_CRM
En el bloque `CONFIG_CUOTAS_PERIODICAS`, la columna `CUOTAS` SHALL devolver la cantidad de cuotas no
anuladas de la configuración (`COD_CONFIGURACION = COD_CONTRATO`) en vez de vacío. El parámetro de
entrada `COD_VENDEDOR` MUST NOT ser sobrescrito durante la ejecución, y la columna `COD_VEND` SHALL
devolver el `COD_VENDEDOR` de la configuración (`CONFIG_CUOTAS_PERIODICAS.COD_VENDEDOR`).

#### Scenario: Jefe de equipo con vendedores a cargo
- **WHEN** se invoca el SP con el `COD_VENDEDOR` de un jefe de equipo cuyo equipo tiene ventas
- **THEN** se devuelven las ventas propias y las de cada vendedor del equipo, cada fila con `COD_VEND`
  igual al vendedor de esa venta y `CUOTAS` igual a la cantidad de cuotas no anuladas de la venta

### Requirement: Barra "Adeudado" de la grilla de ventas
En `abm/crm_ventas` (`111741613-crm_ventas`), cada tarjeta de venta de abono periódico de
`#contenedor-ventas` (plantilla `plantillaCotizacionSS`, armada por `cargarVentas()` en
`FORM_SCRIPTS`) SHALL mostrar la etiqueta "Adeudado" con una barra roja (`.progress-bar.status-red`)
y un texto de porcentaje, ambos tomados de `PORCENTAJE_ADEUDADO`, y el importe `IMPORTE_ADEUDADO`
formateado como moneda con `formatearMonto`. El ancho de la barra y el texto de porcentaje MUST
quedar entre 0 y 100 aunque el valor recibido esté fuera de ese rango o venga vacío (vacío se
muestra como 0).

#### Scenario: Venta con deuda vencida
- **WHEN** `PROC_GET_CONTRATOS_VENDEDOR_CRM` devuelve una fila con `PORCENTAJE_ADEUDADO = 25` e
  `IMPORTE_ADEUDADO = 1000`
- **THEN** la tarjeta muestra la barra roja al 25% de ancho, el texto `25%` y el importe 1000 con el
  formato de moneda del formulario

#### Scenario: Venta al día
- **WHEN** la fila trae `PORCENTAJE_ADEUDADO = 0`
- **THEN** la barra roja queda vacía (0% de ancho) y el texto muestra `0%`

#### Scenario: Valor fuera de rango
- **WHEN** la fila trae `PORCENTAJE_ADEUDADO` mayor a 100 o vacío
- **THEN** el ancho de la barra y el texto quedan en 100% o 0% respectivamente, nunca fuera de ese
  rango ni como `undefined`/`null`

### Requirement: Indicador de carga del listado de ventas
Mientras `cargarVentas()` (`FORM_SCRIPTS` de `abm/crm_ventas`) espera la respuesta de
`PROC_GET_CONTRATOS_VENDEDOR_CRM`, el formulario SHALL mostrar el control "Pantalla de cargando"
(tipo de control 38) con ID `LOADINGVENTAS`, y SHALL ocultarlo cuando termina la carga, tanto si
fue exitosa como si dio error. La llamada al webservice MUST ser asincrónica, para que el navegador
no se congele y el indicador se vea. Si se dispara una carga nueva (por ejemplo, al seguir
escribiendo en `BUSCARVENTA`) antes de que termine la anterior, solo la respuesta de la última carga
SHALL pintar `#contenedor-ventas`, y el indicador SHALL seguir visible hasta que esa última termine.

#### Scenario: Carga normal
- **WHEN** el vendedor elige un vendedor en `selVendedores` o aplica un filtro
- **THEN** se muestra `#LOADINGVENTAS` hasta que llegan las ventas, y al pintarse las tarjetas en
  `#contenedor-ventas` el indicador se oculta

#### Scenario: Error del webservice
- **WHEN** `PROC_GET_CONTRATOS_VENDEDOR_CRM` responde con error
- **THEN** se oculta `#LOADINGVENTAS` y se muestra el error con `BSAlert`

#### Scenario: Búsquedas encadenadas
- **WHEN** se disparan dos cargas seguidas y la primera responde después que la segunda
- **THEN** `#contenedor-ventas` queda con el resultado de la segunda carga y la respuesta de la
  primera se descarta

### Requirement: Listado de ventas sin vendedor seleccionado
Si `selVendedores` no tiene valor (por ejemplo, al limpiarlo), `cargarVentas()` MUST NOT llamar a
`PROC_GET_CONTRATOS_VENDEDOR_CRM`. El formulario SHALL vaciar `#contenedor-ventas`, mostrar el
aviso "Seleccioná un vendedor para ver sus ventas" y ocultar `#LOADINGVENTAS`. Una carga que
estuviera en curso SHALL quedar descartada y no repintar el listado. Aplica a todos los
disparadores: `SELVENDEDORES_ONSELECTITEM`, `BUSCARVENTA` y `APLICARFILTROFECHA`.

#### Scenario: Limpiar el vendedor
- **WHEN** el usuario limpia `selVendedores`
- **THEN** no aparece ningún error, `#contenedor-ventas` muestra el aviso y `#LOADINGVENTAS` queda oculto

#### Scenario: Buscar sin vendedor
- **WHEN** no hay vendedor seleccionado y el usuario escribe en `BUSCARVENTA` o aplica el filtro de fechas
- **THEN** no se consulta el webservice y se mantiene el aviso

#### Scenario: Limpiar con una carga en curso
- **WHEN** se limpia `selVendedores` mientras una carga anterior todavía no respondió
- **THEN** la respuesta de esa carga se descarta y el aviso no se reemplaza
