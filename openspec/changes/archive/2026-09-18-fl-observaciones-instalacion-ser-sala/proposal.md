**Tarea JKmate:** #6054 -- Analizar y agregar Observaciones de Instalación en formulario Ser Sala

## Why

El formulario Ser Sala (100385005-ser_sala) no tiene forma de registrar observaciones de instalación
para el operativo en sala (equipo, particularidades del armado, indicaciones para los operadores),
pese a que la tabla SERVICIO_SEPELIO ya tiene una columna pensada para eso (OBSERVA_INST_SERV) y el
webservice de guardado del formulario (Insertar_Datos_Ser_Sala) ya la recibe y persiste. Falta el
control de captura en el formulario y la lectura de vuelta al reabrir un servicio ya cargado.

## What Changes

- Confirmado (ver Impact): OBSERVA_INST_SERV (SERVICIO_SEPELIO, BLOB SUB_TYPE TEXT) es el campo
  correcto a reutilizar para "observaciones de instalación" en Ser Sala. Ya es persistido por
  Insertar_Datos_Ser_Sala (envuelve PROC_INGRESO_DATOS_SERVIC_SALA) sin necesidad de tocar ese
  procedure ni ese webservice.
- Se agrega un control de texto en el formulario Ser Sala, solapa "Instalación", ubicado antes del
  panel "Funciones de Operadores Instalación" (control padre CONTROL_FORM_11185492, antes de
  CONTROL_FORM_11185538), ligado a OBSERVA_INST_SERV.
- **Corrección al relevamiento preliminar de la tarea**: el webservice de lectura que realmente carga
  los datos existentes del servicio al reabrirlo es `Get_Detalle_Ser_Sep` (envuelve
  PROC_GET_DETALLE_SERV_SEPELIO) -- no `Get_Datos_Sala` como suponía la tarea (ese webservice envuelve
  PROC_GET_SALAS_SEPELIO_X_COD, que solo trae el catálogo de la sala por código, no los datos del
  servicio). `Get_Detalle_Ser_Sep` hoy no selecciona OBSERVA_INST_SERV: se necesita agregarlo al
  SELECT/RETURNS de PROC_GET_DETALLE_SERV_SEPELIO para que el nuevo control muestre el valor existente
  al reabrir un servicio.

## Capabilities

### New Capabilities
- `ser_sala/observaciones-instalacion`: captura y visualización de observaciones de instalación
  (OBSERVA_INST_SERV) en la solapa Instalación del formulario Ser Sala.

### Modified Capabilities
(ninguna -- no existe una capability previa archivada para este formulario que cubra este flujo)

## Impact

**Formulario afectado**: `JK3-ADA/Forms/100385005-ser_sala/` (Ser Sala), solapa Instalación.

**Tools MCP para el cambio estructural**: `crear_control` (nuevo control de texto ligado a
OBSERVA_INST_SERV en la solapa Instalación, antes de CONTROL_FORM_11185538), seguido de
`compilar_y_previsualizar`. No se necesita `crear_evento_*` -- el binding de datos por convención de
nombre de campo ya alcanza para que el control se guarde/lea junto con el resto del formulario
(confirmar contra la convención real del formulario al implementar).

**Cambios de BD**: modificación de un procedure EXISTENTE, `PROC_GET_DETALLE_SERV_SEPELIO` -- agregar
OBSERVA_INST_SERV (BLOB SUB_TYPE TEXT) al SELECT y a RETURNS. No requiere alterar ninguna tabla (la
columna OBSERVA_INST_SERV ya existe en SERVICIO_SEPELIO) ni tocar PROC_INGRESO_DATOS_SERVIC_SALA (ya
persiste el campo). Script a redactar en
`db-scripts/ser_sala/pendientes/agregar-observa-inst-serv-get-detalle-serv-sepelio.sql` y ejecutar
solo con confirmación explícita del desarrollador.

**Consumidores de PROC_GET_DETALLE_SERV_SEPELIO (vía JKMT_DONDE_SE_USA, webservice
`Get_Detalle_Ser_Sep`)** -- riesgo BAJO en todos los casos porque el cambio es agregar un campo de
resultado nuevo (no se quita, renombra ni cambia tipo de ningún campo existente):
- `abm/ser_sala` (este mismo formulario, FORM_SCRIPTS) -- consumidor directo del cambio, sin riesgo.
- `abm/ser_capilla` (FORM_SCRIPTS) -- riesgo BAJO. Nota aparte: `PROC_INGRESO_DATOS_SERVIC_CAPIL`
  también escribe OBSERVA_INST_SERV sobre el mismo SERVICIO_SEPELIO -- es un campo ya compartido entre
  los flujos de Capilla y Sala antes de este change (no lo introduce esta propuesta). Si Ser Capilla
  UI llega a exponer este mismo campo en el futuro, ambas pantallas editarían el mismo valor; fuera de
  alcance de este change, se deja documentado como antecedente.
- `abm/funeraria_egr_sto` (FORM_SCRIPTS y llamada sin función asociada) -- riesgo BAJO, no referencia
  el campo nuevo.
- `abm/pedido_placas` (FORM_ONLOADRECORD) -- riesgo BAJO, no referencia el campo nuevo.

**Dependencias nuevas a declarar en dependencias.json**: ninguna -- `Get_Detalle_Ser_Sep` e
`Insertar_Datos_Ser_Sala` ya están linkeados al formulario.
