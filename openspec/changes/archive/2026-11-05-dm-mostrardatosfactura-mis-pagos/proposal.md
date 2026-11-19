## Why

El portal de autogestión `abm/mostrardatosfactura` solo le muestra al cliente sus facturas, en una
grilla sin título, y no tiene forma de consultar sus pagos. La información ya existe y se muestra
del lado interno en la solapa "Pagos Clientes" de `abm/consultageneralcliente`
(`GRILLA_PAGOS_CLI`, webservice `PROC_GET_COBROS_CLI`). Se quiere que el cliente vea también sus
pagos y pueda descargar el recibo, con las dos secciones claramente rotuladas.

## What Changes

- Título "Mis facturas" (control Titulo JK3, `COD_TIPO_CONTROL` 39) arriba de la grilla existente
  `GRILLA_FACTURAS` (100731), que no se mueve ni se modifica.
- Título "Mis pagos" (Titulo JK3) y, debajo, una SELGRID nueva `GRILLA_PAGOS` con las columnas
  de `GRILLA_PAGOS_CLI` (1117411083): `FECHA`, `NRO_COMPROBANTE`, `TOTAL`, `VER_RECIBO` y
  `COD_MOVIMIENTO_FONDO` (oculta).
- `GRILLA_PAGOS` se llena con el webservice existente `PROC_GET_COBROS_CLI(@COD_CLIENTE)` sin
  modificarlo. Muestra todo el historial del cliente, ordenado por fecha de más nueva a más vieja.
- Botón por fila en `VER_RECIBO` que abre el recibo (`reporteReciboCaja`, por
  `COD_MOVIMIENTO_FONDO`) como PDF en una pestaña nueva, con el mismo mecanismo que hoy usan las
  facturas (`WebapiJKMT.llamada` → `stimulsoft/getreportpdf`).
- La adaptación a celular que ya tiene `GRILLA_FACTURAS` se aplica también a `GRILLA_PAGOS`:
  fecha dentro de la celda del comprobante, importe a la derecha y sin cortes, y controles
  informativos de DataTables ocultos.
- El importe de `GRILLA_PAGOS` se formatea igual que en `GRILLA_FACTURAS` (`$` + `toLocaleString`),
  como excepción explícita a EVT-01/GRID-02 decidida por el desarrollador. Pasar las dos grillas a
  formato por clase queda señalado para otro change.

## Capabilities

### New Capabilities
- `mostrardatosfactura/consulta-pagos-cliente`: secciones rotuladas "Mis facturas" / "Mis pagos" del
  portal y listado de pagos del cliente con descarga del recibo, incluida su adaptación a celular.

### Modified Capabilities
<!-- Ninguna: el comportamiento de GRILLA_FACTURAS (listado-facturas-mobile,
     visualizacion-comprobante-pdf) no cambia. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1007311530-mostrardatosfactura/` (`abm/mostrardatosfactura`).
  - Estructura: 2 controles Titulo JK3, 1 SELGRID `GRILLA_PAGOS` y sus 5 columnas.
  - Eventos: `eventos/1007311530-FORM_SCRIPTS.js` (existente, se reescribe completo): nuevas
    `cargarPagos`, `obtenerRecibo`; `getDatosXDni` llama a `cargarPagos`; `ajustarColumnasMobile`
    se generaliza para recibir la grilla. `FORM_ONLOAD` no cambia.
- **Tools MCP**: `crear_control` (x3), `agregar_columna_grilla` (x5), `mover_control` (orden de los
  títulos y la grilla nueva), `linkear_webservice_formulario`, `linkear_reporte_formulario`,
  `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema ni de SPs. `PROC_GET_COBROS_CLI` se reusa tal cual, así
  que no se modifica ningún objeto compartido (no aplica `JKMT_DONDE_SE_USA`).
- **Dependencias nuevas en `dependencias/dependencias.json`**: webservice `PROC_GET_COBROS_CLI`
  (COD_METODO_WEBSERVICE 111741680) y reporte `reporteReciboCaja` (COD_REPORTE_WEB 1117494), con
  confirmación del desarrollador antes de linkear.
- **Riesgo aceptado por el desarrollador**: `PROC_GET_COBROS_CLI` devuelve todos los
  `MOVIMIENTOS_FONDOS` no revertidos del cliente (sin filtrar por tipo de movimiento), igual que en
  consulta general.
- `abm/consultageneralcliente` no se toca. El bug de su `abrirReporteRecibo`
  (`FuncionesGrillas.data(...).fila`) queda fuera de alcance y no se replica.
