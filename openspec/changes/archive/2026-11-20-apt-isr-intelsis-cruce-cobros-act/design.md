# Design

## Context

Motivo y alcance: ver `proposal.md`. Estrategia y datos relevados: ver
`docs/explorations/isr-intelsis-cruce-cobros-act.md`. Requisitos: ver
`specs/proc_cobros_act/cruce-isr-intelsis/spec.md`.

Lo que condiciona el diseño:

- tepic-prod corre **Firebird 3.0.10**. Ya tiene 10 tablas y 29 procedures `TMP_` de trabajos
  anteriores, y ninguno usa los nombres de este change.
- El MCP `firebird-clientes` es el único acceso a tepic-prod. Sus resultados no sirven para traer
  más de 20.000 filas de 55 columnas, y su filtro `validateSql` puede rechazar sentencias (ya rechazó
  un `SELECT` con `UNION` sobre `RDB$`). Localmente no hay driver de Firebird ni pandas; sí
  `openpyxl`.
- `PROC_COBROS_ACT` recorre cada contrato con subconsultas: es caro y en producción conviene
  ejecutarlo una sola vez por corrida.
- La clave del cruce está verificada: `Excel.CONTRATO` = `MIG_CONTRATO.CONTRATO` (1:1 con
  `COD_PROPUESTA`). `MIG_CONTRATO` tiene índice por `MOVID` (`IDX_MIG_CONTRATOMO`), por `ID` y por
  `COD_PROPUESTA`; `MIG_VENTA`, por `CONTRATOID`; `CONTRATOS`, por `COD_PROPUESTA`.

## Goals / Non-Goals

**Goals:**

- Que el agente pueda diagnosticar cada diferencia consultando solo los objetos `TMP_`, sin tener
  que reconstruir joins contra la migración en cada análisis.
- Que una corrección de datos se vea en el diagnóstico sin regenerar, y en la clasificación al
  regenerar.
- Que el historial muestre qué cerró cada corrección.

**Non-Goals:**

- Emparejar filas del Excel con `COD_CONTRATO` (nivel renglón/CFDI).
- Comparar importes entre el Excel y el SP: las columnas quedan cargadas en ambos lados para un
  análisis posterior, pero el cruce no las compara.
- Automatizar correcciones: el cruce solo diagnostica.

## Decisions

### D1. Objetos `TMP_` en tepic-prod, fuera de las convenciones de nombres de SP

Los nombres `TMP_*` son un pedido explícito del desarrollador y marcan los objetos como descartables.
Ninguno lo invoca la app, así que no aplica el contrato `RESULTADO`/`MENSAJE_ERROR`. Sí se respetan
el resto de las convenciones: identificadores de 31 caracteres como máximo (el más largo,
`TMP_REGENERAR_COBROS_ACT`, tiene 24), encabezado `Nombre`/`Descripción`/`Última modificación`, sin
`WHEN ... DO` y sin transacciones autónomas (si algo falla, el undo automático deja las tablas como
estaban).

*Alternativa descartada:* hacer el cruce en la copia local `tepic` (13/10/2026). No ve las
correcciones que el desarrollador va haciendo en producción.

### D2. Dónde vive el SQL

- El DDL y los SPs van en `openspec/changes/apt-isr-intelsis-cruce-cobros-act/sql-prod/`: quedan
  versionados con el change y no contienen datos de clientes.
- El cargador `cargar_isr_intelsis.py` va en la misma carpeta. Los lotes de `INSERT` que genera van a
  `workspace/ISR/carga/`, que es gitignorado, porque llevan nombres de clientes.

*Alternativa descartada:* `db-scripts/`. Sus scripts solo se aplican en DESARROLLO, y
`jkmate-apply` los aplicaría ahí.

| Archivo | Contenido | Orden |
|---|---|---|
| `01-tmp-tablas.sql` | 4 tablas e índices | 1 |
| `02-tmp-cruce-isr.sql` | SP `TMP_CRUCE_ISR` | 2 |
| `03-tmp-regenerar-cobros-act.sql` | SP `TMP_REGENERAR_COBROS_ACT` (usa `TMP_CRUCE_ISR`) | 3 |
| `04-resolver-puente-mig.sql` | `UPDATE` de `MIG_ID`/`MIG_CANT_COINCIDENTES` | después de la carga |
| `99-tmp-drop.sql` | `DROP` de todo, en orden inverso | lo ejecuta `apt-isr-intelsis-cruce-importes` (D10) |
| `correcciones/NN-<slug>.sql` y `NN-<slug>-rollback.sql` | Cada corrección de datos en producción y el estado previo de las filas que toca, extraído con `SELECT` antes de corregir | durante el ciclo |

Las correcciones se versionan porque cambian datos reales de producción y dejan trazabilidad. Se
escriben con códigos (propuesta, contrato), sin nombres de clientes.

### D2b. Validar una corrección del SP antes de su change formal

Si la causa está en `PROC_COBROS_ACT`, el SP no se modifica en producción desde este change. Para
seguir iterando, se crea en tepic-prod una copia `TMP_PROC_COBROS_ACT` con el arreglo, misma firma,
en `sql-prod/05-tmp-proc-cobros-act.sql`, con ok. `TMP_REGENERAR_COBROS_ACT` se apunta a esa copia
con `CREATE OR ALTER`, también con ok, y se registra en `OBSERVACIONES`. El arreglo definitivo va en
un change aparte: DESARROLLO + `db-scripts/` + migración. La copia se borra en `99-tmp-drop.sql`.
Versiones aplicadas: `05` (v1), `06` (v2) y `07` (v3, vigente).

### D3. Carga del Excel

`cargar_isr_intelsis.py` (openpyxl, Python con `-I`) lee la hoja `BD COBROS actual`: nombres de la
fila 2 y datos desde la fila 4. Por cada fila arma un `INSERT` con las 40 columnas, más:

- `NRO_FILA`: el número de fila en el Excel;
- `CONTRATO_NORM`: `UPPER(TRIM(CONTRATO))`;
- `MOVID_EXCEL`: la última palabra del contrato (los 14.585 contratos tienen 3 palabras).

Agrupa los `INSERT` en `EXECUTE BLOCK` de 200 filas, uno por archivo `carga-NNN.sql` (unos 107
archivos), escapando comillas simples y escribiendo las fechas como `'AAAA-MM-DD'`.

Los importes se guardan como `DOUBLE PRECISION`, igual que las salidas del SP: el Excel trae hasta 17
decimales en algunas columnas, y un `DECIMAL(18,3)` los redondearía. Los textos se dimensionan con
margen sobre el máximo medido (por ejemplo, contrato de 28 caracteres → `VARCHAR(50)`).

Los lotes suman ~25 MB de SQL (~240 KB cada uno): no se pueden enviar por `execute-query` desde el
agente. El cargador también genera `carga-todo.sql` (los 107 bloques con `SET TERM` y un `COMMIT`
por lote) y **el desarrollador lo corre a mano** en tepic-prod con isql o IBExpert, conectado con
charset UTF8. `TMP_ISR_INTELSIS` tiene PK en `NRO_FILA`, así que reintentar un lote ya cargado
falla en vez de duplicar filas. Con la carga confirmada, el agente corre `04` con ok.

### D4. Puente a la migración, resuelto una vez

`04-resolver-puente-mig.sql` busca por `MIG_CONTRATO.MOVID = MOVID_EXCEL`, usando el índice, y
confirma comparando el contrato completo normalizado. `MIG_CANT_COINCIDENTES` cuenta las
coincidencias, y así detecta los 2 `MOVID` repetidos que tiene `MIG_CONTRATO`.

Se resuelve una sola vez porque `MIG_CONTRATO.ID`/`CONTRATO` son datos históricos de la migración.
En cambio, `COD_PROPUESTA` y todo lo demás se leen en vivo en cada consulta del cruce, y si el
desarrollador corrige una propuesta migrada, se ve sin volver a cargar.

### D5. `TMP_COBROS_ACT_RES` replica la firma del SP

Tiene las 55 columnas de salida con los mismos nombres y tipos leídos de `RDB$PROCEDURE_PARAMETERS`,
más `NRO_CORRIDA`. El `INSERT … SELECT` lista las columnas explícitamente. Si una corrección cambia
la firma de `PROC_COBROS_ACT`, hay que alterar esta tabla y `TMP_REGENERAR_COBROS_ACT` antes de
regenerar: queda como task condicional.

### D6. Regeneración como procedure ejecutable

`TMP_REGENERAR_COBROS_ACT(P_FECHA_HASTA, P_FECHA_CORTE, P_OBSERVACIONES)` se invoca con
`EXECUTE PROCEDURE … RETURNING_VALUES`: no tiene `SUSPEND`. Una escritura no se disfraza de
`SELECT` para pasar el filtro. En una sola transacción:

1. calcula `NRO_CORRIDA = MAX + 1` (sin generador, para no crear un objeto más: un solo operador por
   vez);
2. inserta la corrida con su hora de inicio;
3. `DELETE FROM TMP_COBROS_ACT_RES` e `INSERT … SELECT` desde `PROC_COBROS_ACT`;
4. guarda la foto de `TMP_CRUCE_ISR(1)` en `TMP_CRUCE_ISR_HIST`;
5. completa la corrida con los conteos y la hora de fin.

Devuelve `NRO_CORRIDA`, `FILAS_RES` y los tres conteos. Si cualquier paso falla, el undo automático
deja el resultado y el historial de la corrida anterior intactos.

### D7. `TMP_CRUCE_ISR`: lectura, en dos pasadas

Es un procedure seleccionable que solo hace `SELECT`, así que analizarlo no requiere ningún ok.

- **Pasada 1**: un `FOR SELECT` sobre `TMP_ISR_INTELSIS` agrupado por `CONTRATO_NORM`, con el resumen
  del Excel. Por `MIG_ID` llega a `MIG_CONTRATO`, de ahí a la propuesta, sus contratos y el resultado.
- **Pasada 2**: un `FOR SELECT DISTINCT COD_PROPUESTA` sobre `TMP_COBROS_ACT_RES`, sin
  `MIG_CONTRATO` o con uno cuyo `ID` no es el `MIG_ID` de ninguna fila del Excel (`SOLO_PROD`).
- **Ventana**: desde el 01/01/2021 (la misma constante `FECHA_DESDE_CONT` del SP) hasta el
  `P_FECHA_HASTA` de la última corrida; sin corridas, hasta el 31/12/2025.
- **Crédito**: `JK_CONTRATOS_CON_CREDITO` se calcula llamando a `PROC_CREDITO_DE_CONTRATO` por
  contrato, la misma función que usa el SP, para no reimplementar esa regla y que diverja.
- **Listas**: van con `LIST(DISTINCT …)` recortadas a `VARCHAR(500)`.

Columnas de salida, por grupo:

| Grupo | Columnas |
|---|---|
| Clasificación | `CLASIFICACION`, `MOTIVO_PRINCIPAL`, `NRO_CORRIDA` |
| Excel | `CONTRATO_EXCEL`, `EXCEL_FILAS`, `EXCEL_ESTATUS`, `EXCEL_FECHA_VENTA_MIN/MAX`, `EXCEL_FECHACANCELACION`, `EXCEL_CESION`, `EXCEL_CLIENTE`, `EXCEL_NOMBRE_CLIENTE`, `EXCEL_ARTICULOS`, `EXCEL_TOTAL` |
| Migración | `MIG_ID`, `MIG_CANT_COINCIDENTES`, `MIG_CONTRATO_NOMBRE`, `MIG_MOV`, `MIG_ESTATUS`, `MIG_FECHAEMISION`, `MIG_FECHACANCELACION`, `MIG_CLIENTE`, `MIG_IDCONTRATOCD`, `MIG_FIN_CANT`, `MIG_FIN_FECHA_MIN/MAX`, `MIG_FIN_EN_VENTANA`, `MIG_FIN_IMPORTE`, `MIG_CANCELACION_FECHA`, `MIG_DEVOLUCION_FECHA` |
| JK3 | `COD_PROPUESTA`, `COD_TIPO_PROPUESTA`, `TIPO_PROPUESTA`, `PROPUESTA_FECHA`, `PROPUESTA_FECHA_BAJA`, `JK_CONTRATOS_CANT`, `JK_CONTRATOS_EN_VENTANA`, `JK_CONTRATOS_CON_CREDITO`, `JK_VENTANA_CON_CREDITO`, `JK_FECHA_MIN/MAX`, `JK_CONTRATOS`, `JK_ESTADOS`, `JK_TIPOS_CONTRATO`, `JK_ARTICULOS`, `JK_COD_CLIENTE` |
| Resultado del SP | `RES_FILAS`, `RES_CONTRATOS` |
| Marcas | `F_SIN_MIG`, `F_MIG_DUPLICADO`, `F_SIN_CONTRATOS_JK`, `F_TIPO_EXCLUIDO`, `F_FUERA_VENTANA`, `F_SIN_CREDITO`, `F_SIN_FINANCIAMIENTO`, `F_FIN_FUERA_VENTANA`, `F_DIF_FILAS` |

### D8. Marcas y orden de `MOTIVO_PRINCIPAL`

| Marca | Se prende cuando |
|---|---|
| `F_SIN_MIG` | `SOLO_EXCEL`: `MIG_ID` NULL. `SOLO_PROD`: la propuesta no tiene `MIG_CONTRATO` |
| `F_MIG_DUPLICADO` | `MIG_CANT_COINCIDENTES` > 1 |
| `F_SIN_CONTRATOS_JK` | Tiene `MIG_CONTRATO`, pero su `COD_PROPUESTA` es NULL, la propuesta no existe o no tiene `CONTRATOS` |
| `F_TIPO_EXCLUIDO` | `COD_TIPO_PROPUESTA` IN (1013, 1016), los que excluye el SP |
| `F_FUERA_VENTANA` | Tiene contratos JK3, pero ninguno con `FECHA` en la ventana |
| `F_SIN_CREDITO` | Tiene contratos JK3 en la ventana, pero ninguno de esos con crédito según `PROC_CREDITO_DE_CONTRATO` (`JK_VENTANA_CON_CREDITO` = 0): es la condición exacta del `suspend` del SP |
| `F_SIN_FINANCIAMIENTO` | Tiene `MIG_CONTRATO`, pero ningún `MIG_VENTA` 'Financiamiento' |
| `F_FIN_FUERA_VENTANA` | Tiene Financiamiento, pero ninguno con fecha en la ventana |
| `F_DIF_FILAS` | `AMBOS` y `EXCEL_FILAS` ≠ `RES_FILAS` (solo informativa: el renglón está fuera de alcance) |

Orden de `MOTIVO_PRINCIPAL` (se toma la primera marca prendida):

- `SOLO_EXCEL`: `SIN_MIG` → `MIG_DUPLICADO` → `SIN_CONTRATOS_JK` → `TIPO_EXCLUIDO` →
  `FUERA_VENTANA` → `SIN_CREDITO` → `SIN_CAUSA_DETECTADA`.
- `SOLO_PROD`: `SIN_MIG` → `SIN_FINANCIAMIENTO` → `FIN_FUERA_VENTANA` → `SIN_CAUSA_DETECTADA`.
- `AMBOS`: `DIF_FILAS` si aplica; si no, NULL.

Las dos marcas de ventana cubren las dos lecturas posibles de la pregunta abierta sobre la fecha:
la de `CONTRATOS.FECHA` y la del Financiamiento.

### D9. Confirmaciones

| Operación | Ok |
|---|---|
| `01`, `02`, `03` (DDL) | Un ok sobre el grupo, mostrando el contenido actual |
| Carga del Excel + `04` | Un ok sobre el grupo (D3) |
| Cada `EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT` | Ok por corrida, salvo una autorización explícita y vigente del desarrollador limitada a esa operación |
| Corrección de datos en producción | Ok sobre cada sentencia o script mostrado, siempre aparte |
| `99-tmp-drop.sql` | Ok propio, en `apt-isr-intelsis-cruce-importes` |
| `SELECT` de análisis | No requiere |

Si el filtro rechaza una sentencia con `SECURITY_ERROR`, la corre el desarrollador a mano sin cambios.

### D10. Transferencia al change de importes

El cruce de cantidades cerró en la corrida 4 sin diferencias. El paso siguiente, comparar importes,
necesita el Excel cargado, el resultado regenerado y la copia corregida del SP, así que los `TMP_` no se
borran al cerrar este change: pasan a `apt-isr-intelsis-cruce-importes`.

- Este change registra en el documento de diferencias el inventario de objetos que quedan en
  tepic-prod (4 tablas y 3 procedures) y sus filas.
- `apt-isr-intelsis-cruce-importes` los toma como base, agrega lo suyo y lleva la task de `DROP` con una copia de
  `99-tmp-drop.sql` que incluye sus propios objetos.
- La copia de `99-tmp-drop.sql` de este change queda como referencia.

*Alternativa descartada:* hacer el `DROP` y recrear todo en el change nuevo. Obliga a volver a cargar
los lotes del Excel (unos 25 MB, a mano) y a repetir la regeneración, sin ningún beneficio.

## Risks / Trade-offs

- [`PROC_COBROS_ACT` es pesado y corre en producción] → Una sola ejecución por corrida, en horario
  de bajo uso. El resto del análisis consulta tablas `TMP_`.
- [`TMP_CRUCE_ISR` llama a `PROC_CREDITO_DE_CONTRATO` unas 30.000 veces] → Es lectura y no bloquea.
  Si resulta lento, se consulta acotado (`WHERE CLASIFICACION = …`, `FIRST n`). Igual recorre todo el
  universo: si molesta, se materializa como la regeneración, previo ajuste del design.
- [El filtro `validateSql` puede bloquear el DDL, `EXECUTE BLOCK` o `EXECUTE PROCEDURE`] → Lo corre el
  desarrollador a mano. Si bloquea la regeneración, cada iteración depende de él: se avisa apenas
  ocurra.
- [tepic-prod no está protegida como solo lectura en el registro] → Ningún objeto del change escribe
  fuera de `TMP_`, y cada escritura lleva su ok. Las únicas escrituras sobre tablas reales fueron las
  correcciones de datos 01 a 03 (`sql-prod/correcciones/`), cada una con su rollback y su ok.
- [Datos personales del Excel en producción] → Son datos del propio cliente y quedan en su base. Se
  borran con `99-tmp-drop.sql`, al cerrar `apt-isr-intelsis-cruce-importes`. Los lotes locales no se versionan.
- [Las marcas son heurísticas] → Orientan el análisis. El agente confirma cada causa con consultas
  puntuales antes de proponer una corrección.
- [Una corrección cambia la firma de `PROC_COBROS_ACT`] → Task condicional para alterar
  `TMP_COBROS_ACT_RES` y `TMP_REGENERAR_COBROS_ACT` (D5).

## Migration Plan

1. `01` → `02` → `03` en tepic-prod, con el ok del grupo DDL.
2. Generar los lotes, cargarlos y correr `04`, con el ok del grupo de carga.
3. Primera regeneración (`NRO_CORRIDA` 1) y verificación de conteos.
4. Ciclo de análisis, corrección y regeneración hasta que `TMP_CRUCE_ISR(1)` devuelva 0 filas.
5. Transferir los `TMP_` a `apt-isr-intelsis-cruce-importes` (D10), que ejecuta `99-tmp-drop.sql` al terminar. Ese script
   también es el rollback en cualquier momento: no hay estado previo que restaurar, porque los objetos
   son nuevos.

## Open Questions

- ¿El Excel define la ventana 2021–2025 por la fecha del Financiamiento? No cambia el diseño: las
  marcas `F_FUERA_VENTANA` y `F_FIN_FUERA_VENTANA` cubren ambas lecturas. Se responde durante el
  análisis.
