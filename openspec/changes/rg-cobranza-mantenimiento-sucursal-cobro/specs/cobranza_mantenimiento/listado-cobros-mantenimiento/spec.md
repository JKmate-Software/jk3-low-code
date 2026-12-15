## MODIFIED Requirements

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
