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

## Pólizas

Change: `apt-polizas-ajuste-nc-t7013`. Cargadas en tepic-prod el 2026-12-01.

Cada asiento de ajuste tiene ahora su póliza contable manual, armada como las 348 que ya existían:

- `COMPROBANTES` + `DET_COMPROBANTES`, con talonario 10707 y tipo 10897 "Polizas Contables Manuales";
- `MOVIMIENTOS_FONDOS` (`MOD_FONDOS`), con `COD_ASIENTO_CONTABLE` = el asiento;
- detalle e imputaciones de centro de costo, que son copia de las del asiento, línea por línea.

`COD_USUARIO` y `COD_USUARIO_CREO` = 1530 (CAJA TESORERIA). No se creó asiento de módulo
(`ASIENTOS_MODULOS`) y los asientos no se modificaron.

| Origen | Período | COD_ASIENTO | Póliza | COD_MOVIMIENTO_FONDO | Fecha (asiento y póliza) | Total | Líneas | Imputaciones CC |
|---|---|---:|---|---:|---|---:|---:|---:|
| #6957 | 2026-01 | 795969 | P-CM00-00000411 | 729752 | 30/11/2026 | 60.161,00 | 33 | 57 |
| #6957 | 2026-02 | 795970 | P-CM00-00000412 | 729753 | 30/11/2026 | 160.269,61 | 35 | 70 |
| #6957 | 2026-03 | 795971 | P-CM00-00000413 | 729754 | 30/11/2026 | 74.210,17 | 31 | 73 |
| #6957 | 2026-04 | 795972 | P-CM00-00000414 | 729755 | 30/11/2026 | 127.462,84 | 33 | 68 |
| #6957 | 2026-05 | 795973 | P-CM00-00000415 | 729756 | 30/11/2026 | 101.913,91 | 33 | 68 |
| #6957 | 2026-06 | 795974 | P-CM00-00000416 | 729757 | 30/11/2026 | 92.363,88 | 30 | 73 |
| #6957 | 2026-07 | 795975 | P-CM00-00000417 | 729758 | 30/11/2026 | 102.183,13 | 31 | 72 |
| #6957 | 2026-08 | 795976 | P-CM00-00000418 | 729759 | 30/11/2026 | 18.476,72 | 25 | 44 |
| #6979 | 2026-01 | 795977 | P-CM00-00000419 | 729760 | 30/11/2026 | 19.326,54 | 38 | 60 |
| #6979 | 2026-02 | 795978 | P-CM00-00000420 | 729761 | 30/11/2026 | 14.041,99 | 33 | 42 |
| #6979 | 2026-03 | 795979 | P-CM00-00000421 | 729762 | 30/11/2026 | 41.576,90 | 30 | 46 |
| #6979 | 2026-04 | 795980 | P-CM00-00000422 | 729763 | 30/11/2026 | 15.439,60 | 32 | 48 |
| #6979 | 2026-05 | 795981 | P-CM00-00000423 | 729764 | 30/11/2026 | 25.074,06 | 31 | 54 |
| #6979 | 2026-06 | 795982 | P-CM00-00000424 | 729765 | 30/11/2026 | 21.948,94 | 30 | 66 |
| #6979 | 2026-07 | 795983 | P-CM00-00000425 | 729766 | 30/11/2026 | 28.424,94 | 35 | 68 |
| #6979 | 2026-08 | 795984 | P-CM00-00000426 | 729767 | 30/11/2026 | 15.288,11 | 31 | 66 |
| #6979 | 2026-09 | 795985 | P-CM00-00000427 | 729770 | 30/11/2026 | 31.308,88 | 33 | 70 |
| #6979 | 2026-10 | 795986 | P-CM00-00000428 | 729771 | 30/11/2026 | 16.435,70 | 26 | 69 |
| #6979 | 2026-11 | 795987 | P-CM00-00000429 | 729772 | 30/11/2026 | 8.268,70 | 26 | 51 |

**Controles** (`db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-08-polizas-controles.sql`):

- **Antes:**
  - los 19 asientos seguían iguales a la traza;
  - ninguno tenía movimiento de fondos;
  - las 50 cuentas tenían una sola cuenta de fondos;
  - el generador del talonario estaba en 410, igual al último número usado.
- **Después:**
  - 19 pólizas, cada una con su comprobante, con el total y la fecha de su asiento;
  - líneas e imputaciones iguales a las del asiento, y debe igual al haber;
  - el generador en 429, igual al último número usado, sin números repetidos (367 pólizas en total);
  - además, cada llamada comparó la póliza con su asiento por cuenta, centro de costo, sucursal y lado.

**Cómo revertir:** `tepic-prod-09-polizas-rollback.sql`. Borra imputaciones, movimientos (el detalle se va en
cascada) y comprobantes. Para revertir una sola póliza, se filtra por su asiento. No toca los asientos.

**Advertencias:**
- **No anular ni editar estas pólizas desde la app.** Anular una póliza dispara
  `PROC_PROCESAR_ANUL_COMPROB`, que puede tocar el asiento, y editar las imputaciones recalcula porcentajes.
- **Si la contadora cambia un asiento de ajuste,** se revierte la póliza de ese asiento con el script 09 y
  se vuelve a crear con `TMP_T7013_CREAR_POLIZA`.
- **Imputaciones de signo opuesto:** 259 imputaciones tienen el signo contrario al lado de su línea, como
  en el asiento. En la pantalla pueden verse con `PORCENTAJE` 0 y el `DEBE` contrario a la línea.
- **Contabilización:** `PROC_IMPORTAR_ASIENTOS_FONDOS` no vuelve a contabilizar estas pólizas, porque ya
  tienen `COD_ASIENTO_CONTABLE`.

**Incidencia:** el primer intento de crear el SP falló porque `COMPROBANTES.TOTAL` y `NRO_ENTERO_COMP` son
columnas `COMPUTED BY`. No se cargó nada: se sacaron del `INSERT` y se volvió a crear con un ok nuevo.

**Fecha 30/11/2026** (2026-12-01, a pedido del desarrollador, `tepic-prod-10-fecha-30-11.sql`): los 19
asientos de ajuste, sus comprobantes (`FECHA` y `FECHA_CONTABLE`) y sus movimientos de fondos quedaron con
fecha 30/11/2026. Se verificaron las 57 fechas.

- **Efecto en el mayor:** el ajuste completo de enero a noviembre cae en noviembre.
- **Período de cada asiento:** lo siguen indicando la descripción (`… AAAA-MM`) y
  `TEPIC_AJUSTES_NC_T7013.PERIODO`/`FECHA`, que conservan la fecha original.
- **Vuelta atrás:** `tepic-prod-10-fecha-30-11-rollback.sql`.
- **Tabla de "Asientos cargados" (al principio):** muestra la fecha con que se cargaron, no la actual.

## Corrección T7112

Change: `apt-tarea-7112-iva-bonif-cremacion-ajustes`. Aplicada en tepic-prod el 2026-12-03. Análisis en
`docs/explorations/tarea-7112-asientos-nc-cuentas-iva.md`.

**Causa:** en `ARTICULOS_REGLAS_CONDICIONALES`, las reglas de IVA de bonificación de SERV-0005 y SERV-0031
(regla 28 CORTO PLAZO IVA PRE BONIF y regla 32 LARGO PLAZO IVA PRE BONIF, `ES_IVA = 1`) apuntaban a las
cuentas de ingreso 4496 · 543 y 4526 · 573, no a las de IVA 4188 · 235 y 4178 · 225. Los asientos de módulo
regenerados en tepic-test, base del cálculo de estos ajustes, imputaron 3.548,10 de IVA a 543/573.

**Qué se hizo:**
- **Configuración:** las 4 reglas pasaron a 4188 (regla 28) y 4178 (regla 32), en tepic-test y tepic-prod.
- **Asientos de ajuste y pólizas:** en cada ajuste se restó de 543/573, con sus centros de costo, el IVA que
  el asiento regenerado había imputado ahí, y se sumó a 235/225. El SP `TMP_T7112_CORREGIR_AJUSTE`:
  - borró las líneas que quedaron en 0;
  - agregó las de 235/225 que faltaban, con leyenda `AJUSTE T7013 (T7112)`;
  - volvió a copiar cada póliza desde su asiento;
  - actualizó el total del movimiento, del comprobante y de la traza.
- **IVA de los asientos vigentes de #6957:** con esto también quedaron en 235/225 los 84,48 que esos
  asientos tenían en 543/573, porque el ajuste ya revierte el vigente completo.

| Origen | Período | COD_ASIENTO | Póliza | Total antes | Total después | Líneas | Imputaciones CC |
|---|---|---:|---|---:|---:|---:|---:|
| #6957 | 2026-01 | 795969 | P-CM00-00000411 | 60.161,00 | 60.161,00 | 33 | 55 |
| #6957 | 2026-02 | 795970 | P-CM00-00000412 | 160.269,61 | 160.218,72 | 33 | 66 |
| #6957 | 2026-03 | 795971 | P-CM00-00000413 | 74.210,17 | 74.176,86 | 31 | 70 |
| #6957 | 2026-04 | 795972 | P-CM00-00000414 | 127.462,84 | 127.408,76 | 33 | 65 |
| #6957 | 2026-05 | 795973 | P-CM00-00000415 | 101.913,91 | 101.835,68 | 31 | 63 |
| #6957 | 2026-06 | 795974 | P-CM00-00000416 | 92.363,88 | 92.243,80 | 28 | 68 |
| #6957 | 2026-07 | 795975 | P-CM00-00000417 | 102.183,13 | 102.032,31 | 29 | 67 |
| #6957 | 2026-08 | 795976 | P-CM00-00000418 | 18.476,72 | 18.468,60 | 24 | 40 |
| #6979 | 2026-01 | 795977 | P-CM00-00000419 | 19.326,54 | 19.326,54 | 38 | 58 |
| #6979 | 2026-02 | 795978 | P-CM00-00000420 | 14.041,99 | 14.041,99 | 33 | 38 |
| #6979 | 2026-03 | 795979 | P-CM00-00000421 | 41.576,90 | 41.576,90 | 30 | 42 |
| #6979 | 2026-04 | 795980 | P-CM00-00000422 | 15.439,60 | 15.439,60 | 32 | 45 |
| #6979 | 2026-05 | 795981 | P-CM00-00000423 | 25.074,06 | 25.074,06 | 31 | 50 |
| #6979 | 2026-06 | 795982 | P-CM00-00000424 | 21.948,94 | 21.948,94 | 30 | 62 |
| #6979 | 2026-07 | 795983 | P-CM00-00000425 | 28.424,94 | 28.424,94 | 35 | 64 |
| #6979 | 2026-08 | 795984 | P-CM00-00000426 | 15.288,11 | 15.288,11 | 31 | 61 |
| #6979 | 2026-09 | 795985 | P-CM00-00000427 | 31.308,88 | 31.308,88 | 33 | 65 |
| #6979 | 2026-10 | 795986 | P-CM00-00000428 | 16.435,70 | 16.435,70 | 26 | 63 |
| #6979 | 2026-11 | 795987 | P-CM00-00000429 | 8.268,70 | 8.268,70 | 26 | 46 |

Los totales bajan solo en #6957 de 2026-02 a 08. En esos períodos la línea de 543/573 estaba al debe y la de
235/225 al haber, así que se reducen las dos. En #6979, el IVA pasa de una cuenta al debe a otra también al
debe, y el total no cambia.

**Controles** (`tepic-prod-15-correccion-controles.sql`):
- **Antes:** los 19 seguían iguales a la traza y al respaldo, y las sumas del staging coincidieron con el
  cálculo de test.
- **Después:**
  - cada cuenta quedó con el neto del respaldo más su diferencia;
  - las demás líneas no cambiaron;
  - en cada ajuste coinciden el debe, el haber, la traza, el movimiento, el neto del comprobante y el
    importe del detalle.

**IVA de corto a largo plazo (5,43):** al regenerar en test con la configuración corregida, en las NC
N-0001-00005840 y N-0001-00005937 (#6957) el IVA de cremación tomó la regla 32 (LP, 225) y no la 28 (CP, 235),
igual que el resto del IVA de esas NC. Para que prod coincida con test, se movieron 5,43 de 4188 · 235 a
4178 · 225 en estos asientos y en sus pólizas, con un UPDATE directo, no con el SP:

| COD_ASIENTO | Período | 235 haber | 225 haber |
|---:|---|---:|---:|
| 795971 | 2026-03 | 661,94 → 667,37 | 101,84 → 96,41 |
| 795972 | 2026-04 | 525,14 → 530,57 | 38,64 → 33,21 |

Los totales no cambian. Después de esto, el ajuste de prod coincide con el de test en todas las combinaciones
de origen, período y cuenta (0 diferencias). Las NC nuevas en esa situación también van a imputar ese IVA a
225.

**Excel actualizados** (en `docs/explorations/`, junto a los originales de la T7013, que no se modificaron):
- `6957-ajuste-asientos-nc-dobles-t7112.xlsx` y `6979-ajuste-asientos-nc-desc-prorrateo-t7112.xlsx`: asientos
  de las NC regenerados en tepic-test con la configuración corregida.
- `7112-ajustes-t7013-prod-antes-despues.xlsx`: los 19 ajustes de prod, antes y después de la corrección.

**Importes previos:** los Excel de la T7013 y la tabla "Asientos cargados" de este documento muestran los
importes de antes de esta corrección.

**Cómo revertir:**
- **Asientos y pólizas:** `tepic-prod-16-correccion-rollback.sql` restaura un asiento o los 19 desde el
  respaldo `TMP_T7112_BKP_*`.
- **Configuración:** bloque 99 (inverso) de `config-12-reglas-iva-bonif.sql`.
- **Respaldo:** los `TMP_T7112_*` se borran en la limpieza (`apt-limpieza-fin-excepcion-tepic-prod`). Desde
  ese momento ya no se puede revertir.
