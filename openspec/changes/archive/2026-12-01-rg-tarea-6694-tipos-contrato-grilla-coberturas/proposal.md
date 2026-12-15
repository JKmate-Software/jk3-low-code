**Tarea JKmate:** #6694 -- Valles Unidos - Formulario Tipos de Contratos: mover combo Tipos de Servicio Sepelio y agregar grilla de coberturas

## Why

En el ABM `abm/tipos_contratos` la solapa "Coberturas" solo contiene el combo "Tipo Servicios Sepelio",
que pertenece a la cabecera del tipo de contrato (`TIPOS_CONTRATOS.COD_TIPO_SERVICIO`) y no a las
coberturas. A la vez, no hay forma de cargar desde el formulario las coberturas asociadas a un tipo de
contrato (`TIPOS_CONTRATOS_COBERTURAS`): en la base de Valles Unidos esa tabla está vacía.

## What Changes

- El combo "Tipo Servicios Sepelio" (`CONTROL_FORM_100203459`) pasa de la solapa Coberturas a la solapa
  Configuración. Sigue grabando en `TIPOS_CONTRATOS.COD_TIPO_SERVICIO`, sin cambios de comportamiento.
  Su `RESPONSIVE` pasa de `col-md-6` a `col-md-4`, alineado con los controles de Configuración.
- La solapa Coberturas suma una grilla de detalle (DATAGRID) ligada a `TIPOS_CONTRATOS_COBERTURAS` que
  permite alta, baja y modificación de las coberturas del tipo de contrato en edición, con tres columnas
  visibles y editables: **Cobertura** (todas las de `COBERTURA`), **Tipo Servicio Sepelio**
  (`COD_TIPO_SERVICIO`) y **Empresa** (`COD_EMPRESA`), estas dos últimas opcionales.
- Nota: la tabla pedida en la tarea como `TIPO_CONTRATO_COBERTURAS` es en realidad
  `TIPOS_CONTRATOS_COBERTURAS` (la primera no existe).

## Capabilities

### New Capabilities
- `tipos_contratos/coberturas-tipo-contrato`: ABM de las coberturas de un tipo de contrato desde la
  solapa Coberturas, y ubicación del tipo de servicio de sepelio en la solapa Configuración.

### Modified Capabilities
<!-- Ninguna: tipos_contratos/colorpicker-color-web no cambia. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011687-tipos_contratos/` (`abm/tipos_contratos`, proceso
  1002011687, ABM sobre `TIPOS_CONTRATOS`).
- **Tools MCP**: `mover_control` (combo `100203459` al panel `100203312`), `modificar_control`
  (`ORDEN` y `RESPONSIVE` del combo `100203459`), `crear_control` (DATAGRID en
  el panel `100203313`), `agregar_columna_grilla` (4 columnas), `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema, sin SPs nuevos ni modificados, sin scripts en `db-scripts/`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (el dataset del desplegable es un
  SELECT directo, no un webservice).
- **Consumidores de `TIPOS_CONTRATOS_COBERTURAS`** (no se modifican; riesgo funcional por datos):
  `PROC_CREAR_SERV_SEP_X_CONT`, `PROC_AGREGAR_CONTRATO_SERV_SEP` y `PROC_GET_ART_CONTRATO_PRE` toman
  `SELECT FIRST 1 COD_COBERTURA` del tipo de contrato sin `ORDER BY`. Si se cargan varias coberturas
  para un mismo tipo, la elegida es indeterminada. En Valles Unidos hoy reciben `NULL` (tabla vacía):
  al cargar coberturas desde la grilla, la generación de servicios de sepelio desde contratos empieza a
  recibir una cobertura. Ver design.md, Riesgos.
