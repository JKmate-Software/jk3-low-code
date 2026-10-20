**Tarea JKmate:** #6323 -- Agregar campo Resolución Sanitaria a ficha de extinto (Datos de certificado y acta de defunción)

## Why

La ficha de extinto (`abm/funeraria_dat_fin`) no tiene forma de registrar la Resolución Sanitaria
asociada al certificado/acta de defunción. Hoy ese dato se maneja fuera del sistema, lo que impide
consultarlo junto con el resto de los datos de certificado y acta de defunción.

## What Changes

- Agregar la columna `EXTINTOS.RESOLUCION_SANITARIA` (`VARCHAR(200)`, nullable).
- Incluir `RESOLUCION_SANITARIA` en el `SELECT`/`INTO` de `PROC_GET_DETALLE_EXT` (expuesto por el
  webservice `Get_Dat_Fin`).
- Agregar el parámetro `RESOLUCION_SANITARIA` a `PROC_AM_EXTINTOS_FICHA` (webservice
  `Insertar_Ext_Ficha`), contemplando tanto `INSERT` como `UPDATE` de `EXTINTOS`.
- Agregar el control nuevo "Resolución Sanitaria" (texto, maxlength 200) en el panel "Datos de
  certificado y acta de defunción" (`CONTROL_FORM_1123454`) del formulario `abm/funeraria_dat_fin`,
  linkeado a la nueva propiedad del dataset.

## Capabilities

### New Capabilities
- `funeraria_dat_fin/resolucion-sanitaria-extinto`: mostrar, editar y persistir la Resolución
  Sanitaria del certificado/acta de defunción en la ficha de extinto.

### Modified Capabilities
(ninguna — no se modifican requisitos de capabilities existentes de `funeraria_dat_fin`)

## Impact

- **Formulario**: `abm/funeraria_dat_fin` (100384966-funeraria_dat_fin) — panel "Datos de
  certificado y acta de defunción" (`CONTROL_FORM_1123454`): nuevo control de texto vía tool MCP
  `crear_control`, seguido de `compilar_y_previsualizar`.
- **Webservices**: `Get_Dat_Fin` (salida) e `Insertar_Ext_Ficha` (entrada) — nuevo parámetro vía
  tool MCP `agregar_parametro_webservice`.
- **Base de datos**: alta de columna `EXTINTOS.RESOLUCION_SANITARIA VARCHAR(200)` y modificación de
  `PROC_GET_DETALLE_EXT` / `PROC_AM_EXTINTOS_FICHA` — script SQL en
  `db-scripts/funeraria_dat_fin/pendientes/`, a confirmar y aplicar según el protocolo de seguridad
  de datos del repo (sin `INSERT`/DDL directo contra la base).
- **Dependencias**: `Get_Dat_Fin` e `Insertar_Ext_Ficha` ya están linkeados a
  `abm/funeraria_dat_fin` — no se agregan dependencias nuevas en `dependencias/dependencias.json`.
- **Consumidores existentes de los procedures modificados** (`JKMT_DONDE_SE_USA`, búsqueda de texto
  sobre el código — evidencia fuerte, no verdad absoluta):
  - `abm/funeraria_parcelas` (riesgo BAJO): usa `Get_Dat_Fin` → `PROC_GET_DETALLE_EXT`; solo gana el
    campo nuevo `RESOLUCION_SANITARIA`, no pierde ni renombra ninguno.
  - `abm/pedido_placas` (riesgo BAJO): ídem, vía `Get_Dat_Fin` en su `FORM_ONLOADRECORD`.
  - `abm/funeraria_reg_civ` (riesgo BAJO): usa `Get_Detalle_Ext` (también sobre
    `PROC_GET_DETALLE_EXT`).
  - `abm/funeraria_dat_fin` (riesgo BAJO): es el propio formulario del change, usa tanto
    `Get_Dat_Fin` como `Insertar_Ext_Ficha` (único consumidor de este último).
