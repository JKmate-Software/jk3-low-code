# reparto-cuota-por-servicio Specification

## Purpose

Define cómo `LIST_DET_CONTRATOS_SS_XSERV` reparte el importe y el descuento de cada cuota periódica
seleccionada entre los servicios de su configuración al facturar contratos SS, para que el detalle de
la factura quede en 2 decimales y cuadre con las cuotas.

## Requirements

### Requirement: Importes por servicio con 2 decimales
`LIST_DET_CONTRATOS_SS_XSERV` SHALL devolver `IMPORTE` y `DESCUENTO_APLICADO` de cada servicio redondeados a 2 decimales, calculados en proporción a `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` sobre el total de servicios de la configuración, sin truncar un coeficiente intermedio.

#### Scenario: Reparto proporcional redondeado
- **WHEN** una configuración de `SEMI_FILTRO_FACT_CONVENIOS` (con `SELECCION = 1`) tiene varios servicios en `CUOTAS_PERIODICAS_SERVICIOS` y su `MONTO` no se reparte en partes exactas
- **THEN** cada fila devuelta por `LIST_DET_CONTRATOS_SS_XSERV` tiene `IMPORTE` y `DESCUENTO_APLICADO` con a lo sumo 2 decimales

#### Scenario: Configuración sin importes de servicio
- **WHEN** la suma de `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` de la configuración es 0
- **THEN** se devuelve una sola fila para el primer servicio con el importe y el descuento de la cuota redondeados a 2 decimales

### Requirement: El reparto cuadra con la cuota
La suma de `IMPORTE` y la de `DESCUENTO_APLICADO` que devuelve `LIST_DET_CONTRATOS_SS_XSERV` por configuración SHALL ser igual a `SUM(MONTO)` y `SUM(DESCUENTO_APLICADO)` de `SEMI_FILTRO_FACT_CONVENIOS` para esa configuración, redondeados a 2 decimales. La diferencia de redondeo se asigna al servicio de mayor `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` (a igual importe, el de mayor `COD_SERVICIO`).

#### Scenario: Cuotas enteras de la factura M-0012-00765997 (Plenitud)
- **WHEN** se facturan las 12 cuotas del contrato SS 25755, cuyo `MONTO` + `DESCUENTO_APLICADO` en `SEMI_FILTRO_FACT_CONVENIOS` suma 238.055
- **THEN** la suma de `IMPORTE` + `DESCUENTO_APLICADO` de los servicios (ELITEEXE + PLENIPET) es 238.055,00 y no 238.054,979

#### Scenario: Diferencia de redondeo al último servicio
- **WHEN** una cuota de 100 se reparte entre tres servicios con importes iguales
- **THEN** dos servicios reciben 33,33 y el de mayor `COD_SERVICIO` recibe 33,34

#### Scenario: La diferencia no cae en un servicio de importe 0
- **WHEN** una configuración tiene un servicio con `CUOTAS_PERIODICAS_SERVICIOS.IMPORTE` = 0 y otros con importe mayor
- **THEN** el servicio de importe 0 se devuelve con `IMPORTE` 0,00 y la diferencia de redondeo la absorbe el de mayor importe

### Requirement: Firma sin cambios
`LIST_DET_CONTRATOS_SS_XSERV` SHALL conservar sus parámetros (`GENERADOR`, `COD_CONTRATO`) y columnas de salida (`COD_SERVICIO`, `IMPORTE`, `DESCUENTO_APLICADO`), de modo que `LIST_DET_TOTAL_CONTRATOS_SS`, `PROC_FACT_CONVENIO_CONTRATOS_SS` y `PROC_GENERA_FACT_CONTRATOS_SS` sigan funcionando sin cambios.

#### Scenario: Facturación desde el formulario de convenios
- **WHEN** se presiona `BTN_GENERAR_FACTURA` en `abm/facturacion_contratos_ss_convenios`
- **THEN** `PROC_FACT_CONVENIO_CONTRATOS_SS` genera la factura sin error y el `DET_COMPROBANTES` resultante tiene `IMPORTE` con a lo sumo 2 decimales
