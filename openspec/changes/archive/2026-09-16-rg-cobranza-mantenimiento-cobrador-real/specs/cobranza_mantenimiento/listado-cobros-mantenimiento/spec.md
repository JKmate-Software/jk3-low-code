## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Filtro opcional por Sucursal y Cobrador
El sistema SHALL permitir filtrar el listado por Sucursal (`CONFIG_CUOTAS_PERIODICAS.COD_SUCURSAL`)
y por Cobrador, ambos opcionales e independientes entre sí, mediante los controles de filtro ya
existentes en `abm/cobranza_mantenimiento`. El Cobrador de cada cobro (tanto para la columna de
salida `COBRADOR` como para el filtro `FILTRO_COBRADOR`) SHALL resolverse a partir de quién tiene
asignado el comprobante puntual con el que se realizó ese cobro, siguiendo la cadena
`MOVIMIENTOS_FONDOS` (`COD_TALONARIO` + `NRO_COMPROBANTE`) → asignación vigente
(`RE_ASIGNADO = 0`) en `ASIGNACIONES_COMP_NO_EMITIDOS` → `RECEPTORES` → `COBRADORES` (cuando
`RECEPTORES.COD_COBRADOR` no es nulo) — y NO a partir de la zona/ruta configurada en el cliente
(`CONFIG_CUOTAS_PERIODICAS → MEDIOS_COBROS → ZONA_COBRANZA`), que sigue usándose solo para el
indicador de Medio de Cobro y la Zona/Ruta de cobranza mostrados en el listado (sin cambios).

#### Scenario: Filtro por Sucursal sin Cobrador
- **WHEN** el usuario indica una Sucursal en el formulario y deja Cobrador vacío
- **THEN** el resultado incluye solo cobros cuyo contrato de mantenimiento tiene esa
  `COD_SUCURSAL`, sujeto además al Requirement "Comportamiento por defecto sin Cobrador
  seleccionado: solo Caja/Otros"

#### Scenario: Filtro por Cobrador sin Sucursal
- **WHEN** el usuario indica un Cobrador en el formulario y deja Sucursal vacía
- **THEN** el resultado incluye solo cobros cuyo comprobante tiene asignado ese cobrador (vía la
  cadena de asignación de folios), de cualquier sucursal

#### Scenario: Sin filtros opcionales
- **WHEN** el usuario indica solo Fecha Desde/Hasta, sin Sucursal ni Cobrador
- **THEN** el resultado incluye los cobros de mantenimiento del período de cualquier sucursal,
  sujeto al Requirement "Comportamiento por defecto sin Cobrador seleccionado: solo Caja/Otros"
  (es decir, solo los cobros sin cobrador de mantenimiento resuelto, no todos)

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
