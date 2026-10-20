# salidas_funeraria_instalacion/observaciones-instalacion-listado-dia Specification

## Purpose

Muestra en el listado de `abm/salidasFunerariaInstalacion` las observaciones propias de la etapa de
instalación de cada servicio, cuando existen, para que el operador de instalación vea la
instrucción que le corresponde sin tener que abrir el registro del servicio.

## Requirements

### Requirement: Fila de observaciones de instalación por servicio
`PROC_GET_SALIDAS_FUN_DIA_INST` SHALL devolver, en la columna `OBSERVACIONES_DEST_FINAL` de su
resultado, el valor de `SERVICIO_SEPELIO.OBSERVA_INST_SERV` (observaciones propias de la etapa de
instalación) tal cual, sin componerlo con ningún otro dato, en ambos branches del `UNION ALL`
("Instalación" y "Sin coordinación"). El nombre de la columna de salida no cambia (sigue siendo
`OBSERVACIONES_DEST_FINAL`), solo cambia el campo de origen.

`sfPintarFilas` (evento `eventos/1125813954-FORM_SCRIPTS.js`, contenedor `#sfFilas` del control
`CONTROL_FORM_11258207`) SHALL seguir agregando, mediante `sfArmarFilaObservaciones`, una fila
adicional (`sf-observaciones`) debajo de la fila principal de cada servicio cuando el valor
devuelto no sea vacío/nulo.

#### Scenario: Servicio con observación de instalación cargada
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` devuelve un servicio con
  `SERVICIO_SEPELIO.OBSERVA_INST_SERV = "Avisar al portero"`
- **THEN** el listado muestra, debajo de la fila principal de ese servicio, una fila adicional con
  el texto "Avisar al portero"

#### Scenario: Servicio sin observación de instalación
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA_INST` devuelve un servicio con
  `SERVICIO_SEPELIO.OBSERVA_INST_SERV` vacío o nulo
- **THEN** el listado no muestra fila adicional de observaciones para ese servicio, y el resto del
  listado se pinta sin romperse

#### Scenario: Servicio con observación de destino final pero sin observación de instalación
- **WHEN** un `SERVICIO_SEPELIO` tiene `OBSERVACIONES_DEST_FINAL` cargado pero
  `OBSERVA_INST_SERV` vacío/nulo
- **THEN** el listado de `abm/salidasFunerariaInstalacion` no muestra ninguna fila adicional de
  observaciones para ese servicio (la observación de destino final no debe filtrarse a la pantalla
  de instalación)

#### Scenario: Ambos branches del listado devuelven la observación de instalación
- **WHEN** existen servicios tanto en la rama "Instalación" (con `FECHA_HORA_RETIRO_INSTAL`
  asignado) como en la rama "Sin coordinación", cada uno con su propio `OBSERVA_INST_SERV`
- **THEN** ambas ramas muestran la fila adicional de observaciones con el valor de
  `OBSERVA_INST_SERV` de su propio servicio, sin mezclar valores entre ramas
