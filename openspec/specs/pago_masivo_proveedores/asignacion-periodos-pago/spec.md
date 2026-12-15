# pago_masivo_proveedores/asignacion-periodos-pago Specification

## Purpose

Define en qué instalaciones el pago masivo a proveedores ofrece asignar períodos de pago a las cuotas y filtrar por
ellos: es una función exclusiva de las instalaciones con el precompilador PRJ_FUTURO.

## Requirements

### Requirement: Períodos de pago solo con PRJ_FUTURO
Sin `PRJ_FUTURO` en `TABLA_PRECOMPILADORES`, `FORM_ONLOAD` SHALL ocultar todo lo de períodos de pago:
- la solapa "Asignar Periodos de pagos" (`CONTROL_FORM_11250666`) con `periodopago`, `asignar_periodo` y
  `desasignar_periodo`;
- el filtro `periodopagofiltro`;
- el check `SOLO_PERIODO_ASIG`;
- las columnas `PERIODO_PAGO` y `COD_PERIODO_PAGO` de `GRILLAPAGOSMASIVOSPROVEEDORES`.

En ese caso, `cargarPagosMasivosFiltros` MUST NOT enviar `PCOD_PERIODO_PAGO` ni `SOLO_PERIODO_ASIG` a
`PROC_GET_PAGOS_MASIVOS_JK3`. Con `PRJ_FUTURO`, todo sigue visible y se envía como hasta ahora.

#### Scenario: Instalación sin PRJ_FUTURO (Plenitud)
- **WHEN** se abre `abm/pago_masivo_proveedores` en una base cuyo `TABLA_PRECOMPILADORES` tiene `PRJ_PLENITUD` y no
  `PRJ_FUTURO`
- **THEN** no se ven la solapa "Asignar Periodos de pagos", el filtro "Periodos de pago", el check "Sin periodos
  asignados" ni las columnas `PERIODO_PAGO` y `COD_PERIODO_PAGO`, y al pulsar Listar la llamada a
  `PROC_GET_PAGOS_MASIVOS_JK3` no lleva `PCOD_PERIODO_PAGO` ni `SOLO_PERIODO_ASIG`

#### Scenario: Instalación con PRJ_FUTURO
- **WHEN** se abre el formulario en una base con `PRJ_FUTURO`
- **THEN** la solapa, el filtro, el check y las columnas de período se ven, y Listar envía `SOLO_PERIODO_ASIG` (0 o 1)
  y `PCOD_PERIODO_PAGO` si hay un período elegido
