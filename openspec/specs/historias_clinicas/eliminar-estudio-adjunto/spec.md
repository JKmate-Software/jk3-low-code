# eliminar-estudio-adjunto Specification

## Purpose

Permitir que un usuario administrativo (no médico) dé de baja un estudio adjunto del paciente desde la
modal "Ver archivos" de `abm/historias_clinicas`, con confirmación previa y dejando registro de quién y
cuándo lo eliminó, sin borrar el archivo físico.

## Requirements

### Requirement: Botón eliminar solo para usuarios no médicos
En la modal "Ver archivos" (`modaldetallemenu`, abierta con `btnVerEstudios`), cada fila de estudio
SHALL mostrar al lado del botón "Ver" un botón con ícono `fa-trash` para eliminar el archivo, solo
cuando el usuario logueado no es médico (`user.COD_MEDICO` de la sesión vacío, 0 o sin valor). Para
un usuario médico, la fila SHALL mostrarse como hasta ahora, sin ese botón.

#### Scenario: Usuario administrativo abre la modal
- **WHEN** un usuario sin `COD_MEDICO` en `USUARIOS` presiona `btnVerEstudios` en un paciente con estudios
- **THEN** cada fila de `#body_grilla_modal` muestra el botón "Ver" y, a su lado, el botón `fa-trash`

#### Scenario: Usuario médico abre la modal
- **WHEN** un usuario con `COD_MEDICO` cargado en `USUARIOS` presiona `btnVerEstudios`
- **THEN** las filas muestran solo el botón "Ver", sin botón `fa-trash`

### Requirement: Confirmación antes de eliminar
Al presionar el botón `fa-trash` de una fila, el formulario SHALL pedir confirmación con `BSConfirm`,
nombrando el título del estudio, antes de invocar el webservice `PROC_DAR_BAJA_ARCHIVOS_INF_HC`. Si el
usuario cancela, no SHALL invocarse el webservice ni cambiar la lista.

#### Scenario: Usuario cancela la confirmación
- **WHEN** el usuario presiona `fa-trash` y cancela en el `BSConfirm`
- **THEN** no se invoca `PROC_DAR_BAJA_ARCHIVOS_INF_HC` y la fila sigue en la lista

#### Scenario: Usuario confirma
- **WHEN** el usuario presiona `fa-trash` y acepta en el `BSConfirm`
- **THEN** se invoca `PROC_DAR_BAJA_ARCHIVOS_INF_HC` con el `COD_ARCHIVO_INFORME_H_C` de esa fila y el `COD_USUARIO` logueado

### Requirement: Baja lógica con auditoría
`PROC_DAR_BAJA_ARCHIVOS_INF_HC` SHALL dar de baja el archivo marcando `ARCHIVOS_INFORMES_H_C.ELIMINADO = 1`
y guardando `COD_USUARIO_ELIMINA` con el usuario recibido; `FECHA_HORA_ELIMINA` SHALL quedar con la
fecha y hora de la baja. El registro no SHALL borrarse de la tabla ni el archivo físico del servidor.
Devuelve `RESULTADO = 1` y `MENSAJE_ERROR` nulo.

#### Scenario: Baja exitosa
- **WHEN** un usuario no médico confirma la baja de un archivo activo
- **THEN** la fila de `ARCHIVOS_INFORMES_H_C` queda con `ELIMINADO = 1`, `COD_USUARIO_ELIMINA` = ese usuario y `FECHA_HORA_ELIMINA` cargada, y el SP devuelve `RESULTADO = 1`

### Requirement: Validación en la base
`PROC_DAR_BAJA_ARCHIVOS_INF_HC` SHALL rechazar la baja con `RESULTADO = 0` y un `MENSAJE_ERROR`
descriptivo, sin modificar datos, cuando: falta algún parámetro; el usuario no existe en `USUARIOS`;
el usuario es médico (`USUARIOS.COD_MEDICO` distinto de nulo y de 0); el archivo no existe; o el archivo ya está dado
de baja. La validación SHALL aplicarse aunque el webservice se invoque sin pasar por el botón.

#### Scenario: Usuario médico invoca la baja
- **WHEN** se invoca `PROC_DAR_BAJA_ARCHIVOS_INF_HC` con el `COD_USUARIO` de un médico
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que indica que solo un usuario administrativo puede eliminar estudios, y el archivo sigue con `ELIMINADO = 0`

#### Scenario: Archivo ya eliminado
- **WHEN** se invoca la baja de un archivo con `ELIMINADO = 1`
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que indica que el archivo ya fue eliminado, y `COD_USUARIO_ELIMINA`/`FECHA_HORA_ELIMINA` no cambian

#### Scenario: Archivo inexistente
- **WHEN** se invoca la baja con un `COD_ARCHIVO_INFORME_H_C` que no existe
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que indica que el archivo no existe

### Requirement: Resultado visible y lista actualizada
Después de invocar la baja, el formulario SHALL: si `RESULTADO = 1`, informar el éxito y volver a cargar
la lista de la modal sin el archivo eliminado; si `RESULTADO != 1`, mostrar `MENSAJE_ERROR` con
`BSAlert` sin cambiar la lista; si la invocación falla, mostrar el error con `BSAlert`. Si el paciente
se queda sin estudios, SHALL cerrarse la modal y avisarse como hoy cuando no hay estudios.

#### Scenario: Baja exitosa con más estudios
- **WHEN** la baja devuelve `RESULTADO = 1` y al paciente le quedan otros estudios
- **THEN** se notifica el éxito y la modal se recarga con `getInformesAdjuntosXClientes`, sin la fila eliminada

#### Scenario: Era el último estudio
- **WHEN** la baja devuelve `RESULTADO = 1` y el paciente no tiene más estudios activos
- **THEN** la modal se cierra y se muestra el aviso de que no hay estudios

#### Scenario: El SP rechaza la baja
- **WHEN** la baja devuelve `RESULTADO = 0`
- **THEN** se muestra un `BSAlert` con el `MENSAJE_ERROR` y la lista no cambia

### Requirement: Listado sin estudios eliminados y con su clave
`PROC_GET_INFORMES_ADJUNTOS_HC` SHALL devolver solo archivos con `ELIMINADO` nulo o 0 e incluir en su
salida `COD_ARCHIVO_INFORME_H_C`. El tipo y la fecha del informe de cada fila SHALL corresponder a
esa fila: un archivo sin informe asociado no SHALL mostrar el tipo ni la fecha de otro.

#### Scenario: Archivo eliminado no se lista
- **WHEN** se consulta `getInformesAdjuntosXClientes` de un paciente con un archivo `ELIMINADO = 1`
- **THEN** ese archivo no aparece en el resultado

#### Scenario: Archivo sin informe asociado
- **WHEN** el paciente tiene un archivo con informe y luego otro sin `COD_INFORME_H_C`
- **THEN** la fila del archivo sin informe devuelve `COD_TIPO_INFORME` y `TIPO_INFORME` nulos, no los de la fila anterior
