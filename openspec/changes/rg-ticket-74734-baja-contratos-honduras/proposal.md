**Tarea JKmate:** #7091 -- Migrar a web la eliminación de contratos de Honduras (Baja de Contratos con PRJ_HONDURAS)
**Ticket JKmate:** #74734 -- Formulario Eliminacion contratos

## Why

Inmobiliaria de Cortés (Honduras) rescinde contratos desde el formulario de escritorio "Eliminación
Contrato" (Delphi, `moduloparque\EliminacionContratos.pas`), que borra el contrato y libera la parcela
y sus lugares para que dejen de aparecer en la consulta general. El cliente necesita hacerlo desde la
web. Además, el Delphi borra sin dejar rastro consultable: un auditor no puede saber qué contrato se
eliminó, de quién era, quién lo hizo ni por qué.

## What Changes

- Rama `PRJ_HONDURAS` en el formulario web **Baja de Contratos** (`abm/baja_contratos`, 100384986),
  sin cambiar el comportamiento de Tepic, Durán, Futuro ni la rama genérica:
  - `onLoad` muestra solo lo que usa la eliminación de Honduras (cliente/propuesta, contrato,
    descripción, fecha del contrato, estado y tipo de la propuesta, estado de lugar, estado de
    parcela, motivo de baja y observaciones) y oculta el resto (NC, talonarios, perfil de
    facturación, descuentos, demás estados, fecha/hora de baja, etc.).
  - Dos controles nuevos de solo lectura, **Estado Propuesta** y **Tipo Propuesta**, como en el
    Delphi, visibles solo con `PRJ_HONDURAS`.
  - Grabar valida estado de lugar, estado de parcela y observación, corre los avisos de
    `PROC_CTRL_MSG_CONTRATO_BAJA` (igual que hoy), pide confirmación ("¿Confirma eliminar el contrato
    Nro X?") e invoca el webservice nuevo.
- SP nuevo `PROC_DEL_CONTRATO_HONDURAS` (contrato `RESULTADO`/`MENSAJE_ERROR`) que reproduce la
  eliminación del Delphi en una sola transacción, con las validaciones corregidas: rechaza la baja si
  el contrato tiene inhumaciones, títulos vigentes o cuotas pagadas (por el vínculo real
  `CONTRATOS.COD_PLAN_VENTA`). No borra planes de venta ni créditos.
- Auditoría:
  - Tabla nueva `CONTRATOS_ELIMINADOS` con una foto del contrato antes del borrado (contrato,
    propuesta, descripción, fecha, importe, titulares, parcela, lugares, estados anterior y nuevo,
    motivo, observación, usuario, fecha y hora).
  - Observación obligatoria; motivo de baja obligatorio solo si el cliente tiene motivos cargados en
    `MOTIVOS_BAJAS_CONTRATOS` (hoy vacía en Honduras).
  - `HIST_ESTADOS_PARCELAS.OBSERVACIONES` incluye el número de contrato y la propuesta.

## Capabilities

### New Capabilities
- `baja_contratos/eliminacion-contrato-honduras`: eliminación física de un contrato para Honduras
  desde Baja de Contratos, con validaciones, liberación de parcela y lugares, y registro de auditoría.

### Modified Capabilities
_Ninguna._ No hay specs previas de `baja_contratos`; las ramas existentes no cambian.

## Impact

- **Formulario**: `JK3-ADA/Forms/100384986-baja_contratos/`
  - `eventos/100384986-FORM_ONLOAD.js`: rama `PRJ_HONDURAS` (ocultar/mostrar).
  - `eventos/100384986-FORM_SCRIPTS.js`: `validarBajaContrato`, `continuarBaja`, `limpiarForm` y
    funciones nuevas de la rama Honduras.
  - `eventos/100384986-10038766-CONTROL_FORM_10038766_CLICK.js` (Buscar por cliente) y
    `eventos/100384986-10038768-CONTROL_FORM_10038768_CLICK.js` (Buscar por propuesta): llenar
    Estado/Tipo Propuesta.
- **Tools MCP**: `crear_control` (2 STATIC), `crear_webservice_desde_procedure`
  (`PROC_DEL_CONTRATO_HONDURAS`, linkeado al formulario), `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/baja_contratos/pendientes/`):
  - `CREATE TABLE CONTRATOS_ELIMINADOS` + `GEN_CONTRATOS_ELIMINADOS` (nuevos).
  - `CREATE PROCEDURE PROC_DEL_CONTRATO_HONDURAS` (nuevo).
  - Sin cambios sobre objetos existentes (no hay rollback).
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservice `PROC_DEL_CONTRATO_HONDURAS`.
- **Objetos existentes modificados**: ninguno (SP, webservice, browser o reporte); no aplica
  `JKMT_DONDE_SE_USA`. Se reutilizan sin cambios `PROC_CTRL_MSG_CONTRATO_BAJA`, `buscarClienteSAC`,
  `buscarContratosTitular`, `buscarPropuestaxLegajo` y `PROC_GET_CONTRATO_X_PROPUESTA`.
- **Riesgo**: el borrado de `CONTRATOS` falla si el contrato tiene filas en tablas con FK sin cascada
  (descuentos, escaneos, servicios de sepelio, liquidaciones, etc.); el error de la base se propaga
  al usuario y no se modifica nada.
- **Pase**: los scripts se aplican en DESARROLLO por el flujo de `db-scripts/`; en la base de Honduras
  los corre el desarrollador a mano.
