**Tarea JKmate:** #7233 -- CAPS - Historias Clinicas: eliminar estudios adjuntos del paciente (solo usuarios no medicos)

## Why

En `abm/historias_clinicas`, la modal "Ver archivos" (`modaldetallemenu`, botón `btnVerEstudios`) lista
los estudios adjuntos del paciente, pero no permite eliminarlos. Un archivo cargado por error queda
para siempre en la historia clínica. Se pide poder darlo de baja desde esa misma modal, solo por
usuarios administrativos (no médicos), con confirmación previa. Pedido interno de Seba para CAPS, sin
ticket.

## What Changes

- Cada fila de la modal "Ver archivos" de `abm/historias_clinicas` muestra, al lado del botón "Ver", un
  botón con ícono `fa-trash` para eliminar el archivo, **solo si el usuario logueado no es médico**
  (`user.COD_MEDICO` de la sesión vacío o 0).
- Al presionarlo, se pide confirmación con `BSConfirm`. Si se acepta, se invoca el webservice nuevo
  `PROC_DAR_BAJA_ARCHIVOS_INF_HC`. Si el SP rechaza, se muestra su `MENSAJE_ERROR`; si da OK, se
  recarga la lista.
- Baja **lógica**: `ARCHIVOS_INFORMES_H_C.ELIMINADO = 1`, con `COD_USUARIO_ELIMINA` y
  `FECHA_HORA_ELIMINA`. El archivo físico no se borra.
- `PROC_DAR_BAJA_ARCHIVOS_INF_HC` valida en la base que el usuario exista y no sea médico
  (`USUARIOS.COD_MEDICO` nulo), y que el archivo exista y no esté dado de baja. Devuelve el contrato
  `RESULTADO`/`MENSAJE_ERROR`. La regla no depende solo de ocultar el botón.
- `PROC_GET_INFORMES_ADJUNTOS_HC` agrega a su salida `COD_ARCHIVO_INFORME_H_C` (la clave del archivo).
  Además limpia el tipo y la fecha del informe en cada fila, para que un archivo sin informe asociado
  no arrastre los de la fila anterior.
- En DESARROLLO se crean los objetos que hoy solo existen en CAPS: las columnas de baja de
  `ARCHIVOS_INFORMES_H_C`, su trigger y los dos SPs. Así "Ver Estudios" funciona y se puede probar en
  DESARROLLO.
- En CAPS (`testing-caps` y luego producción) se aplican a mano solo los dos SPs modificados.
- **BREAKING (solo CAPS, sin consumidores)**: la salida de `PROC_DAR_BAJA_ARCHIVOS_INF_HC` pasa de
  `RESULTADO`/`MENSAJE VARCHAR(50)` a `RESULTADO`/`MENSAJE_ERROR VARCHAR(500)`. No lo usa ningún
  webservice ni formulario.

## Capabilities

### New Capabilities
- `historias_clinicas/eliminar-estudio-adjunto`: quién puede eliminar un estudio adjunto del paciente
  desde la modal "Ver archivos", con qué confirmación, y qué pasa con el registro y la lista.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código/formulario**: `JK3-ADA/Forms/1000010192-historias_clinicas/eventos/1000010192-FORM_SCRIPTS.js`,
  función `modalmisestudios()` y una función nueva de baja (evento SCRIPT existente; se edita el `.js`).
  Sin cambios de controles: la fila de la modal se arma en JS.
- **Tools MCP**: `crear_webservice_desde_procedure` (`PROC_DAR_BAJA_ARCHIVOS_INF_HC`, formulario
  1000010192) y `compilar_y_previsualizar`.
- **BD DESARROLLO** (flujo `db-scripts/historias_clinicas/pendientes/`):
  - `ALTER TABLE ARCHIVOS_INFORMES_H_C`: agrega `ELIMINADO`, `COD_USUARIO_ELIMINA` y
    `FECHA_HORA_ELIMINA`, y también `COD_INFORME_H_C` con su FK a `INFORMES_HIST_CLINICAS`, que
    existe en CAPS y faltaba en DESARROLLO (lo usa el SP del listado).
  - Trigger nuevo `TR_ARCHIVOS_INFORMES_H_C_BI_UPD`.
  - SPs `PROC_GET_INFORMES_ADJUNTOS_HC` y `PROC_DAR_BAJA_ARCHIVOS_INF_HC`, nuevos en DESARROLLO.
- **BD CAPS** (a mano, `db-scripts/historias_clinicas/otras-bases/`): `CREATE OR ALTER` de los dos SPs,
  con respaldo previo en `rollback/`. La tabla y el trigger ya existen en CAPS.
- **Dependencias**: `PROC_DAR_BAJA_ARCHIVOS_INF_HC` queda en `dependencias/dependencias.json` de
  historias_clinicas (lo hace la tool). `getInformesAdjuntosXClientes` ya está declarado.
- **Consumidores de `PROC_GET_INFORMES_ADJUNTOS_HC`** (`JKMT_DONDE_SE_USA`, cambio: agregar un campo
  de resultado), todos con **riesgo BAJO**: el webservice hace `SELECT *` y los formularios leen
  campos por nombre.
  - `abm/historias_clinicas` (riesgo BAJO): `getInformesAdjuntosXClientes`; es el formulario del
    change.
  - `abm/teleconsulta` (riesgo BAJO): `getInformesAdjuntosXClientes`; ignora el campo nuevo.
  - `abm/miagendamenu` (riesgo BAJO): `getInformesAdjuntosXClientes`; ignora el campo nuevo.
  - `abm/misdocumentos` (riesgo BAJO): `getInformesAdjuntosXClientes`; ignora el campo nuevo.
  - `abm/InformesPaciente` (riesgo BAJO): webservice `PROC_GET_INFORMES_ADJUNTOS_HC`; ignora el campo
    nuevo.
  - La limpieza de tipo y fecha por fila cambia solo la lógica interna. Corrige un valor arrastrado de
    la fila anterior, no lo quita.
- **Consumidores de `PROC_DAR_BAJA_ARCHIVOS_INF_HC`**: ninguno, ni en `JKMT_DONDE_SE_USA` ni en
  webservices de CAPS.
- **Consumidores Delphi**: ninguno. Los dos SPs no figuran en el índice `sp-usos.json` (2026-12-11),
  y la búsqueda directa de palabra completa sobre `.pas`/`.dfm` de `C:\Delphi` (2026-12-14) no
  encontró `PROC_GET_INFORMES_ADJUNTOS_HC`, `PROC_DAR_BAJA_ARCHIVOS_INF_HC` ni `ARCHIVOS_INFORMES_H_C`.

## Fuera de alcance

- Borrar el archivo físico del servidor (carpeta `telemedicina`).
- Eliminar adjuntos desde teleconsulta, MI AGENDA MENU, MIS DOCUMENTOS o InformesPaciente.
- La fecha que muestra cada fila: el JS usa `FECHA_HORA`, que el SP no devuelve. Se deja como está.
- Reemplazar el `alert` del callback de error del listado (código existente).
