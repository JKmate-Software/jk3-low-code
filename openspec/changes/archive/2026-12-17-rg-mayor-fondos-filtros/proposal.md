**Tarea JKmate:** #6608 -- Corregir filtros y formato de importes del Mayor de Cuentas de Fondos (abm/mayordecuentasfondos)
**Ticket JKmate:** #75123 -- configurar los comprobantes de debitos automaticos

## Why

En el Mayor de Cuentas de Fondos (`abm/mayordecuentasfondos`) los filtros no devuelven lo que el
usuario selecciona, y lo que se imprime arrastra el mismo error. Así, el cliente no puede revisar ni
depurar desde Fondos los saldos de las cuentas de débitos automáticos (ticket #75123, nota interna
del 27/10: "no guarda los filtros", "hay que ver que imprima"). La parte contable del ticket se
resuelve sin desarrollo (ver `docs/explorations/75123-comprobantes-debitos-automaticos-validacion.md`).

## What Changes

- Los filtros **Por talonario**, **Por tipo de comprobante** y **Por usuario** mandan al mayor los
  códigos de las filas tildadas, no los de las filas que están en la posición equivalente.
- El filtro **Por tipo de cuenta** filtra por el tipo elegido. Hoy deja el mayor vacío.
- La **empresa** elegida en `slt_empresa` filtra el mayor. Hoy no llega al procedure.
- Destildar **Por tipo de cuenta** limpia su propia grilla, no la de agrupaciones.
- Se **quita** el checkbox **Por módulo**: no tiene grilla ni parámetro, así que hoy no filtra nada.
- El reporte `reporteMayorDeCuentas` y la exportación a Excel usan los mismos parámetros, así que
  reciben las mismas correcciones.
- **Formato de números por clase, no por código**: las columnas Debe, Haber y Saldo de
  `GRID_CUENTAS_DETALLE` llevan `jk_Numero`, y los totales `DEBE`, `HABER` y `SALDO` llevan
  `jk_Moneda`. `GRID_CUENTAS_DETALLE_ONPINTARCELDA` y `calculartotales` dejan de formatear con
  `formatearNumeroinicio`. Así se aplican las reglas EVT-01, GRID-02 y CTRL-02 de
  `docs/convenciones/preferencias-formularios.md`.

## Capabilities

### New Capabilities
- `mayordecuentasfondos/filtros-mayor-fondos`: cómo se traducen los filtros de pantalla del Mayor de
  Cuentas de Fondos en los parámetros del mayor, el reporte y la exportación a Excel.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1000810208-mayordecuentasfondos` (codProceso `1000810208`):
  - `eventos/1000810208-FORM_SCRIPTS.js`: `cargarDtsFiltros`, `getdts`.
  - `eventos/1000810208-100081677-CHK_POR_TIPO_CLICK.js`.
  - Grilla `grid_tipo` (control `100081672`): columna nueva `COD_DOMINIO`, oculta.
  - Checkbox **Por módulo** (control `100081774`, evento `CHK_POR_MODULO_CLICK`): se elimina.
  - `GRID_CUENTAS_DETALLE` (control `100081778`): columnas `CONTROL_GRID_100081778_7` (Debe), `_8`
    (Haber) y `_9` (Saldo) con `CLASE` `jk_Numero`. Evento
    `eventos/1000810208-100081778-GRID_CUENTAS_DETALLE_ONPINTARCELDA.js`.
  - Totales `DEBE` (111123233), `HABER` (111123232) y `SALDO` (111123234) con `CLASE` `jk_Moneda`.
- **Tools MCP**: `agregar_columna_grilla` (`COD_DOMINIO` en `grid_tipo`), `modificar_columna_grilla`
  (clase de las columnas numéricas), `modificar_control` (clase de los totales), `eliminar_control`
  (control `100081774`) y `compilar_y_previsualizar`. Los `.js` existentes se editan en `eventos/`.
- **Base de datos**: sin cambios de esquema ni de procedures. Se siguen usando
  `PROC_LIST_MAYOR_FONDOS_JK3`, `PROC_ARMAR_FILTRO_CUENTAS_FOND`, `PROC_LLENAR_TABLA_TEMP_FILTRO` y
  `PROC_GET_EMPRESA_REPORT` tal como están.
- **Dependencias**: ninguna nueva; todo lo usado ya está en `dependencias/dependencias.json`.
  `PROC_LLENAR_TABLA_TEMP_FIL_ART` deja de usarse desde este formulario, pero sigue linkeado.
- **Reporte**: `reporteMayorDeCuentas` (`COD_REPORTE_WEB` 1008457) no se modifica; cambian los
  parámetros que recibe.
- **Fuera de alcance**:
  - El vínculo `CUENTAS_FONDOS.COD_CUENTA_CONTABLE` y la corrección de datos B1/B2 del ticket.
  - El formato de números dentro del diseño Stimulsoft del reporte y en el Excel exportado.
