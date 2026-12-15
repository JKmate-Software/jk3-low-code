**Tarea JKmate:** #6736 -- Revisar grilla de gastos en ABM de Cementerio y Registro civil

# Proposal

## Why

Al abrir el ABM de Entidades (`abm/ENTIDADES`, proceso 1111111503) para un cementerio (macro
`CEMENTERI`) no se pueden cargar los gastos del cementerio. Las grillas de gastos según lugar y según
móviles existen, pero están en la solapa "Adicionales Servicios Sepelio" (`container_sepelios`), que
`configurarFormularioxMacro` oculta para `CEMENTERI`. Además no hay grilla para los gastos según
registro civil (`ENTIDADES_GASTOS_REG_CIVIL`). Esas tres tablas son las que lee
`CONSULTA_GASTOS_SERV_SEPELIO` para armar los gastos del servicio de sepelio, así que si no se pueden
cargar, el servicio no trae esos gastos.

## What Changes

- Solapa "Datos para Cementerios" (`datos_cementerios`): debajo del check "Es cementerio propio"
  (`CONTROL_FORM_4451`) se agregan dos PANEL, "Gastos según lugar" y "Gastos según móviles". Se
  **mueven** a esos paneles las grillas existentes `CONTROL_FORM_4487` (`ENTIDADES_GASTOS_LUGAR`) y
  `CONTROL_FORM_4489` (`ENTIDADES_GASTOS_MOVILES`), con sus columnas y los eventos de la grilla de
  móviles (antes y después de agregar fila). No se crean grillas nuevas para esas tablas: dos
  DATAGRID sobre la misma tabla en el mismo ABM grabarían por duplicado.
- Se elimina la solapa "Gastos" (`CONTROL_FORM_100012286`) de "Adicionales Servicios Sepelio", que
  queda vacía.
- Solapa nueva "Gastos según registro civil", con ID `datos_reg_civil`. Se le mueve y activa el
  DATAGRID 4490 sobre `ENTIDADES_GASTOS_REG_CIVIL`, que estaba inactivo en la solapa "Gastos" de
  sepelios, y se ajustan sus columnas: gasto, registro civil (entidades de macro `REG_CIVIL`), monto,
  por reintegro y por cuenta y orden. La rama `CEMENTERI` de `configurarFormularioxMacro` ya muestra
  `#TAB_datos_reg_civil`, que hoy no existe: con este ID la solapa queda visible para cementerios sin
  tocar esa rama.
- `configurarFormEstandar` (`FORM_SCRIPTS`) oculta también `#TAB_datos_reg_civil`, como ya hace con
  `#TAB_datos_cementerios`.

## Capabilities

### New Capabilities
- `entidades/gastos-cementerio`: carga, desde el ABM de Entidades, de los gastos de un cementerio
  según lugar de inhumación, cantidad de móviles y registro civil, visibles cuando el formulario se
  abre para cementerios.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111503-ENTIDADES/` (`abm/ENTIDADES`).
  - Controles: `datos_cementerios` (100843556), grillas `CONTROL_FORM_4487` (4486) y
    `CONTROL_FORM_4489` (4488), solapa `CONTROL_FORM_100012286`, TABCONTAINER raíz (4516).
  - Evento a modificar: `eventos/1111111503-FORM_SCRIPTS.js` (`configurarFormEstandar`).
- **Tools MCP**: `crear_control` (2 PANEL, 1 TABPANEL), `mover_control` (grillas 4486, 4488 y
  4490), `modificar_control` (orden, activar 4490), `modificar_columna_grilla` (columnas de 4490),
  `eliminar_control` (solapa vacía), `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Se usan tablas existentes (`ENTIDADES_GASTOS_LUGAR`,
  `ENTIDADES_GASTOS_MOVILES`, `ENTIDADES_GASTOS_REG_CIVIL`) y, como dataset de los desplegables de la
  grilla nueva, los SPs existentes `PROC_GET_GASTOS` y `PROC_GET_ENTIDAD_X_MACRO` (no se modifican).
- **Dependencias**: ninguna nueva en `dependencias.json` (los datasets de columna no se linkean como
  webservice).
- **Visibilidad por macro**: las macros que no tienen rama en `configurarFormularioxMacro` (p. ej.
  `REG_CIVIL`, o abrir sin macro desde `FORM_ONLOADRECORD`) no ocultan ninguna solapa: ya hoy ven
  "Datos para Cementerios" y van a ver también la solapa nueva. No se cambia en este change.
- **Fuera de alcance, señalado (GRID-02)**: en las grillas que se mueven, `MONTO`, `ORDEN`,
  `DESDE_MOVIL` y `HASTA_MOVIL` son de tipo PORCENTAJE (22) y no tienen la clase `jk_Numero`. Se
  propone pasarlas a INPUT TEXT (1) con `jk_Numero`, pero solo con ok del desarrollador.
