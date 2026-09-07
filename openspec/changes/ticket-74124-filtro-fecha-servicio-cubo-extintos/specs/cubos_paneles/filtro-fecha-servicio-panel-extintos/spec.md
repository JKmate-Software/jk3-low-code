## Purpose

Permitir que el stored procedure `CUBO_INHUMADOS_SEV_SEP`, fuente de datos del panel cubo "Extintos",
incluya servicios de sepelio cuya fecha de fallecimiento del extinto esté desactualizada en la tabla
maestra, filtrando alternativamente (o además) por la fecha real del servicio.

## ADDED Requirements

### Requirement: Filtro por fecha de servicio independiente del filtro por fecha de fallecimiento
El procedure `CUBO_INHUMADOS_SEV_SEP`, en su rama `ES_INHUMACION = 0`, SHALL aceptar dos parámetros
de entrada nuevos y opcionales -- `FECHA_DESDE_SERVICIO DATE` y `FECHA_HASTA_SERVICIO DATE` -- que
filtran por `SERVICIO_SEPELIO.FECHA`, de forma no excluyente respecto del filtro existente por
`EXTINTOS.FECHA_FALLECIMIENTO` (`FECHA_DESDE`/`FECHA_HASTA`). Un servicio SHALL incluirse en el
resultado si su fecha de fallecimiento cae dentro del rango `FECHA_DESDE`/`FECHA_HASTA` (cuando ambos
vienen informados), O si su fecha de servicio cae dentro del rango
`FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` (cuando ambos vienen informados).

#### Scenario: Servicio con fecha de fallecimiento correcta, sin filtro de fecha de servicio
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con `FECHA_DESDE`/`FECHA_HASTA` informados y
  `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` en `NULL`, y `EXTINTOS.FECHA_FALLECIMIENTO` del
  extinto asociado cae dentro del rango `FECHA_DESDE`/`FECHA_HASTA`
- **THEN** el servicio aparece en el resultado (comportamiento equivalente al actual)

#### Scenario: Servicio con fecha de fallecimiento desactualizada, incluido por fecha de servicio
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO`
  informados, `SERVICIO_SEPELIO.FECHA` del servicio cae dentro de ese rango, y
  `EXTINTOS.FECHA_FALLECIMIENTO` del extinto asociado NO cae dentro de `FECHA_DESDE`/`FECHA_HASTA`
  (o `FECHA_DESDE`/`FECHA_HASTA` vienen en `NULL`)
- **THEN** el servicio igual aparece en el resultado

#### Scenario: Ambos filtros informados, el servicio matchea por cualquiera de los dos
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con los cuatro parámetros de fecha informados, y el
  servicio matchea el rango de fecha de fallecimiento, el rango de fecha de servicio, o ambos
- **THEN** el servicio aparece en el resultado una sola vez (sin duplicados)

#### Scenario: Ningún rango de fecha completo
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` sin ningún par de fechas completo (por ejemplo, los
  cuatro parámetros de fecha en `NULL`, o cada par con un extremo faltante)
- **THEN** el procedure no devuelve filas

#### Scenario: Servicio anulado sigue excluido
- **WHEN** un servicio tiene `SERVICIO_SEPELIO.ANULADO = 1`, independientemente de si matchea el
  rango de fecha de fallecimiento, el de fecha de servicio, o ambos
- **THEN** el servicio NO aparece en el resultado

#### Scenario: Compatibilidad con el llamado existente de 3 argumentos
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP(:FECHA_DESDE, :FECHA_HASTA, :ES_INHUMACION)` sin pasar
  los dos parámetros nuevos (llamado posicional actual del webservice del panel)
- **THEN** el procedure se comporta igual que antes de este change: filtra únicamente por
  `EXTINTOS.FECHA_FALLECIMIENTO` en la rama `ES_INHUMACION = 0`

### Requirement: Normalización de fecha centinela `0001-01-01` a NULL
El procedure `CUBO_INHUMADOS_SEV_SEP` SHALL tratar el valor `'0001-01-01'`, recibido en cualquiera
de los cuatro parámetros de fecha (`FECHA_DESDE`, `FECHA_HASTA`, `FECHA_DESDE_SERVICIO`,
`FECHA_HASTA_SERVICIO`), como equivalente a `NULL`, normalizándolo antes de aplicar la lógica OR/
NULL-tolerant ya especificada en el Requirement anterior. El formulario que llama al procedure envía
este valor centinela para cualquier campo de fecha que el usuario deja vacío (en vez de omitir el
parámetro).

#### Scenario: Un rango informado, el otro vacío enviado como centinela
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO`
  informados con fechas reales, y `FECHA_DESDE`/`FECHA_HASTA` ambos en `'0001-01-01'`
- **THEN** el procedure se comporta como si `FECHA_DESDE`/`FECHA_HASTA` fueran `NULL`: el filtro
  por fecha de servicio decide solo, respetando el resto de los filtros enviados

#### Scenario: Ambos rangos vacíos enviados como centinela
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con los cuatro parámetros de fecha en `'0001-01-01'`
- **THEN** el procedure no devuelve filas (mismo comportamiento que si los cuatro llegaran en
  `NULL`, según el Requirement anterior)

#### Scenario: Un solo extremo de un par en centinela, el otro con fecha real
- **WHEN** se llama `CUBO_INHUMADOS_SEV_SEP` con, por ejemplo, `FECHA_DESDE_SERVICIO` en
  `'0001-01-01'` y `FECHA_HASTA_SERVICIO` con una fecha real informada
- **THEN** el par `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` se considera incompleto (un extremo
  quedó como `NULL` tras la normalización) y no aporta al filtro OR -- mismo comportamiento que hoy
  con un extremo `NULL` y el otro informado
