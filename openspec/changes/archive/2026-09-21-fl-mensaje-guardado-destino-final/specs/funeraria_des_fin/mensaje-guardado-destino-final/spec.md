## Purpose

Deja registrado en el historial de mensajes del servicio de sepelio un mensaje que refleje con
precisión si el destino final se cargó por primera vez o se modificó, y con qué datos, para que el
historial sea útil al revisarlo después.

## ADDED Requirements

### Requirement: Mensaje diferenciado al guardar destino final

Al guardar destino final desde `guardarF()` en `funeraria_des_fin` (bajo
`existePrecompilador("PRJ_SANTA_ROSA")`), el sistema SHALL insertar en el servicio de sepelio
(`agregarMensajeModSepelio` / webservice `Insertar_Mensaje_x_Fuente`) un mensaje cuyo contenido
depende de si es la primera carga de los datos de destino final o una modificación de datos ya
cargados, determinado a partir del snapshot previo cargado por `cargarDatos()` en `jsonData`.

#### Scenario: Primera carga de destino final

- **WHEN** se guarda destino final (`guardarF()`) y `jsonData.COD_ENTIDAD_DESTINO` era `null` antes
  de guardar (no había destino final cargado previamente para ese `COD_SERVICIO_SEPELIO`)
- **THEN** el mensaje insertado incluye, como mínimo, el destino final elegido (`ddlDesFin`), la
  fecha de salida de compromiso (`FecSalCom`) y la fecha de logística de salida (`FecLogSal`)

#### Scenario: Modificación de destino final ya cargado

- **WHEN** se guarda destino final (`guardarF()`) y `jsonData.COD_ENTIDAD_DESTINO` ya tenía un valor
  cargado antes de guardar
- **THEN** el mensaje insertado indica que se trata de una modificación del destino final

#### Scenario: Guardado exitoso pero webservice de mensaje falla

- **WHEN** `Insertar_Dest_Final`/`Insertar_Dest_Final_Futuro` responde sin error (`COD_ERROR` nulo o
  `0`) pero la posterior inserción del mensaje (`agregarMensajeModSepelio`) falla
- **THEN** el guardado del destino final se considera igualmente exitoso (se muestra
  `"Destino final actualizado correctamente"` y se redirige a `URL`) -- la falla al insertar el
  mensaje no revierte ni bloquea el guardado
