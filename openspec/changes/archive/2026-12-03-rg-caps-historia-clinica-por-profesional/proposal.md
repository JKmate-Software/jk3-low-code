**Tarea JKmate:** #7104 -- CAPS - Teleconsulta: historial de consultas del paciente solo del profesional logueado

## Why

En CAPS, el historial de consultas que Teleconsulta muestra al médico trae todas las consultas del
paciente, de cualquier profesional. El cliente pide que cada médico vea solo las consultas que él
mismo hizo. Ya existe un webservice que filtra por profesional (`get_consultas_historia_clinica`), pero
el formulario no lo usa.

En Historias Clínicas, el filtro "Fecha desde" arranca en el inicio del mes, y el médico ve solo un mes
de consultas al actualizar.

## What Changes

- Con `PRJ_CAPS`, el historial de consultas del paciente (`#datosconsultas`) se carga con
  `get_consultas_historia_clinica` (`PROC_GET_HIST_CLI_CONSULT_FILT`), pasando `COD_CLIENTE` y
  `PCOD_PROFESIONAL` = médico logueado (`user.COD_MEDICO` de la sesión). Solo se muestran las
  consultas de ese profesional.
- Aplica a todas las cargas del historial: al abrir el formulario y en cada recarga después de guardar.
- En CAPS aparecen también las consultas de orientación (`TIPOS_CONSULTAS_MEDICAS.ES_ORIENTACION = 1`),
  que el SP actual excluye y el nuevo no. Decisión aceptada por el desarrollador.
- Sin `PRJ_CAPS` no cambia nada: se sigue usando `getConsultasHC` (`PROC_GET_HIST_CLI_CONSULTAS`).
- Si falla la carga del historial, el error se muestra con `BSAlert` en todos los clientes (hoy solo
  queda en consola).
- Con `PRJ_CAPS`, `abm/historias_clinicas` inicializa `#fecha_desde` un año atrás. Al hacer clic en
  `btnActualizar`, `get_consultas_historia_clinica` recibe `PFECHA_DESDE` con esa fecha. La primera
  carga al abrir (`getConsultasHC`) no cambia.

## Capabilities

### New Capabilities
- `teleconsulta/historial-consultas-paciente`: qué consultas previas del paciente ve el médico en
  Teleconsulta y cómo se informa un error al cargarlas.
- `historias_clinicas/filtro-consultas-fecha-desde`: desde qué fecha arranca el filtro de consultas
  de Historias Clínicas en CAPS.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código/formulario**: `JK3-ADA/Forms/1000010148-teleconsulta/eventos/1000010148-FORM_SCRIPTS.js`,
  función `obtenerconsultas` (evento SCRIPT existente; se edita el `.js`). Sin cambios de controles.
- **Código/formulario**: `JK3-ADA/Forms/1000010192-historias_clinicas/eventos/1000010192-FORM_ONLOAD.js`
  (evento existente; se edita el `.js`). `BTNACTUALIZAR_CLICK` no cambia. Sin dependencias nuevas:
  `get_consultas_historia_clinica` ya está linkeado a ese formulario.
- **Tools MCP**: `linkear_webservice_formulario` (webservice `get_consultas_historia_clinica`, cod
  111741884) y `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `PROC_GET_HIST_CLI_CONSULT_FILT` y `PROC_GET_HIST_CLI_CONSULTAS`
  existen en la base de CAPS (`testing-caps`) y no en DESARROLLO; la prueba se hace en CAPS.
- **Dependencias**: declarar `get_consultas_historia_clinica` en `dependencias/dependencias.json` (lo
  hace el linkeo). `getConsultasHC` sigue linkeado para el resto de los clientes.
- **Objetos compartidos**: no se modifica ningún SP, webservice, browser ni reporte; solo se consume
  un webservice existente.
