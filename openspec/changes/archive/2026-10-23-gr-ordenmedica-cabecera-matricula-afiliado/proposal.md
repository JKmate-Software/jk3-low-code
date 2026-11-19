**Tarea JKmate:** #6435 -- Orden Médica - Cabecera: médico (matrícula) y paciente (nro. de afiliado) igual que en Recetario

## Why

El ABM Orden Médica (`1000010195-ordenmedica`) se rearma sobre el modelo del Recetario
(`1000010155-recetario`). La base y los webservices ya aceptan `COD_MATRICULA_MEDICO` y
`NRO_AFILIADO` (changes `ordenmedica-nuevos-campos-bd` y `gr-ordenmedica-ws-nuevos-campos`), pero la
cabecera de la pantalla todavía no los pide ni los muestra.

## What Changes

- Cabecera (`CONTROL_FORM_11208982`): nuevo SELECT AJAX `cbo_matricula` ("Matrícula médico") con el
  mismo `DATASET` que `cbo_matricula` del Recetario (SQL directo sobre `MATRICULAS_MEDICOS` +
  `TIPOS_MATRICULAS_MEDICOS`), filtrado por el médico de la sesión en su evento `onSearch`
  (`JKSelectInstances['cbo_matricula'].filtros = {COD_PROVEEDOR: _cod_proveedor}`).
- Cabecera: nuevo INPUT TEXT `NRO_AFILIADO` ("Nro. afiliado"), de carga manual, hasta 50
  caracteres.
- Los dos controles van a continuación de `COD_TIPO_ORDEN_MEDICA`, con `col-md-4`.
- Al generar la orden (`BGENERAR` → `insertarOrdenMedica()`): si falta la matrícula o el nro. de
  afiliado, se avisa con `BSAlert` y no se genera. Si están, se envían `COD_MATRICULA_MEDICO` y
  `NRO_AFILIADO` a `setInsertaOrdenMed`.
- Al abrir una orden existente (`getOrdenMedica()`): se muestran la matrícula (`selectItem` con
  código y descripción) y el nro. de afiliado grabados.
- `PROC_GET_ORDEN_MEDICA` agrega la salida `MATRICULA_MEDICO` (`CODIGO || MATRICULA`, la misma
  descripción del combo) para poder hacer el `selectItem` al reabrir.
- El encabezado del paciente (`nompacientedetalle`) y la forma de obtener médico (`_cod_proveedor`) y
  paciente (`_cod_cliente`) no cambian.

## Capabilities

### New Capabilities
- `ordenmedica/cabecera-medico-paciente`: cómo la cabecera del ABM Orden Médica identifica la
  matrícula del médico y el nro. de afiliado del paciente, los exige al generar la orden y los
  muestra al reabrirla.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`:
  - Controles nuevos `cbo_matricula` y `NRO_AFILIADO` en `CONTROL_FORM_11208982`.
  - Evento nuevo `CBO_MATRICULA_ONSEARCH`.
  - `eventos/1000010195-FORM_SCRIPTS.js`: `insertarOrdenMedica()` y `getOrdenMedica()`.
- **Tools MCP para cambio estructural**: `crear_control` (x2), `mover_control` (x2),
  `crear_evento_control` (`onSearch`), `compilar_y_previsualizar`. `FORM_SCRIPTS.js` es un evento
  existente: se edita el `.js` con el código completo.
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_GET_ORDEN_MEDICA` (salida nueva `MATRICULA_MEDICO` al
  final). Script en `db-scripts/ordenmedica/pendientes/proc-get-orden-medica-matricula.sql`, con
  respaldo previo en `rollback/`. Sin cambios de esquema de tablas.
- **Dependencias nuevas en `dependencias.json`**: ninguna. El combo usa SQL directo y no un
  webservice. Los webservices de orden médica que ya usa el formulario siguen sin declararse; eso
  queda fuera de alcance.
- **Consumidores** (`JKMT_DONDE_SE_USA`, 2026-10-23):
  - `PROC_GET_ORDEN_MEDICA` → `getOrdenMedica` (`select *`) → `abm/ordenmedica` (riesgo BAJO, solo
    se agrega un campo de resultado). No tiene otros consumidores.
- **Convención**: el `DATASET` de `cbo_matricula` es SQL directo y no un SP. Esto no cumple CTRL-01
  (`docs/convenciones/preferencias-formularios.md`), por decisión del desarrollador: es el mismo
  dataset del Recetario.
