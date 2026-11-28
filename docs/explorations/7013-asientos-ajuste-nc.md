# Tarea 7013: asientos de ajuste por NC dobles (#6957) y NC por descuento (#6979)

Change: `apt-tarea-7013-asientos-ajuste-nc`. Ticket #72215. Cargados en tepic-prod el 2026-11-27.

## Asientos cargados

Un asiento por origen y período, tipo Diario, con fecha del último día del mes. La traza está en
`TEPIC_AJUSTES_NC_T7013`.

| Origen | Período | COD_ASIENTO | CODIGO | Fecha | Descripción | Total | Líneas | Imputaciones CC |
|---|---|---:|---:|---|---|---:|---:|---:|
| #6957 | 2026-01 | 795969 | 484011 | 31/01/2026 | AJUSTE T7013 NC DOBLES 2026-01 | 60.161,00 | 33 | 57 |
| #6957 | 2026-02 | 795970 | 484012 | 28/02/2026 | AJUSTE T7013 NC DOBLES 2026-02 | 160.269,61 | 35 | 70 |
| #6957 | 2026-03 | 795971 | 484013 | 31/03/2026 | AJUSTE T7013 NC DOBLES 2026-03 | 74.210,17 | 31 | 73 |
| #6957 | 2026-04 | 795972 | 484014 | 30/04/2026 | AJUSTE T7013 NC DOBLES 2026-04 | 127.462,84 | 33 | 68 |
| #6957 | 2026-05 | 795973 | 484015 | 31/05/2026 | AJUSTE T7013 NC DOBLES 2026-05 | 101.913,91 | 33 | 68 |
| #6957 | 2026-06 | 795974 | 484016 | 30/06/2026 | AJUSTE T7013 NC DOBLES 2026-06 | 92.363,88 | 30 | 73 |
| #6957 | 2026-07 | 795975 | 484017 | 31/07/2026 | AJUSTE T7013 NC DOBLES 2026-07 | 102.183,13 | 31 | 72 |
| #6957 | 2026-08 | 795976 | 484018 | 31/08/2026 | AJUSTE T7013 NC DOBLES 2026-08 | 18.476,72 | 25 | 44 |
| #6979 | 2026-01 | 795977 | 484019 | 31/01/2026 | AJUSTE T7013 NC DESC 2026-01 | 19.326,54 | 38 | 60 |
| #6979 | 2026-02 | 795978 | 484020 | 28/02/2026 | AJUSTE T7013 NC DESC 2026-02 | 14.041,99 | 33 | 42 |
| #6979 | 2026-03 | 795979 | 484021 | 31/03/2026 | AJUSTE T7013 NC DESC 2026-03 | 41.576,90 | 30 | 46 |
| #6979 | 2026-04 | 795980 | 484022 | 30/04/2026 | AJUSTE T7013 NC DESC 2026-04 | 15.439,60 | 32 | 48 |
| #6979 | 2026-05 | 795981 | 484023 | 31/05/2026 | AJUSTE T7013 NC DESC 2026-05 | 25.074,06 | 31 | 54 |
| #6979 | 2026-06 | 795982 | 484024 | 30/06/2026 | AJUSTE T7013 NC DESC 2026-06 | 21.948,94 | 30 | 66 |
| #6979 | 2026-07 | 795983 | 484025 | 31/07/2026 | AJUSTE T7013 NC DESC 2026-07 | 28.424,94 | 35 | 68 |
| #6979 | 2026-08 | 795984 | 484026 | 31/08/2026 | AJUSTE T7013 NC DESC 2026-08 | 15.288,11 | 31 | 66 |
| #6979 | 2026-09 | 795985 | 484027 | 30/09/2026 | AJUSTE T7013 NC DESC 2026-09 | 31.308,88 | 33 | 70 |
| #6979 | 2026-10 | 795986 | 484028 | 31/10/2026 | AJUSTE T7013 NC DESC 2026-10 | 16.435,70 | 26 | 69 |
| #6979 | 2026-11 | 795987 | 484029 | 30/11/2026 | AJUSTE T7013 NC DESC 2026-11 | 8.268,70 | 26 | 51 |

Totales al debe (= haber): #6957 737.041,26, de los cuales 732.500,08 son la 4104 CLIENTES CONTADO; #6979
237.134,36. Coinciden con los Excel `6957-ajuste-asientos-nc-dobles.xlsx` y
`6979-ajuste-asientos-nc-desc-prorrateo.xlsx`, período por período.

## Cómo se calculó

- **Diferencia:** asiento de módulo regenerado (debió ser) menos asiento contable vigente (cómo está), neto
  por cuenta y, para los centros de costo, neto por cuenta, centro de costo y sucursal. Se aplicó la regla
  de `PROC_IMPORTAR_ASIENTOS_CONTAB`.
- **Origen de los datos:** la copia `tepic-test`, que es el backup de prod del 25/11/2026, con los universos
  `TMP_NCD_UNIVERSO` (1.787 NC) y `TMP_NCP_ASI_UNIVERSO` (1.782 NC).
- **Paso a prod:** staging en `TMP_T7013_AJ_CUENTA` (596 filas) y `TMP_T7013_AJ_CC` (1.165 filas). El SP
  `TMP_T7013_CARGAR_AJUSTE` cargó un asiento por llamada.

## Controles

- **Antes de cargar:**
  - el staging en prod es idéntico al cálculo de la copia: sumas de control por período, por cuenta y por
    centro de costo;
  - los asientos vigentes en prod son idénticos a los de la copia, así que nadie los editó después del
    25/11;
  - el ejercicio 2026 está abierto.
- **Después de cargar:**
  - el detalle y los centros de costo cargados son iguales al staging (0 diferencias);
  - las sumas de control de los asientos cargados son iguales a las de la copia.

  Por lo tanto, el neto vigente más el ajuste es igual al asiento regenerado, por cuenta y período.
- **Única cuenta con centro de costo sin imputación en un mes:** la 4767 de #6979 en 2026-02 (-8.987,08).
  Es correcto: el asiento vigente 716472 (N-0001-00006893) la tenía sin centro de costo, y el regenerado la
  pasa a la 4768 con centro de costo 143 y sucursal 2010.

## Cómo revertir

Con `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-05-rollback.sql`, por asiento (origen y
período) o los 19 juntos. Borra el asiento; el detalle y las imputaciones se van en cascada. Si la contadora
ya editó un asiento, el rollback borra también su edición.

## Advertencias

- **No regenerar ni volver a importar a contabilidad las NC de los dos universos** (`TEPIC_NCDOBLES_REHACER`
  y `TEPIC_NCDESC_REHACER`). Sus asientos de módulo en prod siguen con el detalle viejo, porque solo se
  regeneraron en la copia, y el ajuste quedaría contado dos veces.
- **El número de asiento es el correlativo actual** (484011 a 484029), aunque la fecha sea la de los meses
  ajustados.

## Para revisar con la contadora

- **Casos que van a la 3974 DEVOLUCIONES A CLIENTES** y no a la 4104: N-0001-00005591 (#6957),
  N-0002-00000679 y N-0000-00000259 (#6979).
- **Cuentas que cambian en #6957:**
  - aparecen en el asiento regenerado: 543, 570, 573 y 548;
  - dejan de aparecer: 50, 249, 1313/1316 y 812/818.
- **#6979:** 9 asientos vigentes tenían la 4104 duplicada o triplicada (2.775,26 de más). El ajuste también
  corrige ese exceso.

Las diferencias que encuentre las corrige editando el asiento correspondiente.

## Incidencias durante la carga

- **Filtro de seguridad del MCP:** rechaza cualquier `UNION`. Las consultas se rehicieron con una sola fuente
  y `FULL OUTER JOIN` (design D2).
- **Cálculo de la fecha en el SP:** en tepic-prod, `MOD` devuelve un valor con decimales y la primera llamada
  falló al armar la fecha. No se cargó nada; se recompiló el SP con año y mes en variables `INTEGER`.
- **Descripción de los asientos de #6979:** quedó con espacios de más, porque `IIF` devuelve `CHAR`
  rellenado. Se corrigió con `tepic-prod-06-corregir-descripcion.sql`; el SP del script 02 ya tiene el
  `TRIM`.
