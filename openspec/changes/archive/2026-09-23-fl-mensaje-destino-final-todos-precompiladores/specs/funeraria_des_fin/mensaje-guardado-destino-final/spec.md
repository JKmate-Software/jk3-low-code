## MODIFIED Requirements

### Requirement: Mensaje diferenciado al guardar destino final fuera de PRJ_SANTA_ROSA

Al guardar destino final desde `guardarF()` en `funeraria_des_fin`, cuando el precompilador activo
NO es `PRJ_SANTA_ROSA` (cualquier otro precompilador -- `PRJ_MEXICO`, `PRJ_ECUADOR`, `PRJ_COLOMBIA`,
`PRJ_CHILE`, `PRJ_ARGENTINA`, `PRJ_FUTURO` -- o ninguno), el sistema SHALL insertar en el servicio
de sepelio (`agregarMensajeModSepelio` / webservice `Insertar_Mensaje_x_Fuente`) un mensaje cuyo
contenido depende de si es la primera carga de los datos de destino final o una modificación de
datos ya cargados, determinado a partir del snapshot previo cargado por `cargarDatos()` en
`jsonData`.

#### Scenario: Primera carga de destino final, sin PRJ_SANTA_ROSA

- **WHEN** se guarda destino final (`guardarF()`), `existePrecompilador("PRJ_SANTA_ROSA")` es
  falso, y `jsonData.COD_ENTIDAD_DESTINO` era `null` antes de guardar (no había destino final
  cargado previamente para ese `COD_SERVICIO_SEPELIO`)
- **THEN** el mensaje insertado incluye, como mínimo, el destino final elegido (`ddlDesFin`), la
  fecha de salida de compromiso (`FecSalCom`) y la fecha de logística de salida (`FecLogSal`)

#### Scenario: Modificación de destino final ya cargado, sin PRJ_SANTA_ROSA

- **WHEN** se guarda destino final (`guardarF()`), `existePrecompilador("PRJ_SANTA_ROSA")` es
  falso, y `jsonData.COD_ENTIDAD_DESTINO` ya tenía un valor cargado antes de guardar
- **THEN** el mensaje insertado indica que se trata de una modificación del destino final
  (`"Modificar destino final"`)

#### Scenario: Guardado exitoso pero webservice de mensaje falla

- **WHEN** `Insertar_Dest_Final`/`Insertar_Dest_Final_Futuro` responde sin error (`COD_ERROR` nulo o
  `0`) pero la posterior inserción del mensaje (`agregarMensajeModSepelio`) falla
- **THEN** el guardado del destino final se considera igualmente exitoso (se muestra
  `"Destino final actualizado correctamente"` y se redirige a `URL`) -- la falla al insertar el
  mensaje no revierte ni bloquea el guardado

## ADDED Requirements

### Requirement: Mensaje fijo al guardar destino final bajo PRJ_SANTA_ROSA

Al guardar destino final desde `guardarF()` en `funeraria_des_fin`, cuando
`existePrecompilador("PRJ_SANTA_ROSA")` es verdadero, el sistema SHALL seguir insertando siempre el
mismo texto fijo `"Modificar destino final"` -- sin distinguir alta de modificación -- exactamente
el comportamiento previo al change `2026-09-21-fl-mensaje-guardado-destino-final` (Tarea JKmate
#6087). Esta rama no se modifica en el change actual.

#### Scenario: Guardado bajo PRJ_SANTA_ROSA, primera carga

- **WHEN** se guarda destino final (`guardarF()`), `existePrecompilador("PRJ_SANTA_ROSA")` es
  verdadero, y `jsonData.COD_ENTIDAD_DESTINO` era `null` antes de guardar
- **THEN** el mensaje insertado es el texto fijo `"Modificar destino final"` (no incluye destino ni
  fechas)

#### Scenario: Guardado bajo PRJ_SANTA_ROSA, modificación

- **WHEN** se guarda destino final (`guardarF()`), `existePrecompilador("PRJ_SANTA_ROSA")` es
  verdadero, y `jsonData.COD_ENTIDAD_DESTINO` ya tenía un valor cargado antes de guardar
- **THEN** el mensaje insertado es el texto fijo `"Modificar destino final"`
