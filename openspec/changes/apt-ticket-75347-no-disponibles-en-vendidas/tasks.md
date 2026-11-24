## 1. Respaldo

- [ ] 1.1 Extraer el DDL actual de `PROC_GET_INVENTARIO_MANZANA` en DESARROLLO (`extract_ddl` de
      `jk3-TEPIC`, o `RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` por `firebird-desarrollo`) y
      guardarlo, envuelto en `SET TERM`, en
      `db-scripts/inventario_jardines/rollback/inventario-no-disponibles-en-vendidas-rollback.sql`.
      Verificar que tiene la versión del 2026-11-12 (bloque "Vendidas al corte: contrato vigente a la
      fecha de corte") y la firma completa (2 parámetros de entrada, 11 de salida).

## 2. Stored procedure

- [ ] 2.1 Aplicar `db-scripts/inventario_jardines/pendientes/inventario-no-disponibles-en-vendidas.sql`
      (`CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA`) en DESARROLLO, según el flujo de
      `db-scripts/README.md`. Verificar con `RDB$PROCEDURE_SOURCE` que el cuerpo calcula
      `VENDIDAS_TOTAL = CAPACIDAD_TOTAL - LIBRES_TOTAL` y que `RDB$PROCEDURE_PARAMETERS` mantiene los 2
      parámetros de entrada y los 11 de salida.
- [ ] 2.2 En DESARROLLO, correr `SELECT * FROM PROC_GET_INVENTARIO_MANZANA(NULL, <fecha>)` con tres
      cortes (`CURRENT_DATE`, `'2025-12-31'` y `'2024-12-31'`) y verificar que en cada fila
      `VENDIDAS_TOTAL + LIBRES_TOTAL = CAPACIDAD_TOTAL`,
      `VENDIDAS_CONSTRUIDAS + LIBRES_CONSTRUIDAS = CONSTRUIDAS_TOTAL` y que ningún campo es negativo
      (escenario "Capacidad cierra en todos los jardines").

## 3. Verificación contra datos de Tepic (stock a la fecha de corte)

- [ ] 3.1 El desarrollador aplica el mismo script a mano en `tepic-test` (fuera del flujo de
      `db-scripts/`; no mueve el archivo a `aplicados/`). Verificar NAZARET
      (`PROC_GET_INVENTARIO_MANZANA(1000482, <fecha>)`) con cortes `'2024-12-31'`, `'2025-12-31'` y
      `CURRENT_DATE`: capacidad 864, vendidas 860 y libres 4 en los tres. Si `tepic-test` tiene datos
      distintos de tepic-prod, anotar los valores obtenidos y confirmar solo que vendidas + libres =
      864 y que la parcela 1192052 está en RESERVAS ESPECIALES sin contrato.
- [ ] 3.2 En `tepic-test`, verificar ETERNIDAD (`P_COD_MANZANA = 1000602`) con cortes `'2026-10-31'`,
      `'2026-11-10'` y `CURRENT_DATE`: libres 1349, 1341 y 1334 (o los que dé la base, siempre que
      bajen solo por las ventas de cada período), y que vendidas + libres = 1349 en los tres
      (escenario "Stock a distintas fechas de corte en ETERNIDAD").
- [ ] 3.3 En `tepic-test`, con corte a hoy, verificar que ROBLE, TULIPAN, JAZMIN y ALCATRAZ mantienen
      los libres que daba el SP anterior y que sus vendidas suben exactamente en la cantidad de
      parcelas no disponibles sin contrato vigente (en tepic-prod, el 2026-11-24: +157, +138, +133 y
      +19). Anotar los valores en la task.
- [ ] 3.4 Medir el tiempo de `PROC_GET_INVENTARIO_MANZANA(NULL, CURRENT_DATE)` en `tepic-test`, antes
      y después del script, y confirmar que no empeora (el SP pasa a tener una consulta con `EXISTS`
      menos por manzana).
- [ ] 3.5 Confirmar, leyendo
      `JK3-ADA/Forms/111741673-inventario_jardines/eventos/111741673-1117411890-BTNEXPORTAR_CLICK.js`,
      que el evento `BTNEXPORTAR_CLICK` (control `btnExportar`) no necesita cambios: usa los mismos
      campos de salida.

## 4. Reporte

- [ ] 4.1 (Manual, desarrollador) En el reporte `reporteInventarioCriptasJardines`, cambiar el título
      de la columna (o grupo de columnas) de vendidas a "Vendidas / No disponibles". Los campos de
      datos no cambian. Verificar con `obtener_json_reporte` (o con una vista previa del reporte) que
      el título nuevo está y que las columnas siguen ligadas a `VENDIDAS_CONSTRUIDAS`,
      `VENDIDAS_SIN_CONSTRUIR` y `VENDIDAS_TOTAL`.

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `inventario_jardines` ya está en `playwright/formularios.json` y el smoke genérico lo cubre
      sin spec nuevo. Correr `npm test -- -g "inventario_jardines"` y verificar que pasa.

## 6. Verificación manual

- [ ] 6.1 El desarrollador genera el reporte "Inventario de Criptas por Jardines" en la base de Tepic
      donde aplicó el script y confirma, con captura, que la columna se titula "Vendidas / No
      disponibles", que NAZARET muestra capacidad 864, vendidas 860 y libres 4, y que ETERNIDAD al
      31/10/2026 muestra vendidas 0 y libres 1349.

## Workflow follow-up

- Archivar con `jkmate-archive`: sube el DDL al repositorio de migraciones y deja el mensaje de cierre
  en la tarea #6927 y en el ticket #75347.
- Soporte: revisar las PROPIEDAD VENDIDA sin contrato (ROBLE 2, JAZMIN 1) y las LIBRE con contrato
  vigente (inconsistencias de datos, fuera de este change).
