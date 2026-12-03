**Tarea JKmate:** #6567 -- Asociar propuesta (UBS) en venta de MP liberadora de mantención en CRM plan de previsión costo
**Ticket JKmate:** #74647 -- INGRESAR EN EL CRM EN VENTAS DE MP LA UBS ASOCIADA

## Why

Desde el change `dm-crm-liberador-mantencion-buscador-propuesta` (archivado 2026-11-06), al aprobar una
venta de mantención perpetua liberadora el contrato nuevo guarda en `CONTRATOS.COD_CONFIGURACION_RELA`
la cuota de mantención (`CONFIG_CUOTAS_PERIODICAS`) que se dio de baja. Ese vínculo no se ve en ninguna
pantalla: en la ficha `abm/consultageneralcliente` el contrato perpetuo aparece sin indicar qué
mantención liberó ni desde cuándo, y hay que deducirlo cruzando la grilla de cuotas. Valles Unidos ya
tiene desplegado el liberador (`valles-unidos-test`) y necesita ver el dato en la ficha.

Además, `PROC_CONTRATOS_CLIENTES_PAR` en DESARROLLO perdió la salida `FECHA_FALLECIMIENTO` que agregó
el change `consultageneralcliente-titular-fallecido` (script
`db-scripts/consultageneralcliente/aplicados/20260908-agregar-fecha-fallecimiento-contratos-clientes-par.sql`):
alguien volvió a compilar una versión anterior y la columna "Fallecimiento" de `GRILLAHOJA2` hoy sale
vacía. Como este change reescribe el mismo SP, se restaura en la misma pasada.

## What Changes

- `PROC_CONTRATOS_CLIENTES_PAR` (misma firma de entrada) suma tres salidas al final de `RETURNS`, en
  las 4 ramas (parcela sin contrato-parcela, parcela con contrato-parcela, cliente, propuesta):
  - `MANTENCION_LIBERADA VARCHAR(70)`: `<COD_CONFIGURACION> - <CAT_CUOTAS_PERIODICAS.CATEGORIA>` de la
    cuota apuntada por `CONTRATOS.COD_CONFIGURACION_RELA` (ej. `16612 - MANT 2 UF NF`). Nulo si el
    contrato no liberó ninguna cuota.
  - `FECHA_LIBERACION DATE`: `CONFIG_CUOTAS_PERIODICAS.FECHA_BAJA` de esa cuota.
  - `FECHA_FALLECIMIENTO DATE`: `CLIENTES.FECHA_FALLECIMIENTO` del cliente de la fila (restauración).
- `abm/consultageneralcliente`: dos columnas nuevas en `GRILLAHOJA2`, "Mantención liberada" y
  "Fecha liberación", y su formateo en `cargarContratosClientes()` (`FORM_SCRIPTS`).
- `PROC_CONS_CRED_CUOPER_PAR` (misma firma de entrada) suma dos salidas al final de `RETURNS`, en sus
  3 ramas (parcela, propuesta, cliente):
  - `LIBERADA_POR INTEGER`: `COD_CONTRATO` del contrato cuyo `CONTRATOS.COD_CONFIGURACION_RELA` apunta
    a la cuota de la fila.
  - `FECHA_LIBERACION DATE`: `FECHA_BAJA` de la cuota, solo si la liberó un contrato.
  Las dos quedan nulas para filas de `CREDITOS` y para cuotas que ningún contrato liberó (incluidas las
  dadas de baja a mano con estado "PERPETUA").
- `abm/consultageneralcliente`: dos columnas nuevas en `GRILLA4` ("Mantenimientos, afiliaciones y
  créditos"), "Liberada por" y "Fecha liberación", y su formateo en `cargarCredCuoperPar()`.
- Los contratos perpetuos históricos, vendidos antes del liberador, no tienen el vínculo: las columnas
  quedan vacías para ellos.

## Capabilities

### New Capabilities
- `consultageneralcliente/mantencion-liberada-contrato`: en la ficha del cliente, cada contrato que
  liberó una cuota de mantención muestra cuál fue y la fecha de liberación (grilla de contratos), y cada
  cuota liberada muestra qué contrato la liberó y cuándo (grilla de mantenimientos, afiliaciones y
  créditos).

### Modified Capabilities
_Ninguna._ `consultageneralcliente/estado-titular-fallecido` no cambia de requisitos: el SP vuelve a
cumplirlo.

## Impact

**Formulario afectado**
- `JK3-ADA/Forms/1002011519-consultageneralcliente/` (`abm/consultageneralcliente`, hoy **no tomado**:
  hay que tomarlo con `jkmate-form-checkout` antes de aplicar):
  - `GRILLAHOJA2` (control 10020269): 2 columnas nuevas.
  - `GRILLA4`: 2 columnas nuevas (ampliación del 2026-12-02; el formulario ya se había enviado a la
    central y hay que volver a tomarlo).
  - `eventos/1002011519-FORM_SCRIPTS.js` (evento existente, versión vigente 172789): funciones
    `cargarContratosClientes()` y `cargarCredCuoperPar()`.

**Tools MCP**
- `agregar_columna_grilla` / `modificar_columna_grilla` (x4), `compilar_y_previsualizar`,
  `tomar_formulario_vcs` / `enviar_formulario_vcs`.

**Base de datos (DESARROLLO, flujo `db-scripts/consultageneralcliente/`)**
- Modificado: `PROC_CONTRATOS_CLIENTES_PAR` (salidas nuevas al final, misma firma de entrada; con
  rollback).
- Modificado: `PROC_CONS_CRED_CUOPER_PAR` (salidas nuevas al final, misma firma de entrada; con
  rollback). Usa el índice existente `FK_CONTRATOS_CFG_RELA`.
- Sin cambios de esquema.

**Consumidores de objetos existentes modificados (`JKMT_DONDE_SE_USA`)**
- `PROC_CONTRATOS_CLIENTES_PAR` / webservice `contratosClientesPar` (campos de resultado nuevos →
  riesgo BAJO):
  - `abm/consultageneralcliente` (este change).
  - `abm/consultageneralxcliente` (riesgo BAJO): no usa los campos nuevos.
  - `abm/frame_buscadorclientes` (riesgo BAJO): no usa los campos nuevos.
  - `abm/infoparcelas` (riesgo BAJO): no usa los campos nuevos.
  - SP `PROC_GET_CREDITOS_X_NRO_DOC` (portal `abm/lista_creditos`, riesgo BAJO): lee columnas por
    nombre.
  - El resultado también lista `abm/cambiar_lugar_receptaculo`, `abm/eliminar_inhumacion`,
    `abm/funeraria_parcelas`, `abm/imputyfacturacion` e `abm/inhumacion_jk3` por coincidencia del
    texto `COD_PARCELA_ING` (búsqueda `CONTAINING`): falsos positivos probables; aunque lo usaran,
    un campo de resultado nuevo no los rompe.
- `PROC_CONS_CRED_CUOPER_PAR` / webservices `consCredCuoperPar` y `CONS_CRED_CUOPER_PAR` (campos de
  resultado nuevos → riesgo BAJO; ningún SP depende de él en `RDB$DEPENDENCIES`):
  - `abm/consultageneralcliente` (este change).
  - `abm/ConsultaMostradorServiciosSociales`, `abm/consultageneralxcliente`, `abm/ficha_visaciones`,
    `abm/frame_buscadorclientes`, `abm/generacion_contratos_porcliente`, `abm/infoparcelas`
    (`consCredCuoperPar`) y `abm/imputyfacturacion` (`CONS_CRED_CUOPER_PAR`): riesgo BAJO, no usan los
    campos nuevos.

**Dependencias a declarar en `dependencias/dependencias.json`**
- Ninguna (`contratosClientesPar` ya está linkeado).

**Fuera de alcance**
- Mostrar las columnas en `consultageneralxcliente`, `infoparcelas` u otros consumidores.
- Reconstruir el vínculo de los contratos perpetuos históricos de Valles Unidos (446 sin
  `COD_CONFIGURACION_RELA`).
- Investigar quién pisó `PROC_CONTRATOS_CLIENTES_PAR` y por qué.
