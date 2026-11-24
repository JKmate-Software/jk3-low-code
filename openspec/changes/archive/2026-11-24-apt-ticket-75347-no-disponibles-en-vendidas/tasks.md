## 1. Respaldo

- [x] 1.1 Extraer el DDL actual de `PROC_GET_INVENTARIO_MANZANA` en DESARROLLO (`extract_ddl` de
      `jk3-TEPIC`, o `RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` por `firebird-desarrollo`) y
      guardarlo, envuelto en `SET TERM`, en
      `db-scripts/inventario_jardines/rollback/inventario-no-disponibles-en-vendidas-rollback.sql`.
      Verificar que tiene la versión del 2026-11-12 (bloque "Vendidas al corte: contrato vigente a la
      fecha de corte") y la firma completa (2 parámetros de entrada, 11 de salida).

## 2. Stored procedure

- [x] 2.1 Aplicar `db-scripts/inventario_jardines/pendientes/inventario-no-disponibles-en-vendidas.sql`
      (`CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA`) en DESARROLLO, según el flujo de
      `db-scripts/README.md`. Verificar con `RDB$PROCEDURE_SOURCE` que el cuerpo calcula
      `VENDIDAS_TOTAL = CAPACIDAD_TOTAL - LIBRES_TOTAL` y que `RDB$PROCEDURE_PARAMETERS` mantiene los 2
      parámetros de entrada y los 11 de salida.
- [x] 2.2 En DESARROLLO, correr `SELECT * FROM PROC_GET_INVENTARIO_MANZANA(NULL, <fecha>)` con tres
      cortes (`CURRENT_DATE`, `'2025-12-31'` y `'2024-12-31'`) y verificar que en cada fila
      `VENDIDAS_TOTAL + LIBRES_TOTAL = CAPACIDAD_TOTAL`,
      `VENDIDAS_CONSTRUIDAS + LIBRES_CONSTRUIDAS = CONSTRUIDAS_TOTAL` y que ningún campo es negativo
      (escenario "Capacidad cierra en todos los jardines").

## 3. Verificación contra datos de Tepic (stock a la fecha de corte)

> Por decisión del desarrollador (2026-11-24), 3.1 a 3.4 se verificaron en DESARROLLO (donde ya
> estaba aplicado el script de 2.1) en lugar de `tepic-test`, que tiene una versión anterior del SP
> (la del 2026-09-14).

- [x] 3.1 El desarrollador aplica el mismo script a mano en `tepic-test` (fuera del flujo de
      `db-scripts/`; no mueve el archivo a `aplicados/`). Verificar NAZARET
      (`PROC_GET_INVENTARIO_MANZANA(1000482, <fecha>)`) con cortes `'2024-12-31'`, `'2025-12-31'` y
      `CURRENT_DATE`: capacidad 864, vendidas 860 y libres 4 en los tres. Si `tepic-test` tiene datos
      distintos de tepic-prod, anotar los valores obtenidos y confirmar solo que vendidas + libres =
      864 y que la parcela 1192052 está en RESERVAS ESPECIALES sin contrato.
      **DESARROLLO:** 864 / 860 / 4 en los tres cortes (construidas 864 = 860 + 4). Parcela 1192052:
      RESERVAS ESPECIALES (`PERMANENTE = 1`, `DISPONIBLE_VENTA = 0`), 0 contratos.
- [x] 3.2 En `tepic-test`, verificar ETERNIDAD (`P_COD_MANZANA = 1000602`) con cortes `'2026-10-31'`,
      `'2026-11-10'` y `CURRENT_DATE`: libres 1349, 1341 y 1334 (o los que dé la base, siempre que
      bajen solo por las ventas de cada período), y que vendidas + libres = 1349 en los tres
      (escenario "Stock a distintas fechas de corte en ETERNIDAD").
      **DESARROLLO:** vendidas/libres 0/1349, 8/1341 y 10/1339 (al 24/11 DESARROLLO tiene 5 ventas
      menos que tepic-prod); suman 1349 en los tres.
- [x] 3.3 En `tepic-test`, con corte a hoy, verificar que ROBLE, TULIPAN, JAZMIN y ALCATRAZ mantienen
      los libres que daba el SP anterior y que sus vendidas suben exactamente en la cantidad de
      parcelas no disponibles sin contrato vigente (en tepic-prod, el 2026-11-24: +157, +138, +133 y
      +19). Anotar los valores en la task.
      **DESARROLLO (corte 2026-11-24)**, vendidas anterior (contrato vigente) → nueva, libres sin
      cambio: ROBLE 991 → 1148 (+157), libres 7; TULIPAN 424 → 562 (+138), libres 45; JAZMIN
      545 → 678 (+133), libres 3; ALCATRAZ 600 → 619 (+19), libres 7; NAZARET 859 → 860 (+1),
      libres 4.
- [x] 3.4 Medir el tiempo de `PROC_GET_INVENTARIO_MANZANA(NULL, CURRENT_DATE)` en `tepic-test`, antes
      y después del script, y confirmar que no empeora (el SP pasa a tener una consulta con `EXISTS`
      menos por manzana).
      **DESARROLLO** (`analyze-query-performance`, 3 iteraciones): SP nuevo 609 ms promedio. La
      consulta de vendidas por contrato que se eliminó, corrida sola sobre todas las manzanas,
      tarda 485 ms: el SP anterior costaba ≈ 1,1 s. No empeora (≈ -44 %).
- [x] 3.5 Confirmar, leyendo
      `JK3-ADA/Forms/111741673-inventario_jardines/eventos/111741673-1117411890-BTNEXPORTAR_CLICK.js`,
      que el evento `BTNEXPORTAR_CLICK` (control `btnExportar`) no necesita cambios: usa los mismos
      campos de salida.

## 4. Reporte

- [x] 4.1 (Manual, desarrollador) En el reporte `reporteInventarioCriptasJardines`, cambiar el título
      de la columna (o grupo de columnas) de vendidas a "Vendidas / No disponibles". Los campos de
      datos no cambian. Verificar con `obtener_json_reporte` (o con una vista previa del reporte) que
      el título nuevo está y que las columnas siguen ligadas a `VENDIDAS_CONSTRUIDAS`,
      `VENDIDAS_SIN_CONSTRUIR` y `VENDIDAS_TOTAL`.
- [x] 4.2 (Agregada a pedido del desarrollador, 2026-11-24) En el evento `BTNEXPORTAR_CLICK`
      (control `btnExportar`), cambiar los títulos de vendidas del Excel a "Vendidas / No
      disponibles Construidas", "Vendidas / No disponibles Sin Construir" y "Total Vendidas / No
      disponibles", manteniendo el armado local con `XLSX`. Se descartó por ahora
      `WebapiJKMT.exportar`: en DESARROLLO `_mapTitulo_` y `_ocultarCod_` no tienen efecto
      (probado 2026-11-24); queda una tarea aparte para el desarrollador. Compilar y verificar el
      `.js` en frío.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `inventario_jardines` ya está en `playwright/formularios.json` y el smoke genérico lo cubre
      sin spec nuevo. Correr `npm test -- -g "inventario_jardines"` y verificar que pasa.

## 6. Verificación manual

- [x] 6.1 El desarrollador genera el reporte "Inventario de Criptas por Jardines" en la base de Tepic
      donde aplicó el script y confirma, con captura, que la columna se titula "Vendidas / No
      disponibles", que NAZARET muestra capacidad 864, vendidas 860 y libres 4, y que ETERNIDAD al
      31/10/2026 muestra vendidas 0 y libres 1349.
      **Hecho con Claude in Chrome en DESARROLLO** (a pedido del desarrollador, 2026-11-24): título
      completo "Vendidas / No disponibles" (tras el ajuste de ancho del desarrollador), NAZARET al
      24/11/2026 864 / 860 / 4, ETERNIDAD al 31/10/2026 1349 / 0 / 1349.

## Workflow follow-up

- Archivar con `jkmate-archive`: sube el DDL al repositorio de migraciones y deja el mensaje de cierre
  en la tarea #6927 y en el ticket #75347.
- Tarea creada para el desarrollador (2026-11-24): "Soportar títulos de columna y columnas ocultas en
  WebapiJKMT.exportar (Export/GenerarExcel)". Al resolverla, migrar `BTNEXPORTAR_CLICK` de este
  formulario a `WebapiJKMT.exportar` como prueba.
- Soporte: revisar las PROPIEDAD VENDIDA sin contrato (ROBLE 2, JAZMIN 1) y las LIBRE con contrato
  vigente (inconsistencias de datos, fuera de este change).
