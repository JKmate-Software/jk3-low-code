# Tasks

> Base destino de todo el change: `tepic` local (`firebird-clientes`, `base: "tepic"`), por excepción
> (design.md D1). Nada de este change se ejecuta en DESARROLLO ni en tepic-prod.

## 1. Respaldo

- [x] 1.1 Extraer el DDL actual de `PROC_EXPORTAR_DIOT` de tepic (`RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` con tipos, por `firebird-clientes`) a `db-scripts/exportar_diot/rollback/proc_exportar_diot_factor_iva-rollback.sql` como `CREATE OR ALTER PROCEDURE` completo con `SET TERM`, sin caracteres por encima de U+00FF. Verificar que tenga 2 parámetros de entrada, 54 de salida y el cuerpo idéntico al actual.

## 2. Base de datos

- [x] 2.1 Aplicar `db-scripts/exportar_diot/pendientes/proc_exportar_diot_factor_iva.sql` en tepic (excepción `EX_DIOT_FACTOR_INVALIDO` + `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT`), según D1: a mano, o por el agente con `firebird-clientes` con ok explícito sobre el script. Verificar en `RDB$PROCEDURE_PARAMETERS` que `P_FACTOR` sea `NUMERIC(18,4)` y que `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` sean `NUMERIC(18,2)`, y mover el script a `aplicados/AAAAMMDD-proc_exportar_diot_factor_iva.sql` con encabezado `Base: tepic`.
- [x] 2.2 Validar `P_FACTOR` en tepic: `SELECT * FROM PROC_EXPORTAR_DIOT(<mes>, <anio>, NULL)` y con 1.5 levantan `EX_DIOT_FACTOR_INVALIDO`; con 2 parámetros, Firebird rechaza la llamada.
- [x] 2.3 Validar el reparto en tepic, en un período con comprobantes de las cuentas 13750 y 13748: con `PROC_EXPORTAR_DIOT_BORRADOR` del mismo período, sumar por proveedor `IMPORTE_IVA` por `TIPO_IVA` y comparar contra `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` de `PROC_EXPORTAR_DIOT(<mes>, <anio>, 0.7525)`. Verificar: 22 = ROUND(identificado, 2), 23 = ROUND(no identificado x 0.7525, 2), 23 + 36 = ROUND(no identificado, 2), y con `P_FACTOR` = 1 la columna 36 da 0.

## 3. Webservice

- [x] 3.1 En el IDE JK3 (o Jk3App) conectado a tepic, modificar el webservice `PROC_EXPORTAR_DIOT` (`COD_METODO_WEBSERVICE` 111741881): agregar el parámetro `P_FACTOR` tipo `Numeric` y dejar el SSQL como `SELECT * FROM PROC_EXPORTAR_DIOT(@P_MES, @P_ANIO, @P_FACTOR)`. Lo hace el desarrollador, porque `jk3-DESARROLLO` no apunta a tepic. Verificar con `SELECT` sobre `METODOS_WEBSERVICES` (última `COD_MODIFICACION`) y `PARAMS_METODOS_WEBSERV` en tepic.
- [x] 3.2 Invocar el webservice con `P_MES`, `P_ANIO` y `P_FACTOR` y verificar que devuelve lo mismo que la consulta directa de 2.3 (columnas 22, 23 y 36 con decimales).

## Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario de
  `playwright/formularios.json`: son un SP y un webservice sin formulario linkeado.
- **Verificación manual**: las tasks 2.2, 2.3 y 3.2. El desarrollador confirma los valores
  comparados (captura o descripción explícita de lo visto).

## Workflow follow-up

- Coordinar el pase a tepic-prod (script + webservice) fuera de este change.
- Al archivar, no hay migración que adoptar ni subir: el DDL no pasó por DESARROLLO (design.md D1).
