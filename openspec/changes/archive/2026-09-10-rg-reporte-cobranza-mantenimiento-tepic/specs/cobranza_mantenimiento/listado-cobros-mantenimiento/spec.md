## Purpose

Permitir a Tepic listar, desde el formulario `abm/cobranza_mantenimiento`, los cobros de
mantenimiento efectivamente realizados en un período filtrable por Sucursal y Cobrador, para
conciliar su cobranza sin depender de un Excel externo.

## ADDED Requirements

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

### Requirement: Filtro opcional por Sucursal y Cobrador
El sistema SHALL permitir filtrar el listado por Sucursal (`CONFIG_CUOTAS_PERIODICAS.COD_SUCURSAL`)
y por Cobrador (`ZONA_COBRANZA.COD_COBRADOR`, resuelto vía `CONFIG_CUOTAS_PERIODICAS.COD_MEDIO_COBRO`
→ `MEDIOS_COBROS.COD_ZONA_COBRANZA` → `ZONA_COBRANZA.COD_COBRADOR`), ambos opcionales e
independientes entre sí, mediante controles de filtro en `abm/cobranza_mantenimiento`.

#### Scenario: Filtro por Sucursal sin Cobrador
- **WHEN** el usuario indica una Sucursal en el formulario y deja Cobrador vacío
- **THEN** el resultado incluye solo cobros cuyo contrato de mantenimiento tiene esa
  `COD_SUCURSAL`, de cualquier cobrador

#### Scenario: Filtro por Cobrador sin Sucursal
- **WHEN** el usuario indica un Cobrador en el formulario y deja Sucursal vacía
- **THEN** el resultado incluye solo cobros cuya zona de cobranza (`ZONA_COBRANZA.COD_COBRADOR`)
  corresponde a ese cobrador, de cualquier sucursal

#### Scenario: Sin filtros opcionales
- **WHEN** el usuario indica solo Fecha Desde/Hasta, sin Sucursal ni Cobrador
- **THEN** el resultado incluye todos los cobros de mantenimiento del período, de cualquier
  sucursal y cobrador

### Requirement: Encabezado del listado con los filtros aplicados
El sistema SHALL exponer, junto con el listado, los valores de encabezado PERIODO (texto del rango
de fechas filtrado), SUCURSAL (nombre de la sucursal filtrada, o indicación de "todas" si no se
filtró) y COBRADOR (nombre del cobrador filtrado, o indicación de "todos" si no se filtró), para
que el reporte los muestre en su encabezado.

#### Scenario: Encabezado sin filtros opcionales
- **WHEN** el usuario ejecuta el listado solo con Fecha Desde/Hasta, sin Sucursal ni Cobrador
- **THEN** el encabezado indica el período filtrado y muestra Sucursal y Cobrador como
  "todas"/"todos"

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

## Puntos resueltos con el cliente

Los 3 campos del Excel de referencia que habían quedado sin fuente confirmada ya fueron resueltos
con el cliente de Tepic (ver `design.md` -- Decisiones): "No. Propuesta" y "Folio Manual" no
requieren campos nuevos (ya cubiertos por Propuesta/Comprobante de los requirements de arriba);
"Gestión Cobrador" se cubre con el requirement "Indicador de Gestión Cobrador" de arriba.

La creación del Reporte Web (`reporteCobranzaMantenimientoTepic`) y su webservice siguen fuera de
este change -- los crea el desarrollador manualmente por fuera de este flujo. Los requirements de
arriba describen el comportamiento esperado como contrato, independientemente de quién construya
cada pieza.
