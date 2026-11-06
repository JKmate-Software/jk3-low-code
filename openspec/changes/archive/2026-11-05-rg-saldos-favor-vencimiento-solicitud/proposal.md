**Ticket JKmate:** #75200 -- Ajuste informe form saldos a favor clientes

## Why

En el Excel de *Saldos a Favor Clientes* (`abm/saldos_favor_clientes`) Plenitud no ve el tipo de
vencimiento del cliente y lo busca a mano, cliente por cliente, en Consulta de Mostrador
("Vencimiento de la Solicitud", pestaña Datos de Certificado). El cliente pidió sumarlo al informe y
confirmó un solo registro por saldo, con todos los vencimientos juntos en la misma casilla
(validación en `docs/explorations/75200-saldos-favor-vencimiento-solicitud-validacion.md`).

## What Changes

- `PROC_SALDOS_FAVOR` devuelve un campo nuevo `VENCIMIENTO` por fila: la lista sin repetir, separada
  por `' - '`, de los tipos de vencimiento (`TIPOS_VENCIMIENTOS.DESCRIPCION`, vía
  `CONFIG_CUOTAS_PERIODICAS.COD_CONTRATO_SS` → `CONTRATOS_SS.COD_TIPO_VENCIMIENTO`) de las
  solicitudes **activas** del cliente (`ESTADOS_DEUDAS.ACTIVA = 1`, el mismo criterio que
  `ESTADO_CLIENTE`). Vacío si el cliente no tiene solicitudes activas con tipo de vencimiento.
- Es el mismo dato que muestra `txtVtoSolicitud` en `abm/ConsultaMostradorServiciosSociales`, pero
  agregado por cliente: `SALDOS_A_FAVOR` no guarda de qué solicitud salió cada saldo (se exploró y se
  descartó; ver la validación).
- Mismas filas que hoy: un registro por saldo a favor.
- El Excel de `btnExportar` incluye la columna `VENCIMIENTO` sin cambios en el JS
  (`generateAsExcel` vuelca todas las claves del webservice).
- La grilla `grillaSaldos` (`btnConsultar`) suma la columna "Vencimiento" (campo `VENCIMIENTO`)
  después de "Documento". Sin cambios en el JS: `BTNCONSULTAR_CLICK` ya pasa todas las claves a
  `FuncionesGrillas.llenarGrilla`.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `saldos_favor_clientes/exportacion-saldos-favor-clientes`: el Excel y la grilla `grillaSaldos`
  suman la columna `VENCIMIENTO` con los tipos de vencimiento de las solicitudes activas del cliente;
  el requisito "El resto del Excel y la consulta en pantalla no cambian" pasa a admitir esa columna en
  el Excel (además de `ESTADO_CLIENTE`) y en la grilla.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111741628-saldos_favor_clientes/`: columna nueva en
  `grillaSaldos`, sin cambios de código. `eventos/111741628-1117411093-BTNCONSULTAR_CLICK.js`,
  `eventos/111741628-1117411095-BTNEXPORTAR_CLICK.js` y `eventos/111741628-FORM_SCRIPTS.js`
  (`generateAsExcel`) toman el campo nuevo sin tocarlos.
- **Tools MCP para cambio estructural:** `agregar_columna_grilla` (y `modificar_columna_grilla` si
  hay que reacomodar `POSICION`/`ORDEN`), seguido de `compilar_y_previsualizar`.
- **Cambios de BD:** `CREATE OR ALTER PROCEDURE PROC_SALDOS_FAVOR` con un campo nuevo en `RETURNS`
  (`VENCIMIENTO VARCHAR(200)`, después de `ESTADO_CLIENTE`), vía
  `db-scripts/saldos_favor_clientes/pendientes/rg-saldos-favor-vencimiento-solicitud.sql`, con
  rollback previo en `db-scripts/saldos_favor_clientes/rollback/`. Sin cambios de esquema de tablas.
  El webservice `PROC_SALDOS_FAVOR` (`SELECT * FROM PROC_SALDOS_FAVOR(@FECHA_DESDE, @FECHA_HASTA)`)
  no requiere cambios.
- **Impacto en otros consumidores** (`JKMT_DONDE_SE_USA('PROC_SALDOS_FAVOR', …)` en DESARROLLO):
  - `abm/saldos_favor_clientes` — `btnConsultar` (`BTNCONSULTAR_CLICK`) (riesgo BAJO): la grilla
    muestra la columna nueva; es el efecto buscado.
  - `abm/saldos_favor_clientes` — `btnExportar` (`BTNEXPORTAR_CLICK`) (riesgo BAJO): el Excel suma la
    columna; es el efecto buscado.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
