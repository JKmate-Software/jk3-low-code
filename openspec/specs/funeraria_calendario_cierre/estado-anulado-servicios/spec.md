# funeraria_calendario_cierre/estado-anulado-servicios Specification

## Purpose

Mostrar el estado ANULADO en las grillas de servicios de `abm/funeraria_calendario_cierre` cuando
el servicio de sepelio fue anulado, en vez de seguir mostrando CERRADO o PENDIENTE.

## Requirements

### Requirement: Estado ANULADO prevalece sobre CERRADO/PENDIENTE
Las columnas `ESTADO_DESTINO_FINAL` devueltas por `PROC_GET_CALE_CIERRE_FUT`,
`PROC_GET_CALE_CIERRE_FUT_CRE` y `PROC_GET_CALE_CIERRE_FUT_INH` SHALL devolver `'ANULADO'` para
cualquier fila cuyo `SERVICIO_SEPELIO.FECHA_ANULACION` tenga valor, sin importar el valor de
`FECHA_HORA_FIN_SERV`.

#### Scenario: Servicio anulado sin cerrar
- **WHEN** un registro de `SERVICIO_SEPELIO` tiene `FECHA_ANULACION` con valor y
  `FECHA_HORA_FIN_SERV` nulo
- **THEN** `PROC_GET_CALE_CIERRE_FUT` (o `_CRE`/`_INH` según corresponda) devuelve
  `ESTADO_DESTINO_FINAL = 'ANULADO'` para esa fila

#### Scenario: Servicio anulado después de cerrado
- **WHEN** un registro de `SERVICIO_SEPELIO` tiene `FECHA_ANULACION` con valor y
  `FECHA_HORA_FIN_SERV` también con valor
- **THEN** `PROC_GET_CALE_CIERRE_FUT` (o `_CRE`/`_INH` según corresponda) devuelve
  `ESTADO_DESTINO_FINAL = 'ANULADO'` para esa fila, no `'CERRADO'`

### Requirement: Estado CERRADO/PENDIENTE sin cambios para servicios no anulados
Cuando `SERVICIO_SEPELIO.FECHA_ANULACION` es nulo, el cálculo de `ESTADO_DESTINO_FINAL` SHALL
seguir siendo `'CERRADO'` si `FECHA_HORA_FIN_SERV` tiene valor, o `'PENDIENTE'` en caso contrario,
sin cambios respecto al comportamiento actual.

#### Scenario: Servicio activo cerrado
- **WHEN** un registro de `SERVICIO_SEPELIO` tiene `FECHA_ANULACION` nulo y `FECHA_HORA_FIN_SERV`
  con valor
- **THEN** `ESTADO_DESTINO_FINAL = 'CERRADO'`

#### Scenario: Servicio activo pendiente
- **WHEN** un registro de `SERVICIO_SEPELIO` tiene `FECHA_ANULACION` nulo y `FECHA_HORA_FIN_SERV`
  nulo
- **THEN** `ESTADO_DESTINO_FINAL = 'PENDIENTE'`

### Requirement: Las 3 grillas del formulario reflejan el estado sin lógica propia
La columna ESTADO de `gridServicios`, `gridInhumaciones` y `gridCremaciones` en
`abm/funeraria_calendario_cierre` SHALL mostrar directamente el valor de `ESTADO_DESTINO_FINAL`
recibido de su procedure correspondiente, sin cálculo ni transformación adicional en JavaScript.

#### Scenario: La grilla muestra ANULADO sin tocar el JS de carga
- **WHEN** `cargarGridServicios()` recibe de `PROC_GET_CALE_CIERRE_FUT` una fila con
  `ESTADO_DESTINO_FINAL = 'ANULADO'`
- **THEN** `gridServicios` muestra "ANULADO" en la columna ESTADO de esa fila, sin que el código de
  `eventos/1125813940-FORM_SCRIPTS.js` necesite distinguir ese valor de los demás
