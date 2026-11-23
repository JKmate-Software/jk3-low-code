# Design

## Context

- `apt-isr-intelsis-cruce-cobros-act` cerró el cruce de cantidades en la corrida 4: 14.585 contratos de
  Intelisis en ambos lados y 0 diferencias. Sus objetos `TMP_` quedaron en tepic-prod para este change
  (su design D10). El inventario está en
  `docs/explorations/isr-intelsis-cruce-cobros-act-diferencias.md`.
- **Granularidad.** El Excel tiene una fila por artículo de cada contrato de Intelisis: 21.382 filas.
  `PROC_COBROS_ACT` tiene una fila por contrato de JakeMate: 21.363 en la corrida 4. Las ventas
  migradas generaron un contrato JK por artículo, así que casi siempre hay una correspondencia 1 a 1.
  Medido sobre la corrida 4:
  - 14.566 contratos de Intelisis tienen igual cantidad de filas en el Excel que contratos JK.
  - 19 tienen una fila más en el Excel.
  - Los 5 primeros caracteres del artículo (`TIPO_CONTRATO` del Excel contra
    `DET_COMPROBANTES.COD_ARTICULO`) coinciden en todos los renglones JK. El código exacto coincide
    solo en 20.552 de 21.367: hay artículos recodificados en la migración, por ejemplo ATAU-4820 en el
    Excel contra ATAU-5000 en JK.
  - Con familia de artículo y total coinciden 21.366 de 21.367.
- **Diferencias ya vistas.**
  - El SP toma un solo CFDI por propuesta (`FIRST 1` del Financiamiento), así que todos los contratos
    de la propuesta salen con el mismo CFDI. Solo 20.730 renglones JK tienen un CFDI que existe en el
    Excel para ese contrato.
  - Los abonos se reparten distinto entre los artículos. CEN6894 tiene 29.142,50 de abonos 2025 en el
    Excel contra 32.157,50 en JK.

## Goals / Non-Goals

**Goals:**
- Comparar las 16 columnas de importe del Excel contra el resultado, por contrato de Intelisis y por
  renglón, con tolerancia, diagnóstico e historial por corrida.
- Reusar todo lo heredado: no volver a cargar el Excel ni duplicar la regeneración.
- Mantener el cruce de cantidades en 0 mientras se corrigen importes.
- Cerrar con el `DROP` de todos los `TMP_` del cruce ISR.

**Non-Goals:**
- Cruzar columnas que no son importes (fechas, estatus, plazo, categoría, sucursal, ruta, CFDI). Se
  exponen como diagnóstico.
- Modificar `PROC_COBROS_ACT`. Los arreglos se validan en la copia `TMP_PROC_COBROS_ACT` y van a un
  change posterior.
- Volver a cargar el Excel o corregir el emparejamiento de cantidades (`TMP_ISR_INTELSIS.MIG_ID`), que
  ya está validado.

## Decisions

### D1. Herencia y versión de los objetos

Los 7 objetos heredados se usan tal cual, con dos excepciones:

- `TMP_CRUCE_ISR_CORRIDAS` suma 5 columnas (`ALTER TABLE ... ADD`, nullable: las corridas 1–4 quedan
  en NULL).
- `TMP_REGENERAR_COBROS_ACT` pasa a v2 (D5).

Antes del DDL, una task verifica que la herencia esté intacta. Los nombres siguen la convención `TMP_`
del change anterior (su D1): son objetos descartables, fuera del naming de SP público/privado. Todos
tienen 31 caracteres o menos.

| Archivo (`sql-prod/`) | Contenido |
|---|---|
| `01-tmp-importes-tablas.sql` | `TMP_ISR_PAR`, `TMP_CRUCE_IMP_HIST`, índices, `ALTER` de `TMP_CRUCE_ISR_CORRIDAS` (7 sentencias) |
| `02-tmp-emparejar-isr.sql` | `TMP_EMPAREJAR_ISR` |
| `03-tmp-cruce-importes.sql` | `TMP_CRUCE_IMPORTES` |
| `04-tmp-regenerar-cobros-act-v2.sql` | `TMP_REGENERAR_COBROS_ACT` v2 |
| `NN-tmp-proc-cobros-act-vN.sql` | Versiones nuevas de la copia del SP, si hacen falta (desde `05`, partiendo de la v3 del change anterior) |
| `correcciones/NN-<slug>.sql` + `-rollback.sql` | Correcciones de datos en producción |
| `99-tmp-drop.sql` | `DROP` de los 11 objetos (heredados y nuevos) |

### D2. Emparejamiento por renglón: contrato + familia de artículo + total más cercano

Las filas del Excel se recorren por propuesta y número de fila. Cada una toma el contrato JK libre de
la misma propuesta con la misma familia de artículo y el total más cercano. Si no hay, toma el de total
más cercano sin mirar el artículo (`SOLO_TOTAL`). Lo que sobra, de cualquier lado, queda como
`SIN_PAR`.

`TMP_ISR_PAR` guarda solo el emparejamiento de la corrida vigente. Se recalcula en cada regeneración,
porque `TMP_COBROS_ACT_RES` cambia.

*Alternativas descartadas:*
- Por CFDI: el SP pone el mismo CFDI en todos los contratos de una propuesta (Context).
- Por código exacto de artículo: deja afuera unos 800 renglones recodificados.
- Solo por total: falla con dos artículos de igual precio.

El algoritmo es voraz y depende del orden. Con los datos medidos alcanza: 21.366 de 21.367 renglones
tienen pareja con familia y total. Si un caso queda mal emparejado, el análisis lo detecta como
`SOLO_TOTAL` o con varias columnas distintas, y se ajusta el criterio (nueva versión de `02`, con ok).

### D3. Columnas comparadas, signo y tolerancia

- Se comparan 16 columnas de importe:
  - `PRECIO_DE_VENTA_SIN_IVA`, `IVA`, `TOTAL_DEL_PRODUCTO`, `SALDO_TOTAL`;
  - `ABONOS_SIN_IVA_ANT`, `IVA_ANT`, `ABONOS_TOTAL_ANT`;
  - `ABONOS_SIN_IVA_ANIO_ACT`, `IVA_ANIO_ACT`, `ABONOS_TOTAL_ANIO_ACT`;
  - `BONIFICACIONES_ANIO_ANT`, `BONIFICACIONES_ANIO_ACT`;
  - `DEVOLUCIONCONTRATOSINIVA`, `DEVOLUCIONCONTRATOIVA`, `IMPORTECANCELACIONSINIVA`,
    `IMPORTECANCELACIONIVA`.
- NULL cuenta como 0: el Excel deja `SALDO_TOTAL` vacío en contratos sin saldo.
- `DIFERENCIA` = JK − Excel: positivo quiere decir que JakeMate tiene de más.
- La tolerancia es un parámetro (`P_TOLERANCIA`) y queda registrada en cada corrida. Una celda es
  distinta si `ABS(DIFERENCIA) >= P_TOLERANCIA`. El valor por defecto es **1**: una diferencia menor
  a $1 se descarta (decisión del desarrollador, 2026-11-20, después de la corrida 6). Las corridas 5
  y 6 se hicieron con 0,01 y `>`. El Excel trae 4 decimales y JK redondea a 2 (12.284,4828 contra
  12.284,483; descuentos de cuota de 383,4161 contra 383,35).
- Los importes se guardan como `DOUBLE PRECISION`, igual que la firma de `PROC_COBROS_ACT`. La
  convención pide `DECIMAL(18,3)` para montos, pero este change replica la salida del SP para comparar
  sin convertir.

### D4. Dos niveles, en formato largo

`TMP_CRUCE_IMPORTES(P_NIVEL, P_TOLERANCIA)` devuelve una fila por cada importe que difiere (formato
largo), en lugar de una fila con 32 columnas. Así se puede agrupar por `COLUMNA` y contar.

- **Nivel 'C'** (contrato de Intelisis): sumas del Excel contra sumas de la propuesta en JK. Muestra
  si el contrato está bien en total aunque los renglones se repartan distinto. Es el nivel que importa
  para el ISR.
- **Nivel 'R'** (renglón): cada pareja de `TMP_ISR_PAR`, con diagnóstico de artículo, fecha, plazo,
  estatus y CFDI de los dos lados. Un renglón `SIN_PAR` sale una sola vez, con su total.

El análisis empieza por el nivel 'C'. El nivel 'R' se usa para explicar las diferencias de 'C' y para
decidir si un reparto distinto entre artículos se acepta.

### D5. Regeneración v2

`TMP_REGENERAR_COBROS_ACT` v2 conserva todo lo de la versión heredada, que lee de `TMP_PROC_COBROS_ACT`.
Al final, en la misma transacción:

1. Ejecuta `TMP_EMPAREJAR_ISR(NRO_CORRIDA)`.
2. Inserta en `TMP_CRUCE_IMP_HIST` las filas de `TMP_CRUCE_IMPORTES('C', tol)` y de
   `TMP_CRUCE_IMPORTES('R', tol)`.
3. Completa `TOLERANCIA`, `FILAS_SIN_PAR`, `CONTRATOS_DIF_IMP`, `CELDAS_DIF_IMP_C` y `CELDAS_DIF_IMP_R`
   en `TMP_CRUCE_ISR_CORRIDAS`, y los devuelve.

Cambia la firma: se agrega `P_TOLERANCIA` y 4 salidas. Ningún otro objeto llama a este procedure: lo
ejecuta el desarrollador. Se llama así:

```sql
EXECUTE PROCEDURE TMP_REGENERAR_COBROS_ACT('2025-12-31', '2024-12-31', '<observaciones>', 0.01);
```

*Alternativa descartada:* un procedure aparte para los importes. Obliga a correr dos cosas por corrida
y deja la puerta abierta a cruzar importes contra un resultado viejo.

### D6. Ciclo de corrección

Es el mismo que en el change anterior.

- **Corrección de datos:** `correcciones/NN-<slug>.sql`, con su rollback extraído antes con `SELECT`.
  Usa códigos (propuesta, contrato, crédito), nunca nombres de clientes, y lleva ok propio.
- **Corrección del SP:** nueva versión de `TMP_PROC_COBROS_ACT` en `sql-prod/NN-tmp-proc-cobros-act-vN.sql`,
  con ok. Los ajustes van limitados a ventas < 01/01/2026, igual que los anteriores. Cada ajuste se
  anota para el change del arreglo definitivo.
- **Diferencia aceptada:** la acepta el desarrollador o la decide Contabilidad. Se documenta con su
  motivo.

Después de cada tanda se regenera y se compara `TMP_CRUCE_IMP_HIST` de la corrida N con la N−1. En cada
corrida, el cruce de cantidades tiene que seguir en 0.

### D7. Confirmaciones

| Operación | Ok |
|---|---|
| `01` a `04` (DDL) | Un ok sobre el grupo, mostrando el contenido actual |
| Cada regeneración | Ok por corrida. Normalmente la corre el desarrollador en IBExpert |
| Corrección de datos | Ok sobre cada script, con su rollback |
| Nueva versión de `TMP_PROC_COBROS_ACT` | Ok propio |
| `99-tmp-drop.sql` | Ok propio al cerrar |
| `SELECT` de análisis | No requiere |

Si el filtro `validateSql` rechaza una sentencia con `SECURITY_ERROR`, la corre el desarrollador a mano,
sin cambios.

### D8. Cierre

- Copiar `TMP_CRUCE_ISR_CORRIDAS` completa (corridas 1 a N) y el resumen de causas al documento de
  diferencias de este change.
- Con ok, ejecutar `99-tmp-drop.sql`.
- La lista de ajustes de la copia del SP (los 4 del change anterior y los de este) queda como insumo
  del change del arreglo definitivo de `PROC_COBROS_ACT`.

## Risks / Trade-offs

- [La regeneración tarda más] → El emparejamiento recorre 21.382 filas con consultas por índice
  (`COD_PROPUESTA`, `COD_CONTRATO`) y el cruce agrega dos pasadas de lectura. Se espera que siga en
  pocos minutos. Si molesta, se corre en horario de bajo uso, como hasta ahora.
- [Emparejamiento voraz] → Puede cruzar mal dos renglones de la misma familia con totales parecidos. Se
  detecta en el análisis (D2) y el nivel 'C' no depende del emparejamiento.
- [Una corrección de importes rompe el cruce de cantidades] → La regeneración sigue calculándolo y se
  verifica en 0 en cada corrida.
- [tepic-prod no está protegida como solo lectura] → Ningún objeto escribe fuera de `TMP_`. Las
  correcciones de datos llevan rollback y ok propio.
- [Datos de clientes del Excel en producción] → Ya estaban cargados (change anterior). Se borran con
  `99-tmp-drop.sql` al cerrar.
- [`ALTER` y `CREATE OR ALTER` sobre objetos heredados] → Inverso documentado en cada encabezado. La
  versión heredada de la regeneración se puede reaplicar desde `05-tmp-proc-cobros-act.sql` del change
  anterior.

## Migration Plan

1. Verificar la herencia.
2. Aplicar `01` → `02` → `03` → `04` con un ok.
3. Corrida 5: el desarrollador la corre en IBExpert. Verificar el cruce de cantidades en 0 y la foto
   inicial de importes.
4. Ciclo de análisis y corrección hasta que no queden diferencias o queden aceptadas.
5. Cierre (D8). Rollback en cualquier momento: `99-tmp-drop.sql`. Los objetos son descartables y las
   correcciones de datos tienen su propio rollback.

## Open Questions

- ¿Contabilidad acepta diferencias de reparto entre artículos de un mismo contrato si el total del
  contrato (nivel 'C') coincide? Se plantea con los primeros datos de la corrida 5.
- ¿El CFDI por renglón (hoy uno solo por propuesta en el SP) es parte del arreglo? No es un importe,
  pero sale en el diagnóstico. Se decide con el desarrollador durante el análisis.
