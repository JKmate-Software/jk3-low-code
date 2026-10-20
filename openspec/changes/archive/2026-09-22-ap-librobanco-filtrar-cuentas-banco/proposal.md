## Why

El cliente de Honduras pide que el combo `ddlcodcuentabanco` ("Cuentas de Bancos",
`COD_PROCESO_SISTEMA_CONTROL` `10080812`) del formulario `abm/LibroBanco` ofrezca únicamente cuentas
de fondo bancarias: hoy su `DATASET` es `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`
y ese procedure filtra solo por `COD_EMPRESA`, así que el combo lista las 1180 cuentas de fondo de la
empresa 5 (30 `Bancos`, 1090 `Otras`, 56 `Cajas`, 3 `Valores`, 2 `Tarjetas`) y encontrar la cuenta
bancaria buscada es impracticable.

Este change **revierte deliberadamente la decisión del 2026-09-18** registrada en
`changes/archive/2026-09-18-ap-librobanco-ajustes-combo-impresion-formato` ("el recorte por tipo de
cuenta no se quiere"), que hoy está escrita como requisito en
`openspec/specs/librobanco/parametros-de-consulta/spec.md`. La reversión se decidió explícitamente el
2026-09-21 y aplica **solo al precompilador `PRJ_HONDURAS`**: el resto de los clientes conserva el
comportamiento actual.

## What Changes

- El procedure `PROC_GET_CUENTA_FONDO_X_COD_EMP` pasa a recortar su salida a
  `CUENTAS_FONDOS.TIPO_CUENTA = 'Bancos'` **cuando existe el precompilador `PRJ_HONDURAS`** en
  `TABLA_PRECOMPILADORES`. Sin ese precompilador devuelve exactamente lo que devuelve hoy (todas las
  cuentas de fondo de la empresa).
- **BREAKING (solo bajo `PRJ_HONDURAS`)**: en `abm/LibroBanco` las cuentas de tipo `Cajas`, `Otras`,
  `Valores` y `Tarjetas` dejan de ser elegibles en el combo y, por lo tanto, dejan de ser consultables
  desde este formulario. Son 1150 de las 1180 cuentas de la empresa 5.
- La firma del procedure no cambia: mismo parámetro de entrada (`COD_EMPRESA INTEGER`) y mismas
  columnas de salida (`CODIGO_DESCRIPCION`, `COD_CUENTA`).
- **Sin cambios en el formulario**: el `DATASET`, `CAMPO_CLAVE_DATASET`, `CAMPO_DESC_DATASET` y
  `CAMPO_FILTRO` del control `10080812` quedan como están, igual que `CargarCuentasBanco()` en
  `eventos/1008010179-FORM_SCRIPTS.js`.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `librobanco/parametros-de-consulta`: el requisito "El combo ofrece todas las cuentas de fondo de la
  empresa" pasa a ser condicional por precompilador — bajo `PRJ_HONDURAS` el combo ofrece solo las
  cuentas con `TIPO_CUENTA = 'Bancos'`. Los requisitos de recorte por empresa, de validación de
  cuenta + rango de fechas y de controles de recorte de pantalla no cambian.

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1008010179-LibroBanco/` — **sin cambios de estructura ni de eventos**. El único
  consumidor del procedure modificado es el `DATASET` del control `10080812` de este formulario, y ese
  `DATASET` no se toca.

**Tools MCP para el cambio estructural**

- Ninguna. Este change no crea ni modifica controles, columnas de grilla, eventos, webservices,
  browsers ni reportes, así que tampoco requiere `compilar_y_previsualizar`.

**Cambios de BD**

- `CREATE OR ALTER PROCEDURE PROC_GET_CUENTA_FONDO_X_COD_EMP` — modificación de un objeto existente,
  sin cambio de firma. El script va a
  `db-scripts/LibroBanco/pendientes/alterar-proc-get-cuenta-fondo-x-cod-emp-filtro-bancos.sql` y
  queda pendiente de confirmación explícita del desarrollador antes de ejecutarse (regla "Seguridad
  de datos" del `CLAUDE.md` raíz).
- Lectura de `TABLA_PRECOMPILADORES` (hoy una sola fila: `PRJ_HONDURAS`). No se modifica.

**Consumidores del objeto modificado (`JKMT_DONDE_SE_USA`, 2026-09-21)**

`SELECT * FROM JKMT_DONDE_SE_USA('PROC_GET_CUENTA_FONDO_X_COD_EMP', NULL, NULL, NULL)` devuelve un
único consumidor:

| Consumidor | Cómo lo usa | Riesgo |
|---|---|---|
| `abm/LibroBanco` → control `ddlcodcuentabanco` (`10080812`) | `DATASET` del combo | MEDIO — misma firma y mismas columnas de salida, cambia solo el conjunto de filas devuelto (menos cuentas). Es el cambio buscado. |

Es búsqueda de texto sobre el código guardado, no dependencia estructural garantizada: no cubre
consumidores fuera de JK3 (reportes externos, backends propios) ni versiones históricas de eventos.

**Dependencias nuevas a declarar en `dependencias.json`**

- Ninguna. `PROC_GET_CUENTA_FONDO_X_COD_EMP` se consume como `DATASET` del control, no como
  webservice linkeado, y no se agrega ningún objeto nuevo.

**Deuda preexistente que este change NO salda**

- El webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) sigue linkeado al proceso
  `1008010179` sin ningún consumidor, y el procedure homónimo sigue en `HON64.FDB` sin uso — deuda
  conocida del change archivado del 2026-09-18 (su tarea 2.5 quedó sin hacer por falta de tool de
  deslinkeo en el MCP). Ver `design.md` para por qué no se reutiliza ese objeto.
