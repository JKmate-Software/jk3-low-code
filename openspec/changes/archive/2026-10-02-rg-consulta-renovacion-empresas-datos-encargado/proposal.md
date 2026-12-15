**Ticket JKmate:** #74522 -- Ajuste de reporte de renovaciones empresariales

## Why

El cliente (Plenitud) usa la consulta de renovaciones de empresas (`abm/consulta_renovacion_empresas`)
para gestionar los contratos empresariales próximos a renovar. Hoy el reporte no muestra quién es el
encargado de cada empresa ni cómo contactarlo, cuándo fue la última renovación, ni quién es el jefe
del vendedor. Para tener esos datos hay que buscarlos contrato por contrato en otras pantallas. El
cliente pide sumarlos a la grilla y a la exportación a Excel.

## What Changes

- El SP `PROC_GET_VENC_RENOV_CONT_SS` suma ocho columnas de salida **al final** de su resultado
  actual. No cambian los parámetros ni las 17 columnas que ya devuelve:
  - `GESTOR_DE_CARTERA`: el empleado responsable de la empresa (`ENTIDADES.COD_EMPLEADO_RESPONSABLE`).
  - `TELEFONO_ENCARGADO` y `FAX_ENCARGADO`: `ENTIDADES.TELEFONO` y `ENTIDADES.FAX`, cada uno en su
    columna.
  - `EMAIL_ENCARGADO`, `EMAIL2_ENCARGADO` y `EMAIL3_ENCARGADO`: `ENTIDADES.EMAIL`, `EMAIL2` y
    `EMAIL3`, cada uno en su columna.
  - `FECHA_ULT_RENOVACION`: la fecha más reciente de `CONFIG_CUOTA_PER_RENOVA.FECHA_HORA_REALIZO`
    entre las solicitudes del contrato. Se calcula por contrato.
  - `JEFE_VENDEDOR`: el jefe del equipo (`EQUIPO_VENDEDORES`) al que pertenece el vendedor por
    defecto del contrato. **No estaba en el ticket original**: el cliente lo pidió después.
- **Ajuste posterior a la primera implementación (pedido del cliente):** la primera versión devolvía
  `NOMBRE_ENCARGADO`, `TELEFONOS_ENCARGADO` (teléfono y fax concatenados) y `CORREOS_ENCARGADO` (tres
  correos concatenados). El cliente pidió los teléfonos y correos en campos separados, sin
  concatenar, y renombrar `NOMBRE_ENCARGADO` a `GESTOR_DE_CARTERA`.
- **Fuera del alcance (descartado por el cliente):** el cargo del encargado de la empresa, que
  figuraba en el ticket.
- El SP devuelve la misma cantidad de filas que hoy (una por contrato y plan). Los datos nuevos se
  repiten en cada fila del mismo contrato.
- La grilla `GRILLA_RENOVACIONES_EMPRESAS` suma ocho columnas visibles entre "Cantidad solicitudes" y "Total
  plan". "Total plan" pasa a ser la última columna.
- En `BTNBUSCAR_CLICK`, `FECHA_ULT_RENOVACION` se formatea como `DD/MM/YYYY`.
- `btnExportar` exporta las columnas nuevas sin cambios de código, porque ya exporta todas las
  columnas visibles.

## Capabilities

### New Capabilities
- `consulta_renovacion_empresas/renovaciones-empresas-datos-encargado`: la consulta y la exportación
  de renovaciones de empresas muestran, para cada contrato empresarial, el encargado de la empresa y
  sus datos de contacto, la fecha de la última renovación y el jefe del vendedor.

### Modified Capabilities
_(ninguna: no hay specs previas de este formulario en `openspec/specs/`)_

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/111741561-consulta_renovacion_empresas/` (`abm/consulta_renovacion_empresas`,
  COD_PROCESO_SISTEMA 111741561):
  - Grilla `GRILLA_RENOVACIONES_EMPRESAS` (control 111749826): 8 columnas nuevas.
  - Evento `eventos/111741561-111749824-BTNBUSCAR_CLICK.js`: formateo de `FECHA_ULT_RENOVACION`.
  - `BTNEXPORTAR_CLICK` / `FORM_SCRIPTS`: sin cambios.

**Tools MCP para el cambio estructural**
- `agregar_columna_grilla` (×5) sobre `GRILLA_RENOVACIONES_EMPRESAS`, y después
  `compilar_y_previsualizar` (primera versión, ya aplicada).
- Ajuste: `modificar_columna_grilla` sobre las 3 columnas de encargado/contacto ya creadas (pasan a
  `GESTOR_DE_CARTERA`, `TELEFONO_ENCARGADO` y `EMAIL_ENCARGADO`), `agregar_columna_grilla` (×3) para
  `FAX_ENCARGADO`, `EMAIL2_ENCARGADO` y `EMAIL3_ENCARGADO`, reubicación por `POSICION` y
  `compilar_y_previsualizar`.

**Cambios de BD**
- `ALTER PROCEDURE PROC_GET_VENC_RENOV_CONT_SS` (existe en DESARROLLO): suma 5 columnas de salida.
  Ya aplicado (`db-scripts/consulta_renovacion_empresas/aplicados/20261001-alter_proc_get_venc_renov_cont_ss.sql`).
- Ajuste: segundo `ALTER PROCEDURE` que deja las 8 columnas definitivas, partiendo de la versión ya
  aplicada. El script va en
  `db-scripts/consulta_renovacion_empresas/pendientes/alter_proc_get_venc_renov_cont_ss_v2.sql` y
  solo se ejecuta con confirmación explícita del desarrollador.
- Se leen las tablas `ENTIDADES`, `EMPLEADOS`, `CONFIG_CUOTAS_PERIODICAS`, `CONFIG_CUOTA_PER_RENOVA`,
  `VENDEDOR` y `EQUIPO_VENDEDORES`. No hay cambios de esquema en tablas.

**Webservice**
- `PROC_GET_VENC_RENOV_CONT_SS` (cod. 111741449, `DATASET_SQL`, `SELECT * FROM ...`): no se
  modifica. Como hace `SELECT *`, las columnas nuevas llegan solas.

**Consumidores existentes (`JKMT_DONDE_SE_USA`)**
- `abm/consulta_renovacion_empresas` → `BTNBUSCAR_CLICK` (`btnBuscar`), vía el webservice
  `PROC_GET_VENC_RENOV_CONT_SS`. **Riesgo BAJO**: solo se agregan columnas de resultado al final
  (el ajuste renombra/reemplaza columnas que solo consume este mismo formulario). Es
  el mismo formulario de este change. No aparecen otros consumidores (búsqueda por procedure y por
  webservice).

**Dependencias**
- El webservice `PROC_GET_VENC_RENOV_CONT_SS` se usa en `BTNBUSCAR_CLICK` pero **no está declarado**
  en `dependencias/dependencias.json`. Linkearlo es opcional y requiere confirmación (ver tasks). No
  hay dependencias nuevas.
