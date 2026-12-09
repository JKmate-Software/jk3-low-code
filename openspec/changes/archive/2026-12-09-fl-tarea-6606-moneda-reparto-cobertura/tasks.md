# Tasks

## 1. Reparto en moneda local en LIST_COBERTURA_ART_A_FACTURAR

- [x] 1.1 Extraer el DDL vigente de `LIST_COBERTURA_ART_A_FACTURAR` con `extract_ddl` (`jk3-PLENITEST`) y
  guardarlo, envuelto en `SET TERM`, en
  `db-scripts/facturacion_serv_sepelio/rollback/list-cobertura-art-a-facturar-peso-pesificado-rollback.sql`.
  Verificar que coincida con la base del script pendiente: solo puede diferir en las líneas `-- 6606`,
  el encabezado, el comentario con "debería" y el tab de `CASO='3'`. Si difiere en algo más, rehacer
  el pendiente antes de seguir.
- [x] 1.2 Antes de aplicar, cargar el fixture
  `db-scripts/facturacion_serv_sepelio/datos-prueba/cobertura-uf-dos-articulos-con-descuento.sql`
  (no pasa por `pendientes/`). Guardar la salida de
  `SELECT * FROM LIST_COBERTURA_ART_A_FACTURAR(1, 60652)` como línea base: con el peso mezclado se
  espera solo `SERVI01`, con `TOTAL_ARTICULO` ≈ 497376.84.
- [x] 1.3 Aplicar `db-scripts/facturacion_serv_sepelio/pendientes/list-cobertura-art-a-facturar-peso-pesificado.sql`
  (`CREATE OR ALTER`, misma firma) con la confirmación del flujo de `jkmate-apply`. Verificar que
  `RDB$PROCEDURE_SOURCE` contenga las líneas `-- 6606`.
- [x] 1.4 Verificar la spec `facturacion_serv_sepelio/reparto-cobertura-entre-articulos` con
  `SELECT * FROM LIST_COBERTURA_ART_A_FACTURAR(1, 60652)`.
  - Antes, confirmar que `DATOS_MONEDA(3, CURRENT_DATE)` sigue en 39000 y `MONTO_CUBRE` de 60652/1 en
    497250.
  - Se espera `CASO` `1W` y `SUMA_DETALLE` 642250.
  - `TOTAL_ARTICULO` ≈ 384986.47 (`SERV1017`) y ≈ 112263.53 (`SERVI01`), que suman 497250, igual que
    `MONTO_CUBRE - DESCUENTO`.
- [x] 1.5 Control negativo: elegir una cobertura sin `COD_MONEDA` con dos o más artículos en
  `COBERTURAS_ARTICULOS_FACTURAR`, o un servicio con una cobertura así. Comparar la salida de
  `LIST_COBERTURA_ART_A_FACTURAR` antes y después del cambio (correrla antes de 1.3) o recalcular a
  mano `CF.MONTO - CF.DESCUENTO`: tiene que dar los mismos valores.
- [x] 1.6 Verificar que `SELECT * FROM PROC_VALIDAR_FACT_DE_COBERTURA(...)` acepta el reparto de 1.4,
  con diferencia ≤ 0.009. Revisar la firma con `extract_ddl` antes de llamarlo; es solo lectura.
  Resultado (2026-12-09): el paso 5 (reparto contra el total de la cobertura) pasa, con
  `TOTAL_A_FACTURAR` 497250. El paso 6 rechaza el servicio 60652 por sus datos: el artículo `SV1001` no
  tiene `ORDEN_ENTIDAD_PAGA`. Es ajeno al change y fallaría igual con la versión anterior.
- [x] 1.7 Ejecutar la limpieza del fixture que figura en su encabezado. Comprobar que
  `LIST_COBERTURA_ART_A_FACTURAR(1, 60652)` vuelve a la rama `1Q`, con `TOTAL_ARTICULO` =
  `SEPENT_MONTO_CUBRE`, igual que antes del change.

## 2. Testing

- [ ] 2.1 Testing automatizado (Playwright): no hay cambios de estructura ni de JS. Correr
  `npm test -- -g "facturacion_serv_sepelio"` (usa el spec puntual
  `playwright/specs/facturacion_serv_sepelio.spec.js`) desde el toolchain aparte de
  `playwright/README.md`. Se espera verde, sin regresiones de apertura.
  Resultado (2026-12-09): 2 fallas ajenas al change, ninguna llega a ejecutar el SP. El smoke genérico
  no despliega el combo `perfil_facturacion_JKSEARCH` (timeout). El spec puntual usa el servicio 60649,
  cuya cobertura ya está facturada (M-0014-00005436), y la grilla COBERTURAS viene vacía.
- [x] 2.2 Verificación manual (con confirmación del desarrollador): con el fixture cargado (antes de
  1.7), si se emite una factura de prueba de la cobertura 1167 del servicio 60652 desde
  `abm/facturacion_serv_sepelio`, el detalle por artículo del comprobante tiene que coincidir con el
  reparto de 1.4. Es un estado externo (el comprobante), que Playwright no valida.
  Resultado (2026-12-09): el 60652 ya estaba facturado. Se usó el servicio 60658 (código 011025,
  convertido de la llamada 1695), con el fixture recargado y `SV1001` asignado a la cobertura 1167.
  El desarrollador facturó la cobertura 1167: comprobante M-0014-00005440, con `SERV1000` 384986.473
  y `SERVI01` 112263.527, total 497250. Coincide con el reparto de 1.4. Fixture borrado después.

## Workflow follow-up

- Al archivar: comentario técnico de cierre en la tarea #6606 (no tiene ticket asociado).
