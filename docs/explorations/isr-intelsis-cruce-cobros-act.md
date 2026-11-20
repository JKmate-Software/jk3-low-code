# Cruce ISR Intelisis (31/12/2025) vs PROC_COBROS_ACT en tepic-prod — estrategia

Sin ticket JKmate. Exploración del 2026-11-20: define **cómo** cruzar; la búsqueda de diferencias y
sus causas queda para el propose.

## Problema

`workspace/ISR/ISR INTELSIS AL 31 DIC 2025.xlsx` (fuente de verdad, gitignorado) no coincide con

```sql
SELECT * FROM PROC_COBROS_ACT('2025-12-31', '2024-12-31') C   -- (FECHA_HASTA, FECHA_CORTE)
```

en **tepic-prod**: hay contratos en producción que no están en el Excel y viceversa. El objetivo es
encontrar cada diferencia y su causa, corregir el SP o los datos de producción, y repetir el cruce
hasta que no queden diferencias.

## Decisiones tomadas

- **Dónde**: en **tepic-prod**, con objetos descartables de prefijo `TMP_`. El desarrollador corrige
  datos en producción a medida que encuentra causas, así que el cruce tiene que correr sobre los datos
  vivos (se descartó la copia local `tepic` del 13/10/2026).
- **Regenerable**: el resultado del SP se materializa en `TMP_COBROS_ACT_RES` y se puede regenerar
  todas las veces que haga falta, hasta que no haya diferencias. El Excel se carga una sola vez
  (no cambia).
- **Granularidad**: por ahora, **nivel contrato** (propuesta). El nivel renglón/CFDI queda fuera de
  alcance (ver "Nivel renglón, para más adelante").

## Las dos fuentes

**Excel**, hoja `BD COBROS actual`: fila 2 = nombres de campo (`CONTRATO`, `CESION`, `FACTURA_CFDI`,
`TIPO_CONTRATO`... iguales a las columnas de salida del SP), fila 3 = etiquetas, datos desde la fila 4.
21.382 filas, 14.585 contratos distintos, un `FACTURA_CFDI` distinto por fila. Ventas de 2021 a 2025;
`ESTATUS`: 16.703 VIGENTE, 4.593 CANCELADO, 86 CONCLUIDO; 86 filas con `CESION`. Todos los contratos
tienen la forma `Servicios Funerarios <MOVID>`.

**SP `PROC_COBROS_ACT`** (2 parámetros de entrada, 55 de salida, entre ellos `COD_PROPUESTA`,
`COD_CONTRATO`, `MOV`, `MOVID`). Una fila por `CONTRATOS`. Según el código:
- recorre `CONTRATOS` con `FECHA` entre el 01/01/2021 y `FECHA_HASTA`, excluyendo los tipos de
  propuesta 1013 y 1016 (comentario: "PREGUNTAR SI LAS DE CESION DE DERECHO ENTRAN");
- solo hace `suspend` si `PROC_CREDITO_DE_CONTRATO` devuelve un crédito (los contratos sin crédito
  no salen);
- `FACTURA_CFDI` sale de `MIG_VENTA` 'Financiamiento' + `MIG_CFD` con `FIRST 1` por propuesta:
  repite el mismo UUID en todos los contratos de la propuesta y **no sirve como clave**.

`JKMT_DONDE_SE_USA('PROC_COBROS_ACT')` en DESARROLLO no devolvió consumidores: el SP parece usarse
solo para consultas puntuales. Antes de modificarlo, confirmar en qué bases existe.

## Clave del cruce (nivel contrato)

```
EXCEL.CONTRATO  "Servicios Funerarios MA5060"
      ║  igual, texto por texto (TRIM/UPPER)
MIG_CONTRATO.CONTRATO ──▶ MIG_CONTRATO.COD_PROPUESTA ══▶ TMP_COBROS_ACT_RES.COD_PROPUESTA
                           (1:1: 80.933 filas = 80.933 propuestas para MOV 'Servicios Funerarios')
```

Verificado en tepic-prod con MA5059, MA5060, MA5062 y CEN3686. `MIG_CONTRATO` también tiene
1.422 filas con `MOV` 'SF Cesion Derechos', que no aparecen en el Excel.

Clasificación por propuesta:

| Resultado | Condición |
|---|---|
| `AMBOS` | El contrato del Excel tiene `MIG_CONTRATO` y su propuesta está en `TMP_COBROS_ACT_RES` |
| `SOLO_EXCEL` | El contrato del Excel no tiene `MIG_CONTRATO`, o su propuesta no está en el resultado del SP |
| `SOLO_PROD` | La propuesta está en el resultado del SP y no corresponde a ningún contrato del Excel (incluye las que no tienen `MIG_CONTRATO`) |

## Objetos TMP_ en tepic-prod

```
            (una vez)                         (cada iteración)
Excel ──▶ TMP_ISR_INTELSIS          PROC_COBROS_ACT ──▶ TMP_COBROS_ACT_RES
                │                                              │
                └──────────┬──── MIG_CONTRATO (puente) ────────┘
                           ▼
                   TMP_CRUCE_ISR  (SP: AMBOS / SOLO_EXCEL / SOLO_PROD + motivos)
                           │ (opcional)
                           ▼
                   TMP_CRUCE_ISR_HIST  (diferencias de cada corrida)
```

1. **`TMP_ISR_INTELSIS`**: carga del Excel con las columnas que sirven para diagnosticar (contrato,
   CFDI, artículo `TIPO_CONTRATO`, categoría, fecha de venta, cliente, estatus, cesión, total y saldo).
   Se carga una sola vez, con `EXECUTE BLOCK` de unas 200 filas generados con Python desde el `.xlsx`
   (unas 100 llamadas).
2. **`TMP_COBROS_ACT_RES`**: mismas columnas de salida que el SP, más la fecha y hora de generación.
3. **SP `TMP_REGENERAR_COBROS_ACT(FECHA_HASTA, FECHA_CORTE)`**: vacía `TMP_COBROS_ACT_RES` y hace
   `INSERT … SELECT * FROM PROC_COBROS_ACT(...)`. Se corre después de cada corrección; el SP es pesado
   (subconsultas por contrato), así que conviene correrlo en horario de bajo uso.
4. **SP `TMP_CRUCE_ISR`**: una fila por propuesta con diferencia (o todas, con un parámetro), con la
   clasificación y columnas de motivo calculadas contra los datos **vivos** de producción: sin crédito,
   `CONTRATOS.FECHA` fuera de la ventana del SP, tipo de propuesta excluido (1013/1016), sin
   `MIG_CONTRATO`, propuesta migrada sin `CONTRATOS`, estado del contrato.
5. **Opcional, `TMP_CRUCE_ISR_HIST`**: guarda las diferencias de cada corrida con su número, para ver
   qué cerró cada corrección. Decidirlo en el propose.
6. **Limpieza**: `DROP` de todos los objetos `TMP_` cuando no queden diferencias.

Ciclo de trabajo:

```
regenerar TMP_COBROS_ACT_RES ─▶ TMP_CRUCE_ISR ─▶ ¿diferencias? ── no ──▶ DROP de los TMP_
          ▲                                           │ sí
          └──── corregir datos en prod / el SP ◀── analizar la causa del grupo más grande
```

### Reglas y riesgos para el propose

- tepic-prod figura con `readOnly: false` en el registro de `firebird-clientes`. Toda escritura (DDL
  de los `TMP_`, la carga del Excel, cada regeneración y cada corrección de datos) requiere el ok
  explícito del desarrollador, y la autorización general de usar `TMP_` no reemplaza ese ok.
- Si el filtro `validateSql` bloquea el DDL por `execute-query`, el desarrollador lo corre a mano; no
  se reescribe el SQL para esquivarlo.
- Los scripts de `db-scripts/` nunca se aplican en bases de cliente: el SQL de los `TMP_` y de las
  correcciones en producción va fuera de ese flujo. En el change quedó en
  `openspec/changes/apt-isr-intelsis-cruce-cobros-act/sql-prod/` (versionado y sin datos de
  clientes); los lotes de carga con datos del Excel van a `workspace/ISR/carga/` (gitignorado).
  Si la corrección termina modificando `PROC_COBROS_ACT`, ese cambio sí sigue el flujo normal
  (DESARROLLO + `db-scripts/` + migración).

## Causas candidatas (hipótesis a medir, no confirmadas)

| Hipótesis | Dónde sobra | Señal ya vista |
|---|---|---|
| El SP solo devuelve contratos con crédito: los de contado quedan afuera | Excel | — |
| Fecha distinta: el SP filtra por `CONTRATOS.FECHA` y el Excel usa la fecha del Financiamiento (MA5060: 02/01/2021 contra 08/01/2021) | Ambos, en los bordes de la ventana | 1.029 contratos con fecha en nov-dic 2020 y 457 en ene-feb 2026 |
| Tipos de propuesta 1013/1016 excluidos (cesiones de derecho) | Excel | 1.778 contratos en la ventana; 86 filas del Excel con `CESION` |
| Contratos sin `MIG_CONTRATO` (cargados en JK3 o a mano) | Prod | 1.072 en la ventana |
| Propuesta migrada sin `CONTRATOS`, o contratos fusionados o partidos | Cualquiera | — |

## Nivel renglón, para más adelante

Cada fila del Excel es un Financiamiento de Intelisis (un CFDI). La clave exacta es
`FACTURA_CFDI = MIG_CFD.UUID → MIG_VENTA ('Financiamiento').CONTRATOID = MIG_CONTRATO.ID`, y cada
renglón equivale a grandes rasgos a un `CONTRATOS` de JK3 (MA5060: 2 filas en el Excel y 2 contratos
en la propuesta 93389). El enlace con `COD_CONTRATO` no es directo:
- en la migración se recodificaron artículos (MA5059: ATAU-4820 en el Excel, ATAU-5000 en JK3);
- los totales pueden diferir (MA5060: 9.661 en el Excel contra 9.911 en JK3).

Si se necesita, primero comparar la cantidad de renglones por propuesta y emparejar fila a fila solo
donde difiera: por artículo, después por total y por último por posición.

## Pregunta abierta

¿El Excel decide si una venta cae en 2021–2025 por la fecha del Financiamiento? Si es así,
probablemente el filtro de fecha del SP sea parte de la corrección.
