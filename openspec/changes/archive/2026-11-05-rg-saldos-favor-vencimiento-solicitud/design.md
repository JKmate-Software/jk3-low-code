## Context

Ver `proposal.md` (Why) y la validación del ticket 75200.

- Mismo circuito que `ESTADO_CLIENTE` (change archivado `2026-09-25-rg-saldos-favor-estado-cliente`):
  `btnExportar` → webservice `PROC_SALDOS_FAVOR` (`SELECT *`) → `generateAsExcel`, que vuelca todas
  las claves en el orden de `RETURNS`. El cuerpo de `PROC_SALDOS_FAVOR` es idéntico en DESARROLLO y en
  `plenitud-test` (ya incluye `ESTADO_CLIENTE`).
- `SALDOS_A_FAVOR` solo guarda el cliente. Se buscó la solicitud de origen del saldo
  (`CUOTAS_PERIODICAS.COD_MOVIMIENTO_FONDO`, `COMPROBANTES.COD_CONFIGURACION`, `WEBSERVICE_EFECTY`,
  `HIST_ARCHIVO_RAPIPAGO`, emisiones de débito/CBU): en Plenitud solo 3 de 950 saldos se vinculan. Por
  eso el dato se agrega por cliente.
- "Vencimiento de la Solicitud" (`txtVtoSolicitud`, `CONS_CERTIFICADO_EXT.TIPO_VENCIMIENTO`) es
  `TIPOS_VENCIMIENTOS.DESCRIPCION` (`VARCHAR(50)`) del `CONTRATOS_SS` de la solicitud.
- Datos: en `plenitud-test`, solo 7 clientes con saldo tienen tipos distintos entre sus solicitudes
  activas (todos "Vencimiento 1 - Vencimiento 2"). En DESARROLLO casi ningún producto tiene tipo de
  vencimiento: solo el cliente 470589 (2 solicitudes activas, ambas "prueba 1").

## Goals / Non-Goals

**Goals:**
- Resolverlo en el SP, en el mismo `DO` que `ESTADO_CLIENTE`, y mostrarlo también en `grillaSaldos`
  con una columna nueva, sin tocar el JS.

**Non-Goals:**
- Vincular cada saldo con su solicitud de origen (requiere guardar el dato en ~50 procesos que cargan
  saldos; descartado por el desarrollador).
- Filtrar por vencimiento en la consulta.
- Mostrar `ESTADO_CLIENTE` en `grillaSaldos` (no se pidió).
- Incluir solicitudes dadas de baja.

## Decisions

### 1. Calcular en `PROC_SALDOS_FAVOR`, columna después de `ESTADO_CLIENTE`
`VENCIMIENTO VARCHAR(200)` se declara en `RETURNS` justo después de `ESTADO_CLIENTE`, así el Excel
muestra juntos los dos datos que salen de las solicitudes. Los consumidores leen por nombre
(`SELECT *` + JSON), así que insertar el campo en el medio no rompe nada. Mismo razonamiento que la
Decisión 1 y 3 del change de `ESTADO_CLIENTE`.

### 2. Lista ordenada y sin repetir, solo solicitudes activas
```sql
VENCIMIENTO = NULL;
SELECT LEFT(LIST(T.DESCRIPCION, ' - '), 200)
FROM (SELECT DISTINCT TRIM(TV.DESCRIPCION) AS DESCRIPCION
      FROM CONFIG_CUOTAS_PERIODICAS CP
      INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CP.COD_ESTADO_DEUDA
      INNER JOIN CONTRATOS_SS CS ON CS.COD_CONTRATO_SS = CP.COD_CONTRATO_SS
      INNER JOIN TIPOS_VENCIMIENTOS TV ON TV.COD_TIPO_VENCIMIENTO = CS.COD_TIPO_VENCIMIENTO
      WHERE CP.COD_CLIENTE = :COD_CLIENTE
        AND E.ACTIVA = 1
      ORDER BY 1) T
INTO :VENCIMIENTO;
```
- `INNER JOIN` descarta solicitudes sin estado, sin producto o sin tipo; si no queda ninguna, `LIST`
  devuelve `NULL` (celda vacía).
- `DISTINCT` + `ORDER BY` en la tabla derivada da un orden estable ("Vencimiento 1 - Vencimiento 2").
  `LIST(DISTINCT …)` no garantiza orden en Firebird 3.
- `ACTIVA = 1` es el mismo criterio que `ESTADO_CLIENTE` (ya validado en Plenitud en ese change:
  coincide 100 % con `FECHA_BAJA`).
- `LEFT(…, 200)`: con 6 tipos de 50 caracteres el máximo teórico supera 200; en los datos reales el
  máximo son 3 tipos cortos. Mismo patrón que `CUENTA_DEBE`/`CUENTA_HABER`.
- *Alternativa descartada:* todas las solicitudes (activas e inactivas): 81 clientes con varios tipos
  en Plenitud, incluidos productos que ya no pagan.

### 3. Cálculo por fila, sin caché
Igual que `ESTADO_CLIENTE`: consulta por `COD_CLIENTE` con índice de FK y volumen de cientos/miles de
filas por período.

### 4. Columna "Vencimiento" en `grillaSaldos`, después de "Documento"
`agregar_columna_grilla` sobre `grillaSaldos`: `CAMPO` `VENCIMIENTO`, `TITULO` "Vencimiento",
`COD_TIPO_CONTROL` 1, `EDITABLE` 0, `RESPONSIVE` `col-md-4`, como el resto de las columnas. Va después
de `NRO_DOCUMENTO` (`POSICION` 5) para quedar junto a los datos del cliente. Si la tool no permite
insertar en una posición intermedia, se agrega al final y se reacomodan `POSICION`/`ORDEN` con
`modificar_columna_grilla`. `BTNCONSULTAR_CLICK` no cambia: ya pasa todas las claves del webservice
a `FuncionesGrillas.llenarGrilla`.

## Risks / Trade-offs

- [La mayoría de las filas queda vacía: en Plenitud 511 de 595 clientes con saldo no tienen
  solicitudes activas] → Es el criterio elegido; se avisa al cliente al cerrar el ticket para que no lo
  tome como un error.
- [DESARROLLO casi no tiene tipos de vencimiento cargados: no se puede probar ahí el caso de tipos
  distintos] → El escenario se verifica en `plenitud-test` con un `SELECT` de solo lectura equivalente
  al bloque nuevo (tasks 1.3 y 4.3), y con la exportación en Plenitud testing cuando se publique.
- [Rollback] → Reaplicar el DDL actual guardado en `rollback/` (task 1.1).
