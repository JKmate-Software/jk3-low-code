# listado-contratos-prevision Specification

## Purpose

Dar visibilidad propia a los contratos de previsión de un servicio sepelio, separados de los
contratos de prenecesidad, mediante un formulario nuevo accesible solo cuando el tipo de servicio
lo habilita.

## Requirements

### Requirement: Listado de contratos de previsión
El sistema SHALL mostrar en un formulario nuevo (`funeraria_contratos_prevision`) los contratos de
previsión (filas de `CONFIG_CUOTAS_PERIODICAS` vinculadas vía `CONFIG_CUOTA_PER_CLIENTES`) del
servicio sepelio actual (`COD_SERVICIO_SEPELIO`).

La acción "Eliminar" que ofrece `/abm/funeraria_contratos` para prenecesidad NO se replica en este
requirement: opera sobre `COD_CONTRATO` (tabla `CONTRATOS`), que no identifica una fila de previsión,
y no existe una operación equivalente segura (desvincularía la cuota periódica del servicio) --
confirmado con el developer que no corresponde exponerla acá.

#### Scenario: Servicio con contratos de previsión
- **WHEN** se carga `funeraria_contratos_prevision` para un `COD_SERVICIO_SEPELIO` que tiene
  contratos de previsión vinculados
- **THEN** la grilla del formulario lista esos contratos, excluyendo los de prenecesidad

### Requirement: Ver detalle de artículos cubiertos por una fila de previsión
El sistema SHALL permitir, desde una fila de la grilla de `funeraria_contratos_prevision`, ver el
detalle de los artículos del servicio cubiertos por esa configuración de previsión
(`SERVICIO_SEPELIO_ARTICULOS` filtrado por `COD_SERVICIO_SEPELIO` y `COD_CONFIGURACION` de la fila),
mismo patrón visual (modal + grilla) que usa `/abm/funeraria_contratos` para prenecesidad.

#### Scenario: Ver detalle de una fila de previsión
- **WHEN** el usuario hace click en "Ver detalle" sobre una fila de la grilla de contratos de
  previsión
- **THEN** el sistema muestra en un modal los artículos del servicio cubiertos por esa configuración
  de previsión (código, descripción, cantidad, monto)

#### Scenario: Configuración sin artículos cubiertos
- **WHEN** el usuario hace click en "Ver detalle" sobre una fila cuya configuración de previsión no
  tiene artículos cargados en `SERVICIO_SEPELIO_ARTICULOS` para ese servicio
- **THEN** el sistema muestra el modal con el detalle vacío (sin artículos), sin error

### Requirement: Acceso condicionado desde el menú lateral de funeraria
El sistema SHALL agregar un ítem nuevo al menú lateral de funeraria (`PROC_GET_MENU_LAT_FUN`) que
apunte a `funeraria_contratos_prevision`, visible únicamente cuando
`TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1` para el tipo de servicio del `COD_SERVICIO_SEPELIO`
consultado -- mismo patrón que el resto de los ítems `HAB_*` del procedure.

#### Scenario: Tipo de servicio habilita contratos de previsión
- **WHEN** se resuelve el menú lateral para un servicio cuyo `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`
  es `1`
- **THEN** el menú incluye el ítem "Contratos de Previsión" apuntando a
  `funeraria_contratos_prevision`

#### Scenario: Tipo de servicio no habilita contratos de previsión
- **WHEN** se resuelve el menú lateral para un servicio cuyo `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`
  es `0` o `NULL`
- **THEN** el menú NO incluye el ítem "Contratos de Previsión"
