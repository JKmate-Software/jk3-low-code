## Why

Cuando el CRM (`abm/crm_plan_de_prevision_costo`) vende un plan cuyo tipo de contrato es liberador de
mantención (`TIPOS_CONTRATOS.ES_LIBERADOR_MANTENCION = 1`, p. ej. "Mantención Perpetua" en Valles
Unidos), la venta no queda vinculada a la propuesta cuya mantención se libera: se crea una propuesta
nueva y la cuota de mantención original sigue activa. En Valles Unidos ya hay 324 contratos de
mantención perpetua vendidos así y 146 cuotas dadas de baja a mano. `PROC_GRABAR_PROPUESTA` ya sabe
liberar la cuota, pero el CRM nunca le pasa la propuesta relacionada ni la cuota.

## What Changes

- El formulario `crm_plan_de_prevision_costo` detecta si el plan es liberador de mantención y, en ese
  caso, muestra el bloque `#divPltPropuesta` con la modal `modalBuscadorPropuesta` para elegir la
  propuesta cuya mantención se libera. La selección es obligatoria para avanzar con "Siguiente".
- Buscador nuevo de propuestas para liberador: solo propuestas activas con contrato de parcela y
  exactamente una cuota de mantención activa (`CONFIG_CUOTAS_PERIODICAS.FECHA_BAJA IS NULL`). Las que
  no tienen mantención activa o tienen más de una no aparecen. Sin validación de lugares.
- `ws_crm_obterner_datos_del_plan` devuelve además `ES_LIBERADOR_MANTENCION` del tipo de contrato del
  plan (columna nueva, no rompe consumidores).
- `PROC_CREAR_PRE_CONTRAT_DESC_MOV`, sin cambiar su firma: si el tipo de contrato es liberador y llega
  `COD_PROPUESTA`, completa `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL` en los artículos
  del precontrato, y rechaza la propuesta si no tiene exactamente una cuota activa.
- Al aprobarse el precontrato, `PROC_GRABAR_PROPUESTA` (sin cambios) deja el contrato nuevo en la
  propuesta elegida y da de baja su cuota con el estado de la macro `EDOBAJALIB`.
- Macro `EDOBAJALIB`: en Valles Unidos con valor 26 "PERPETUA" (script aparte); en DESARROLLO como dato
  de prueba con 92 "UTILIZADO", porque ahí no existe un estado "PERPETUA".
- El ABM `abm/tipos_contratos` suma un check "Libera Mantención" ligado a
  `TIPOS_CONTRATOS.ES_LIBERADOR_MANTENCION`, para marcar desde la pantalla qué tipos de contrato
  liberan la mantención. Sin validaciones ni cambios de base.
- La rama de ampliación (`PLANES_MOV.ES_AMPLIACION`, `browserBuscadorPropuestasCRM`) no cambia.

## Capabilities

### New Capabilities
- `crm_plan_de_prevision_costo/liberador-mantencion-propuesta`: selección obligatoria de la propuesta
  cuya mantención se libera al vender un plan liberador desde el CRM, y su traslado al precontrato para
  que la aprobación dé de baja la cuota; y el check en `abm/tipos_contratos` para marcar los tipos
  liberadores.

### Modified Capabilities
_Ninguna._

## Impact

**Formulario afectado**
- `JK3-ADA/Forms/1002011632-crm_plan_de_prevision_costo/` (`abm/crm_plan_de_prevision_costo`):
  `eventos/1002011632-FORM_SCRIPTS.js` (evento existente, se edita el `.js`). No se crean ni modifican
  controles: se reutilizan `#divPltPropuesta` (HTMLBOX), `modalBuscadorPropuesta` (1117411952),
  `filtro_propuesta`, `filtro_documento` y `btnBuscarPropuesta` (1117411955).
- `JK3-ADA/Forms/1002011687-tipos_contratos/` (`abm/tipos_contratos`): control nuevo CHECKBOX (tipo 2)
  en el panel "Configuracion" (`CONTROL_FORM_100203312`), después de "Es Alquiler". Sin eventos ni JS:
  el ABM lo carga y lo graba por `CAMPO`.

**Tools MCP**
- `crear_browser`, `agregar_parametro_entrada_browser`, `agregar_columna_salida_browser`,
  `linkear_browser_formulario` (browser nuevo `BROW_PROC_LIST_PROPUESTAS_LIB_CRM`).
- `modificar_webservice` (SSQL de `ws_crm_obterner_datos_del_plan`; requiere que el desarrollador
  tome el webservice en el IDE).
- `crear_control` (y `mover_control` si hace falta ubicarlo) en `abm/tipos_contratos`.
- `compilar_y_previsualizar`.

**Base de datos (DESARROLLO, flujo `db-scripts/crm_plan_de_prevision_costo/`)**
- Nuevo: `PROC_LIST_PROPUESTAS_LIB_CRM`.
- Modificado: `PROC_CREAR_PRE_CONTRAT_DESC_MOV` (misma firma; con rollback).
- Datos de prueba: macro `EDOBAJALIB` = 92 en `CONFIGURACION_GENERAL` y `TIPOS_CONTRATOS` 21 marcado
  como liberador (plan `PLANES_MOV` 8).
- Sin cambios de esquema.
- Valles Unidos (fuera de `db-scripts/`, lo corre el desarrollador):
  `docs/explorations/crm-liberador-mantencion-EDOBAJALIB-valles-unidos-test.sql`. Los tipos
  liberadores los marca el desarrollador o el cliente desde `abm/tipos_contratos`, cuando el cliente
  lo decida.

**Consumidores de objetos existentes modificados (`JKMT_DONDE_SE_USA`)**
- `ws_crm_obterner_datos_del_plan` (columna de salida nueva → riesgo BAJO): `abm/crm_herramientas`,
  `abm/sf_cotizado`, `abm/sf_plan_de_prevision_costo`, `abm/crm_plan_de_prevision_costo`,
  `abm/crm_plan_de_prevision_3`, `abm/crm_resumen`, `abm/crm_cotizado`.
- `PROC_CREAR_PRE_CONTRAT_DESC_MOV` / `ws_crm_crear_precontrato_2` (lógica interna, misma firma →
  riesgo MEDIO): `abm/crm_herramientas`, `abm/widget_cotizar_producto`, `abm/crm_datos_cliente`,
  `abm/crm_cotizaciones`, `abm/seleccion_prospectos`, `abm/crm_plan_de_prevision_3`,
  `abm/crm_resumen`. El comportamiento solo cambia para planes liberadores con `COD_PROPUESTA`
  informado; sin propuesta, todo sigue igual.

**Dependencias a declarar en `dependencias/dependencias.json`**
- Browser `BROW_PROC_LIST_PROPUESTAS_LIB_CRM` (vía `linkear_browser_formulario`).

**Fuera de alcance**
- Rama de ampliación (`ES_AMPLIACION`), `browserBuscadorPropuestasCRM` y `PROC_GET_PROPUESTAS_CRM`.
- `PROC_GRABAR_PROPUESTA_MOV` (Valles Unidos y Chile aprueban por auditoría de precontratos con
  `PROC_GRABAR_PROPUESTA`).
- Corregir las 5 propuestas de Valles Unidos con dos cuotas activas y revisar los 104 titulares con
  mantención activa en otra propuesta.
