# Revisión del DDL — `PROC_LIST_AFECTACION_CUENTAS`

Change `amo-consulta-afectacion-cuentas-contables` · Tarea #D-6416 · Task 2.1

**Estado: aplicado en DESARROLLO el 2026-10-26.** El desarrollador lo confirmó y lo corrió a mano en
SQLHammer. Está registrado en `db-scripts/consulta_afectacion_cuentas/aplicados/20261026-01-proc-list-afectacion-cuentas.sql`,
con el mismo contenido revisado. Las verificaciones de abajo dieron todas lo esperado (detalle en la task 2.1).
La compatibilidad con el reporte Stimulsoft se verifica cuando RGOMEZ lo desarrolle (task 5.6).

## Qué se aplica

| | |
|---|---|
| Archivo | `db-scripts/consulta_afectacion_cuentas/pendientes/01-proc-list-afectacion-cuentas.sql` (183 líneas, solo ASCII) |
| Objeto | `PROC_LIST_AFECTACION_CUENTAS`, **nuevo**. Verificado inexistente el 2026-10-21 y de nuevo el 2026-10-26 a las 11:52: 0 en `RDB$PROCEDURES`, 0 SP con "AFECTACION" en el nombre, 0 en `RDB$DEPENDENCIES` y 0 webservices |
| Tipo de cambio | `CREATE OR ALTER PROCEDURE`, una sola sentencia entre `SET TERM ^ ;` y `SET TERM ; ^` |
| Destructivo | No. No modifica tablas, datos ni objetos existentes; no lleva respaldo en `rollback/` |
| Inverso | `DROP PROCEDURE PROC_LIST_AFECTACION_CUENTAS;` (en el encabezado) |
| Dependencias | Lee `ARTICULOS`, `ALICUOTAS`, `CAT_DESCUENTOS`, `CAT_RECARGOS`, `CAT_GASTOS`, `CONCEPTOS`, `CONCEPTOS_COMPRAS`, `GASTOS`, `CUENTAS_FONDOS` y `CUENTAS`. Solo lectura |
| Modo de aplicación | Manual: `firebird-escritura` no está conectado en esta sesión |

## Contrato

```
PROC_LIST_AFECTACION_CUENTAS (P_COD_CUENTA INTEGER, P_TABLA VARCHAR(31), P_ENTIDAD VARCHAR(100))
RETURNS (TABLA VARCHAR(31), COD_ENTIDAD VARCHAR(50), ENTIDAD VARCHAR(100), ROL_CUENTA VARCHAR(31),
         COD_CUENTA INTEGER, CODIGO_JERARQUICO VARCHAR(50), DESCRIPCION_CUENTA VARCHAR(50))
```

## Inventario de columnas

Se extrajeron del script las 53 ternas tabla / rol / columna y se compararon con dos fuentes: el alcance de la
tarea menos las `_TRAS` (V1) y las columnas `COD_CUENTA*` reales de cada tabla en DESARROLLO.
- Cada rama lee la tabla que dice su literal y filtra la misma columna que devuelve.
- Ninguna columna está repetida.
- Todos los roles siguen la regla de nombres.

| Tabla | Columnas incluidas (rol = sufijo) | Inc. | Excluidas | Tarea | En la base |
|---|---|---|---|---|---|
| `ARTICULOS` | `COMPRA`, `COMPRA_2`, `COMPRA_3`, `COMPRA_4`, `VENTA_DEBE`, `VENTA_HABER`, `VENTA_3`, `VENTA_4`, `IVA_ARTICULO`, `DEBE_ING_DIF`, `HABER_ING_DIF` | 11 | 2 `_TRAS` + 3 NIF | 13 | 16 |
| `ALICUOTAS` | `COMPRA`, `COMPRA_2`, `COMPRA_3`, `VENTA_DEBE`, `VENTA_HABER`, `VENTA_3`, `VENTA_4` | 7 | 2 `_TRAS` + 3 NIF + `FONDO_1` | 9 | 13 |
| `CAT_DESCUENTOS` | `COMPRA`, `COMPRA_2`, `COMPRA_3`, `VENTA_DEBE`, `VENTA_HABER`, `VENTA_3`, `VENTA_4`, `IVA_DESCUENTO`, `FIJA_DESCUENTO` | 9 | 2 `_TRAS` + 3 NIF | 11 | 14 |
| `CAT_RECARGOS` | `COMPRA`, `COMPRA_2`, `COMPRA_3`, `VENTA_DEBE`, `VENTA_HABER`, `VENTA_3`, `VENTA_4`, `IVA_RECARGO` | 8 | 2 `_TRAS` + 3 NIF | 10 | 13 |
| `CAT_GASTOS` | `COMPRA_2`, `COMPRA_3`, `VENTA_DEBE`, `VENTA_HABER`, `VENTA_3`, `VENTA_4` | 6 | 2 `_TRAS` + 3 NIF | 8 | 11 |
| `CONCEPTOS` | `COD_CUENTA` (rol `CUENTA`), `COD_CUENTA_2` a `_8` (`CUENTA_2` a `CUENTA_8`) | 8 | 1 NIF | 8 | 9 |
| `CONCEPTOS_COMPRAS` | `COD_CUENTA` (rol `CUENTA`), `IVA_CONCEPTO` | 2 | 1 NIF | 2 | 3 |
| `GASTOS` | `IVA_GASTO` | 1 | — | 1 | 1 |
| `CUENTAS_FONDOS` | `COD_CUENTA_CONTABLE` (rol `CONTABLE`) | 1 | PK `COD_CUENTA`, `FONDO`, `FONDO_DEUDOR`, `PUNITORIOS`, `REDONDEO`, 2 NIF | 1 | 8 |
| **Total** | | **53** | **35** | **63** | **88** |

- **Contra la tarea:** 63 columnas − 10 `_TRAS` = 53. No falta ni sobra ninguna.
- **Contra la base:** 88 columnas `COD_CUENTA*` = 53 incluidas + 35 excluidas a propósito:
  - 19 NIF;
  - 10 `_TRAS`;
  - `ALICUOTAS.COD_CUENTA_FONDO_1`;
  - 5 de `CUENTAS_FONDOS`: su PK, que es la clave de la entidad y no una asignación, y 4 cuentas de fondos.

  No queda ninguna columna sin clasificar.
- `CUENTAS_FONDOS.COD_CUENTA_FONDO` no figura en la lista de exclusiones de la tarea, pero tampoco en la de
  incluidas. Es una cuenta de fondos (FK a `CUENTAS_FONDOS`) y queda fuera.

## Lista de control

### Alcance (decisiones del 2026-10-26)
- [x] 53 columnas de cuenta: `ARTICULOS` 11, `ALICUOTAS` 7, `CAT_DESCUENTOS` 9, `CAT_RECARGOS` 8, `CAT_GASTOS` 6,
  `CONCEPTOS` 8, `CONCEPTOS_COMPRAS` 2, `GASTOS` 1, `CUENTAS_FONDOS` 1.
- [x] Sin las 10 `*_VENTA_*_TRAS` (V1), sin columnas `*_NIF`, sin `COD_CUENTA_FONDO_1` ni las cuentas de fondos de
  `CUENTAS_FONDOS`.
- [x] Lista todas las entidades, también las dadas de baja (V2).
- [x] Filtro de cuenta por igualdad exacta, sin subcuentas (V3).
- [x] Contrato de siete columnas: conformidad provisoria de RGOMEZ (V5). La validación definitiva del reporte
  queda en la task 5.6.

### Convenciones (`firebird-conventions`)
- [x] Nombre de 28 caracteres (límite 31), prefijo `PROC_LIST_` de listado y parámetros con `P_`.
- [x] Encabezado con Nombre, Descripción y Última modificación.
- [x] Sin palabras reservadas como identificadores.
- [x] Set-based: un solo `FOR SELECT`, sin cursores anidados.
- [~] Sin `RESULTADO`/`MENSAJE_ERROR`. Es un apartamiento justificado (design D2):
  - no hay nada que validar;
  - el Excel de `WebapiJKMT.exportar` exporta todas las columnas de salida;
  - 24 de los 34 `PROC_LIST_*` con webservice tampoco lo tienen.

### Comportamiento (probado con `query_database` sobre el SELECT, 2026-10-26)
- [x] Sin filtros: 4.859 filas. Con `COUNT(*) OVER (PARTITION BY TABLA, COD_ENTIDAD, ROL_CUENTA)` hay 0 filas
  en grupos duplicados y 0 claves nulas. El `LEFT JOIN CUENTAS` es por PK y no multiplica filas.
- [x] 0 filas fuera del plan hoy. La marca `(No existe en el plan de cuentas)` se decide con
  `IIF(C.COD_CUENTA IS NULL, ...)`, no por descripción nula.
- [x] Filtro por cuenta: la 1719 da 25 filas, igual que un conteo independiente columna por columna.
- [x] Filtro por tabla: `ARTICULOS` da 3.551. Filtro por entidad: `'cuota'` en minúsculas encuentra las
  descripciones en mayúsculas.
- [x] `TABLA` y `ROL_CUENTA` salen con `TRIM`: los literales de la unión son `CHAR`.
- [x] Las 16 asignaciones a cuentas no imputables salen sin filtro de cuenta y con los filtros de tabla y
  entidad.
- [x] Unos 54 contextos por consulta (límite de Firebird: 256). La CTE se referencia una sola vez.

## Cómo aplicarlo (manual)

1. Abrir el archivo en SQLHammer conectado a DESARROLLO y ejecutar **el archivo completo**, con los `SET TERM`.
2. Avisar al agente: el script pasa a `aplicados/AAAAMMDD-01-proc-list-afectacion-cuentas.sql` con el encabezado
   de trazabilidad, y se corren las verificaciones de abajo.

## Verificación después de aplicar (task 2.1)

Todas son lecturas con `query_database`:

```sql
-- (a) volumen por tabla: 4.859 en total en DESARROLLO al 2026-10-26
SELECT TABLA, COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL) GROUP BY 1;

-- (b)(c) sin espacios a la derecha, sin roles excluidos
SELECT COUNT(*) N,
       SUM(IIF(CHAR_LENGTH(TABLA) <> CHAR_LENGTH(TRIM(TABLA))
            OR CHAR_LENGTH(ROL_CUENTA) <> CHAR_LENGTH(TRIM(ROL_CUENTA)), 1, 0)) CON_ESPACIOS,
       SUM(IIF(ROL_CUENTA CONTAINING 'TRAS' OR ROL_CUENTA CONTAINING 'NIF' OR ROL_CUENTA = 'FONDO_1', 1, 0)) EXCLUIDOS
FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL);

-- (h) duplicados: tiene que devolver cero filas. Lista cada clave repetida, incluidas las que tienen NULL
SELECT TABLA, COD_ENTIDAD, ROL_CUENTA, COUNT(*) VECES
FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL)
GROUP BY TABLA, COD_ENTIDAD, ROL_CUENTA
HAVING COUNT(*) > 1;

-- (h') claves nulas: tiene que dar 0
SELECT COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL)
WHERE TABLA IS NULL OR COD_ENTIDAD IS NULL OR ROL_CUENTA IS NULL;

-- (d) filtros sin coincidencias: 0 filas, sin error
SELECT COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(NULL, 'MOVIMIENTOS_FONDOS', NULL);
SELECT COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(-1, NULL, NULL);

-- (e) cuenta exacta: 25 filas para la 1719
SELECT COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(1719, NULL, NULL);

-- (f) entidad: solo artículos que contienen 'cuota' (8 filas)
SELECT ENTIDAD, ROL_CUENTA FROM PROC_LIST_AFECTACION_CUENTAS(NULL, 'ARTICULOS', 'cuota');
```

Si un resultado no coincide, no se sigue con el webservice (task 3.2): se revisa con el desarrollador.

### Por qué no se usa `COUNT(DISTINCT TABLA || '|' || COD_ENTIDAD || '|' || ROL_CUENTA)`

Se probó el 2026-10-26 con `query_database`, sobre filas sintéticas armadas en memoria en `RDB$DATABASE`:
- un duplicado real;
- un duplicado con `COD_ENTIDAD` NULL;
- una colisión de separador (`'T'`+`'A|B'` contra `'T|A'`+`'B'`);
- una fila normal.

| Método | Resultado | Lectura |
|---|---|---|
| `COUNT(DISTINCT concatenación)` | 7 filas, **3** claves | Incorrecto: hay 5 claves y 2 filas de más |
| `GROUP BY … HAVING COUNT(*) > 1` | 2 grupos: `X/1/R` ×2 y `Y/<NULL>/R` ×2 | Correcto |

Con la concatenación:
- **Las claves con NULL desaparecen:** `'Y' || NULL` es NULL y `COUNT(DISTINCT)` no lo cuenta.
- **El separador produce colisiones:** si un campo contiene `|`, dos claves distintas se juntan en una.
- **No nombra el duplicado:** solo da una diferencia de conteos, sin decir qué clave está repetida.

Los dos primeros problemas solo bajan el conteo de claves. Por eso `N = N_CLAVES` sí prueba que no hay
duplicados, y el resultado previo (4.859 = 4.859) era válido. Pero si `N > N_CLAVES`, no distingue un duplicado
real de una falsa alarma, y no dice cuál es.

En los datos actuales no se dan esos casos:
- 0 claves nulas en la salida;
- `COD_ARTICULO`, la única PK de texto, tiene 0 nulos, 0 `|` y 0 espacios en 2.525 artículos;
- 2.525 valores distintos al normalizar con `UPPER(TRIM())`, collation ISO8859_1;
- `TABLA` y `ROL_CUENTA` son literales fijos sin separador.

Igual se reemplaza por (h), que agrupa por las tres columnas: no depende de separadores, agrupa las claves NULL
juntas y lista la clave repetida.
