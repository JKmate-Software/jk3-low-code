## ADDED Requirements

### Requirement: Estatus de otorgamiento a la fecha de corte

El reporte SHALL informar en `ESTATUS_OTORGAMIENTO` el estatus de cada contrato **a la fecha
`FECHA_HASTA`**, en este orden:

1. Un contrato cancelado, con fecha de baja nula o anterior o igual a `FECHA_HASTA`, se informa como
   "Otorgado".
2. Si no, un contrato cuyo primer servicio es posterior a `FECHA_HASTA` se informa como "No Otorgado".
3. En los demás casos, el estatus de otorgamiento del contrato, sin saltos de línea ni espacios al
   principio o al final. Un contrato sin servicios conserva su estatus.

El cambio no modifica ninguna otra columna del reporte.

#### Scenario: Servicio realizado después del corte
- **WHEN** un contrato vigente tiene hoy estatus "Otorgado" o "Parcialmente Otorgado" y su primer
  servicio es posterior a `FECHA_HASTA` (por ejemplo CEN5711, servicio del 26/01/2026, con
  `FECHA_HASTA` 31/12/2025)
- **THEN** el reporte lo informa como "No Otorgado"

#### Scenario: Contrato cancelado hasta el corte
- **WHEN** un contrato está cancelado y su fecha de baja es nula o anterior o igual a `FECHA_HASTA`
  (por ejemplo MA10269, sin fecha de baja, o MA7545, baja del 31/12/2025)
- **THEN** el reporte lo informa como "Otorgado", aunque el contrato tenga cargado otro estatus de
  otorgamiento

#### Scenario: Contrato cancelado después del corte
- **WHEN** un contrato se canceló después de `FECHA_HASTA` y no tiene servicios hasta esa fecha (por
  ejemplo MA9946, baja del 15/01/2026)
- **THEN** el reporte no lo informa como cancelado-otorgado: aplica la regla del primer servicio o su
  estatus ("No Otorgado")

#### Scenario: Contrato otorgado sin servicios cargados
- **WHEN** un contrato tiene estatus "Otorgado" y no tiene ningún servicio cargado (por ejemplo un
  contrato migrado CONCLUIDO)
- **THEN** el reporte lo sigue informando como "Otorgado"

#### Scenario: Descripción con salto de línea
- **WHEN** el estatus de otorgamiento del contrato es el código 5, `'Parcialmente Otorgado'` con
  CR/LF al final
- **THEN** el reporte informa `Parcialmente Otorgado` sin el salto de línea

#### Scenario: Sin cambios en el resto del reporte
- **WHEN** se ejecuta el reporte con `FECHA_HASTA` 31/12/2025 y `FECHA_CORTE` 31/12/2024
- **THEN** la cantidad de filas (21.367) y la suma de cada columna de importe no cambian respecto de
  la versión anterior
