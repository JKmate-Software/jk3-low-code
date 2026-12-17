# Sincronización del Mayor de Cuentas de Fondos a Trelew (ticket #75123)

Lleva a Trelew la versión de DESARROLLO del formulario `abm/mayordecuentasfondos` (1000810208) con el
change `rg-mayor-fondos-filtros`. Los scripts los corre el desarrollador **a mano en la base de
Trelew**: los de `db-scripts/` nunca se aplican en un cliente.

Armado el 2026-11-03 contra `trelew-test` (copia de producción de la semana anterior).

## Antes de empezar

1. Que el change esté verificado en DESARROLLO: grupo 3 de `tasks.md` y verificación manual.
2. Que esté confirmado que en Trelew se pueden quitar **Por usuario activo** y **Discriminar
   usuario** (se quitaron en DESARROLLO el 2026-02-27, versión 369 de `FORM_SCRIPTS`).
3. Comparar el SP de **producción** con el del rollback: `RDB$PROCEDURE_SOURCE` de
   `PROC_LIST_MAYOR_FONDOS_JK3` contra `00-rollback-trelew.sql`. Si difiere, extraer de nuevo.
4. En el navegador, sobre Trelew producción, abrir cualquier formulario y correr en la consola
   `FuncionesGrillas.seleccionado.toString()`. Tiene que devolver `_data_._valores` (como en
   `api/cFuncionesGrillas.js` de DESARROLLO). Si no, el arreglo de filtros no sirve en esa versión.
5. Hacer un backup de la base y elegir un horario sin uso del módulo de Fondos: entre el paso 2 y el
   paso 4, el mayor no funciona.

## Pasos

| # | Qué | Cómo |
|---|---|---|
| 1 | Crear `PROC_ARMAR_FILTRO_CUENTAS_FOND` (nuevo en Trelew) | `01-PROC_ARMAR_FILTRO_CUENTAS_FOND.sql` |
| 2 | Reemplazar `PROC_LIST_MAYOR_FONDOS_JK3` | `02-PROC_LIST_MAYOR_FONDOS_JK3.sql` |
| 3 | Webservice `PROC_LIST_MAYOR_FONDOS_JK3` (111741210): SSQL con `@VER_SALDO_ANTERIOR` y sin `@POR_USUARIO_ACTIVO`/`@DISCRIMINAR_USUARIO`; parámetro 111745042 renombrado a `VER_SALDO_ANTERIOR`; parámetros 111745047 y 111745056 dados de baja | Herramienta de JK3 (sincronización o IDE). **No por SQL**: `PARAMS_METODOS_WEBSERV` es versionada |
| 4 | Reporte `reporteMayorDeCuentas` (1008457): el de Trelew usa `DETALLE`, que el SP nuevo ya no devuelve | Sincronizar el reporte desde DESARROLLO |
| 5 | Formulario 1000810208: eventos, columna `COD_DOMINIO` en `grid_tipo`, clases `jk_Numero`/`jk_Moneda`, `chk_por_user_activo` y `chk_discriminar_usr` inactivos | Sincronizar el formulario desde DESARROLLO |

## Verificación en Trelew

Mismos casos que el grupo 3 de `tasks.md`, con datos de Trelew. Como mínimo:

- Previsualizar sin filtros, con un tipo de comprobante (por ejemplo, 21 RECIBO GLOBAL DE COBRO VISA)
  y con tipo de cuenta.
- Reporte y Excel.
- Saldo anterior tildado.

## Rollback

`00-rollback-trelew.sql` (SP anterior) más volver el webservice, el reporte y el formulario a su
versión anterior con la herramienta de JK3. El historial queda en `PROCESOS_SISTEMAS_EVENTOS` y
`REPORTES_WEB`.
`PROC_ARMAR_FILTRO_CUENTAS_FOND` se puede dejar: no lo usa nada más.
