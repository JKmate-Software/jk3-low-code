# listado-cobros-mantenimiento Specification

## Purpose

Permitir a Tepic listar, desde el formulario `abm/cobranza_mantenimiento`, los cobros de
mantenimiento efectivamente realizados en un período filtrable por Sucursal y Cobrador, para
conciliar su cobranza sin depender de un Excel externo.

## Requirements

### Requirement: Listado de cobros de mantenimiento por período
El sistema SHALL listar, vía el procedure `PROC_LIST_COBROS_MANTENIMIENTO` (consumido desde el
botón nuevo del formulario `abm/cobranza_mantenimiento`), los cobros de mantenimiento
(`MOVIMIENTOS_FONDOS` + `CUOTAS_PERIODICAS`) efectivamente realizados dentro de un rango de Fecha
Desde/Fecha Hasta obligatorio, excluyendo cuotas pendientes de cobro (deuda a vencer).

#### Scenario: Cobros dentro del período filtrado
- **WHEN** el usuario ejecuta el reporte desde `abm/cobranza_mantenimiento` con Fecha Desde = D1 y
  Fecha Hasta = D2
- **THEN** el resultado incluye únicamente movimientos de `MOVIMIENTOS_FONDOS` cuya fecha está
  entre D1 y D2 inclusive, asociados a cuotas de `CUOTAS_PERIODICAS` de un contrato de
  mantenimiento

#### Scenario: Deuda pendiente no aparece en el listado
- **WHEN** existen cuotas de mantenimiento vencidas y aún no cobradas dentro del rango de fechas
  filtrado
- **THEN** esas cuotas no aparecen en el resultado (el listado no es una fuente de deuda pendiente)

### Requirement: Una fila por comprobante, no por cuota
El sistema SHALL agrupar el listado por comprobante (`MOVIMIENTOS_FONDOS.NRO_COMPROBANTE`) dentro de
cada contrato de mantenimiento (`COD_CONFIGURACION`), sumando el Importe y el Descuento de todas las
cuotas de `CUOTAS_PERIODICAS` que ese comprobante cubre dentro del período filtrado, en lugar de
devolver una fila por cada cuota individual.

#### Scenario: Comprobante que cubre varias cuotas
- **WHEN** un comprobante de mantenimiento cubre el pago de más de una cuota periódica dentro del
  período filtrado
- **THEN** el listado devuelve una única fila para ese comprobante, cuyo Importe/Descuento/Total
  formateados representan la suma del Importe y el Descuento de todas esas cuotas

#### Scenario: Comprobante que cubre una sola cuota
- **WHEN** un comprobante cubre el pago de una sola cuota periódica
- **THEN** el listado devuelve una fila para ese comprobante con el Importe/Descuento/Total de esa
  única cuota (sin cambios respecto al comportamiento previo para este caso)

### Requirement: Filtro opcional por Sucursal y Cobrador
El sistema SHALL permitir filtrar el listado por Sucursal y por Cobrador, ambos opcionales e
independientes entre sí, mediante los controles de filtro ya existentes en
`abm/cobranza_mantenimiento` (`FLTR_COBRANZA_MTTO_SUCURSAL`, `FLTR_COBRANZA_MTTO_COBRADOR`).

La Sucursal de cada cobro (para el filtro `FILTRO_SUCURSAL` y para la totalización general) SHALL
ser la sucursal **donde se realizó el cobro**, resuelta a partir del tipo de comprobante del
movimiento (`MOVIMIENTOS_FONDOS.COD_TIPO_COMPROBANTE` → `TIPOS_COMPROBANTES.COD_SUCURSAL`) — y NO
la sucursal del contrato de mantenimiento (`CONFIG_CUOTAS_PERIODICAS.COD_SUCURSAL`) ni la del
comprobante (`COMPROBANTES.COD_SUCURSAL`).

El Cobrador de cada cobro (tanto para la columna de salida `COBRADOR` como para el filtro
`FILTRO_COBRADOR`) SHALL resolverse a partir de quién tiene asignado el comprobante puntual con el
que se realizó ese cobro, siguiendo la cadena `MOVIMIENTOS_FONDOS` (`COD_TALONARIO` +
`NRO_COMPROBANTE`) → asignación vigente (`RE_ASIGNADO = 0`) en `ASIGNACIONES_COMP_NO_EMITIDOS` →
`RECEPTORES` → `COBRADORES` (cuando `RECEPTORES.COD_COBRADOR` no es nulo) — y NO a partir de la
zona/ruta configurada en el cliente (`CONFIG_CUOTAS_PERIODICAS → MEDIOS_COBROS → ZONA_COBRANZA`),
que sigue usándose solo para el indicador de Medio de Cobro y la Zona/Ruta de cobranza mostrados en
el listado (sin cambios).

#### Scenario: Filtro por Sucursal sin Cobrador
- **WHEN** el usuario indica una Sucursal en el formulario y deja Cobrador vacío
- **THEN** el resultado incluye solo cobros cuyo tipo de comprobante
  (`TIPOS_COMPROBANTES.COD_SUCURSAL`) corresponde a esa sucursal, sujeto además al Requirement
  "Comportamiento por defecto sin Cobrador seleccionado: solo Caja/Otros"

#### Scenario: Cobro en una sucursal distinta a la del contrato
- **WHEN** un contrato de mantenimiento de la sucursal CENTRO (`COD_SUCURSAL` 2010) se cobra con un
  comprobante cuyo tipo pertenece a FRESNOS (ej. `R-0002-00007182` / `R-0002-00007204`, tipo
  "Recibo FR CAJA", `TIPOS_COMPROBANTES.COD_SUCURSAL` 2009)
- **THEN** ese cobro aparece al filtrar por Sucursal = FRESNOS y NO aparece al filtrar por
  Sucursal = CENTRO

#### Scenario: Cobro en la misma sucursal del contrato
- **WHEN** un contrato de CENTRO se cobra con un comprobante de tipo "Recibo CT CAJA"
  (`TIPOS_COMPROBANTES.COD_SUCURSAL` 2010), ej. `R-0001-00014618`
- **THEN** ese cobro aparece al filtrar por Sucursal = CENTRO

#### Scenario: Totalización consistente con el filtro de Sucursal
- **WHEN** el usuario filtra por una Sucursal
- **THEN** los totales `TOTALIZADO_IMPORTE_FMT`/`TOTALIZADO_DESCUENTO_FMT`/`TOTALIZADO_TOTAL_FMT`
  suman solo los cobros realizados en esa sucursal (mismo criterio que el listado)

#### Scenario: Suma de sucursales igual al total sin filtro de Sucursal
- **WHEN** se ejecuta el listado para el mismo período y el mismo filtro de Cobrador, una vez por
  cada sucursal y una vez sin Sucursal
- **THEN** la suma de filas e importes de todas las sucursales coincide con el resultado sin
  Sucursal (ningún cobro se pierde ni se duplica)

#### Scenario: Filtro por Cobrador sin Sucursal
- **WHEN** el usuario indica un Cobrador en el formulario y deja Sucursal vacía
- **THEN** el resultado incluye solo cobros cuyo comprobante tiene asignado ese cobrador (vía la
  cadena de asignación de folios), de cualquier sucursal

#### Scenario: Sin filtros opcionales
- **WHEN** el usuario indica solo Fecha Desde/Hasta, sin Sucursal ni Cobrador
- **THEN** el resultado incluye los cobros de mantenimiento del período de cualquier sucursal,
  sujeto al Requirement "Comportamiento por defecto sin Cobrador seleccionado: solo Caja/Otros"
  (es decir, solo los cobros sin cobrador de mantenimiento resuelto, no todos)

### Requirement: Comportamiento por defecto sin Cobrador seleccionado: solo Caja/Otros
El sistema SHALL, cuando el filtro de Cobrador no tiene valor, incluir en el listado únicamente los
cobros cuyo comprobante NO tiene un cobrador de mantenimiento resuelto (ver Requirement "Filtro
opcional por Sucursal y Cobrador" para la resolución) — es decir, comprobantes sin asignación
vigente en `ASIGNACIONES_COMP_NO_EMITIDOS`, o asignados a un `RECEPTOR` cuyo `COD_COBRADOR` es nulo
(cajera, funeraria, panteón u otro personal) — en lugar de incluir los cobros de cualquier origen.

#### Scenario: Sin Cobrador seleccionado
- **WHEN** el usuario ejecuta el listado sin indicar Cobrador (con o sin Sucursal)
- **THEN** el resultado incluye solo los cobros sin cobrador de mantenimiento resuelto (caja,
  funeraria, panteón u otro personal), excluyendo los cobros atribuidos a un cobrador

#### Scenario: Cobrador seleccionado
- **WHEN** el usuario indica un Cobrador en el filtro
- **THEN** el resultado incluye solo los cobros cuyo comprobante tiene asignado ese cobrador,
  excluyendo tanto los de otros cobradores como los de caja/otros

### Requirement: Encabezado del listado con los filtros aplicados
El sistema SHALL exponer, junto con el listado, los valores de encabezado PERIODO (texto del rango
de fechas filtrado), SUCURSAL (nombre de la sucursal filtrada, o indicación de "todas" si no se
filtró) y COBRADOR (nombre del cobrador filtrado, o "Caja y otros" si no se filtró — reflejando que
el listado sin Cobrador seleccionado muestra ese universo, no todos los cobros sin distinción), para
que el reporte los muestre en su encabezado.

#### Scenario: Encabezado sin filtros opcionales
- **WHEN** el usuario ejecuta el listado solo con Fecha Desde/Hasta, sin Sucursal ni Cobrador
- **THEN** el encabezado indica el período filtrado, muestra Sucursal como "todas" y COBRADOR como
  "Caja y otros"

#### Scenario: Encabezado con Sucursal y/o Cobrador filtrados
- **WHEN** el usuario indica Sucursal y/o Cobrador al ejecutar el listado
- **THEN** el encabezado muestra el nombre real de la Sucursal y/o del Cobrador filtrado

### Requirement: Dataset unificado con indicador de medio de cobro
El sistema SHALL devolver un único dataset (sin bloques separados) que incluya, para cada cobro:
Fecha, Código de cliente, Nombre de cliente, Propuesta, Zona/Ruta de cobranza, un indicador del
tipo de medio de cobro (domicilio vs. otras formas de pago), Comprobante, e Importe/Descuento/Total
formateados según el país de la instancia (mismo mecanismo ya usado en la base para dar formato a
importes), donde el Total formateado representa Importe − Descuento. El sistema NO SHALL exponer
Importe/Descuento/Total como columnas numéricas separadas -- solo su representación formateada, de
uso exclusivo de presentación en el reporte.

#### Scenario: Cobro por cobrador a domicilio
- **WHEN** un cobro de mantenimiento fue realizado por un cobrador a domicilio (Zona/Ruta de
  cobranza asignada)
- **THEN** la fila identifica el medio de cobro como "domicilio" e incluye la Zona/Ruta de
  cobranza correspondiente

#### Scenario: Cobro por otra forma de pago
- **WHEN** un cobro de mantenimiento fue realizado por un medio de cobro que no es cobrador a
  domicilio
- **THEN** la fila identifica el medio de cobro como "otras formas de pago"

#### Scenario: Total formateado consistente con importe y descuento
- **WHEN** el listado devuelve una fila de cobro cuyo Importe es I y cuyo Descuento es D
- **THEN** `TOTAL_FMT` de esa fila representa, formateado, el valor I − D

#### Scenario: Importes formateados según el país
- **WHEN** el listado devuelve una fila de cobro
- **THEN** `IMPORTE_FMT`/`DESCUENTO_FMT`/`TOTAL_FMT` reflejan esos valores con separador
  decimal/miles y prefijo según el país de la instancia

### Requirement: Totalización general de Importe, Descuento y Total
El sistema SHALL exponer, junto con el listado, la sumatoria formateada de Importe, Descuento y
Total de TODAS las filas del resultado filtrado (no solo de la fila individual), para que el
reporte los muestre en un pie de totales. Estos valores se calculan una sola vez sobre el
resultado completo y se repiten en cada fila (mismo patrón que el encabezado
PERIODO/SUCURSAL/COBRADOR), para que el reporte los pueda tomar de cualquier fila.

#### Scenario: Totalización de un listado con resultados
- **WHEN** el listado devuelve N filas de cobros para los filtros aplicados
- **THEN** la totalización formateada de Importe/Descuento/Total refleja la suma de esos mismos
  campos a lo largo de esas N filas

### Requirement: Indicador de Gestión Cobrador
El sistema SHALL exponer, para cada cobro, un indicador SI/NO de si el cliente tiene un seguimiento
de telecobranza capturado (`DATOS_CAMPANIAS`, `GESTIONADO = 1` para el `COD_CONFIGURACION` del
contrato de mantenimiento).

#### Scenario: Cliente con seguimiento de telecobranza capturado
- **WHEN** existe una fila en `DATOS_CAMPANIAS` con `GESTIONADO = 1` para el `COD_CONFIGURACION`
  del contrato de mantenimiento del cobro
- **THEN** la fila del listado indica Gestión Cobrador = "SI"

#### Scenario: Cliente sin seguimiento de telecobranza capturado
- **WHEN** no existe ninguna fila en `DATOS_CAMPANIAS` con `GESTIONADO = 1` para ese
  `COD_CONFIGURACION`
- **THEN** la fila del listado indica Gestión Cobrador = "NO"
