# localidad-sala-servicio-coordinado Specification

## Purpose

Define qué valor de localidad debe mostrar el control `localidadsala` del formulario Ser Sala
(`100385005-ser_sala`) al cargar y reabrir un servicio coordinado, evitando que una localidad genérica
no relacionada al servicio sobrescriba la localidad guardada para ese servicio.

## Requirements

### Requirement: Recuperación de la localidad del servicio coordinado al reabrir
Al reabrir un servicio de sepelio existente, el formulario Ser Sala SHALL mostrar en el control
`localidadsala` el valor guardado en `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` para ese
`COD_SERVICIO_SEPELIO`, obtenido del webservice `Get_Detalle_Ser_Sep` (campos
`COD_LOCALIDAD_SALA_SEP`/`LOCALIDAD_SALA_SEP`) y pintado por `cargarGrid()` en `FORM_SCRIPTS.js`. Ese
valor SHALL permanecer visible sin ser sobrescrito por ningún otro evento disparado durante la misma
carga de página.

#### Scenario: El usuario reabre un servicio coordinado con localidad ya guardada
- **WHEN** el usuario abre un servicio de sepelio existente que ya tiene un valor guardado en
  `COD_LOCALIDAD_SALA_SEP`
- **THEN** el control `localidadsala` muestra esa localidad, y el valor permanece sin cambios después
  de que termina de cargar toda la pantalla (incluyendo el repintado de `ddlSal`)

#### Scenario: El usuario reabre un servicio coordinado sin localidad guardada
- **WHEN** el usuario abre un servicio de sepelio existente cuyo `COD_LOCALIDAD_SALA_SEP` es NULL
- **THEN** el control `localidadsala` se muestra vacío y editable, sin que el evento `ONSELECTITEM` de
  `ddlSal` lo complete con la localidad genérica del domicilio de la sala

### Requirement: La localidad del domicilio de la sala no pisa la localidad del servicio
El evento `ONSELECTITEM` del control `ddlSal` (`DDLSAL_ONSELECTITEM.js`), que resuelve
`COD_LOCALIDAD_SALA`/`LOCALIDAD` desde `Get_Datos_Sala` (localidad del domicilio físico de la sala,
no del servicio), SHALL NOT sobrescribir ni deshabilitar el control `localidadsala` cuando ese evento
se dispara como efecto del repintado de `ddlSal` al reabrir un servicio coordinado ya existente.

#### Scenario: Repintar `ddlSal` al reabrir un servicio no pisa la localidad del servicio
- **WHEN** `cargarGrid()` repinta `ddlSal` con `JKSelectInstances["ddlSal"].selectItem(...)` para un
  servicio existente, y eso dispara (directa o indirectamente) el evento `ONSELECTITEM` de `ddlSal`
- **THEN** el control `localidadsala` conserva el valor de `COD_LOCALIDAD_SALA_SEP` ya pintado en vez
  de recibir `COD_LOCALIDAD_SALA`/`LOCALIDAD` (la localidad del domicilio de la sala)

#### Scenario: El usuario cambia manualmente la sala en una carga nueva
- **WHEN** el usuario, en un servicio nuevo o sin localidad propia guardada, selecciona manualmente una
  sala en `ddlSal` desde la interfaz
- **THEN** el comportamiento actual de `Get_Datos_Sala` precargando `localidadsala` con la localidad
  del domicilio de la sala (cuando exista) se mantiene sin cambios, ya que no hay un valor de servicio
  guardado que proteger

### Requirement: El guardado no sobrescribe la localidad con un valor vacío por un repintado incorrecto
Al presionar "Guardar Cambios" (`CONTROL_FORM_100381314`, webservice `Insertar_Datos_Ser_Sala`) sobre
un servicio coordinado reabierto, sin que el usuario haya tocado el control `localidadsala`, el sistema
SHALL persistir el mismo valor de `COD_LOCALIDAD_SALA_SEP` que tenía guardado.

#### Scenario: Guardar sin tocar la localidad no la borra
- **WHEN** el usuario reabre un servicio coordinado con `COD_LOCALIDAD_SALA_SEP` guardado y hace clic
  en "Guardar Cambios" sin modificar el control `localidadsala`
- **THEN** `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` conserva el mismo valor que tenía antes de abrir
  la pantalla
