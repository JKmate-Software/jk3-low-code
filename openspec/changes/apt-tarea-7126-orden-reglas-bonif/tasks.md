# Tasks

Base: tepic-test, por `firebird-clientes` con `base: "tepic-test"` explícito (la consulta F, con
`base: "tepic-prod"`, solo lectura). Cada sentencia que escribe va con `change: "apt-tarea-7126-orden-reglas-bonif"`;
los `SELECT` no. Scripts en `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`. Un ok explícito del desarrollador
por grupo de sentencias que escriben.

## 1. Configuración en tepic-test (design D1, D2)

- [ ] 1.1 Con ok, correr `config-17-orden-reglas-bonif.sql` en tepic-test: PRE-1, PRE-2, U1 a U6, POST-1 y POST-2.

  Verificación:
  - PRE-1: 48 filas con `ORD_B = ORD_F = 1` y las listas de U1 a U5; PRE-2: 6 filas;
  - filas afectadas: U1 8, U2 8, U3 9, U4 12, U5 11, U6 2 (si alguna no coincide, se para);
  - POST-1: 0 filas; POST-2: 4 filas, solo LOCAL-0136 y LOCAL-0138.

## 2. Regeneración de las NC afectadas en tepic-test (design D3)

- [ ] 2.1 Con ok, correr los pasos 1 (tablas) y 2 (conjunto y fotos) de `tepic-test-18-regenerar-afectadas.sql`.

  Verificación: control 2.6 con NCD 59 y NCP 10 (o la cantidad que dé, explicada contra la del 2026-12-04) y
  `SIN_FOTO = 0`; `TMP_T7126_ASI_ANT` y `TMP_T7126_CC_ANT` con filas.
- [ ] 2.2 Con ok, correr el paso 3 (reseteo) del script 18.

  Verificación: `TMP_NCD_UNIVERSO` y `TMP_NCP_ASI_UNIVERSO` tienen en `PENDIENTE` exactamente las NC del
  conjunto; sus filas ya no están en `TMP_NC*_ASI_NUEVO`.
- [ ] 2.3 Correr `SELECT * FROM TMP_NCD_REGENERAR(200)` y `SELECT * FROM TMP_NCP_REGENERAR(200)` hasta
  `PENDIENTES = 0`, y después el paso 5 del script 18.

  Verificación: `ERRORES = 0` (si hay, se revisa `SALIDO` y se decide con el desarrollador); control 5.1 con
  `SIN_NUEVO = 0`.

## 3. Controles y cálculo de la corrección (design D4)

- [ ] 3.1 Correr C1 a C4 de `tepic-test-19-calcular-correccion.sql`.

  Verificación:
  - C1: todo `OK` (NCD 1.787, NCP 1.782);
  - C2: 0 filas;
  - C3: solo bajan cuentas de venta y suben cuentas de bonificación 4.7 por el mismo importe, nunca 4104.
    En N-0004-00002435/2443/2445/2447 la línea de 570 pasa a 827;
  - C4: 0 filas.

  Si C3 muestra otra cuenta, se para y se revisa con el desarrollador.
- [ ] 3.2 Correr E-A y E-B, y los controles E-K (K1 a K4) sobre el resultado.

  Verificación: K1 da 0 en cada origen y período; K2, ninguna fila de 4104; K3 y K4 cuadran (±0,01). La suma
  de las bajas de 570/548 en test es del orden de la del análisis (NCD 3.317,23 + 220,80; NCP 322,18 + 662,40).
- [ ] 3.3 Volver a correr A, B y K de `tepic-test-01-calcular-ajuste.sql` (ajuste completo con los asientos
  nuevos) y F de `tepic-test-19` en tepic-prod.

  Verificación: por origen, período y cuenta, F + E-A = A recalculado (0 diferencias). Cada período de A
  cierra (`SUMA = 0`).

## 4. Excel (design D5)

- [ ] 4.1 Generar con Python + openpyxl (script en el scratchpad) `docs/explorations/6957-ajuste-asientos-nc-dobles-t7126.xlsx`
  y `docs/explorations/6979-ajuste-asientos-nc-desc-prorrateo-t7126.xlsx`, con las hojas Ajuste mensual,
  Detalle, Controles y Notas, a partir de A y B de 3.3.

  Verificación: el agente relee cada Excel; los totales por período de Detalle coinciden con Ajuste mensual y
  con K de 3.3.
- [ ] 4.2 Generar `docs/explorations/7126-correccion-ajustes-t7013.xlsx` con las hojas NC afectadas (C3),
  Corrección por ajuste (F, E-A y ajuste nuevo, con `COD_ASIENTO` y descripción de cuenta), Centros de costo
  (E-B), Configuración (las 50 filas antes y después, de PRE-1/PRE-2 y POST) y Notas (criterio, alcance, lo que
  queda para la contadora: LOCAL-0136/0138 y artículos sin regla de bonificación).

  Verificación: el agente relee el Excel; Corrección por ajuste suma 0 por origen y período, y ajuste nuevo =
  A de 3.3.

## 5. Documentación y entrega

- [ ] 5.1 Escribir `docs/explorations/tarea-7126-orden-reglas-bonif.md` con:
  - causa (empate de `ORDEN`) y las 7 NC de ejemplo;
  - configuración corregida en test;
  - NC regeneradas y resultado por origen y período (E-A);
  - rutas de los Excel;
  - pendientes de la segunda etapa (prod: `config-17` y corrección de los 19 ajustes y sus pólizas con E-A/E-B);
  - lo que queda para la contadora.

  Sumar una línea en `docs/explorations/7013-asientos-ajuste-nc.md` que apunte a este documento.

  Verificación: el documento existe y sus totales coinciden con E-A.
- [ ] 5.2 Comentar la tarea #7126 con el resumen y las rutas de los Excel (`agregar_comentario_tarea`, con el
  texto mostrado antes al desarrollador).

  Verificación: `listar_comentarios_tarea(7126)` muestra el comentario.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se toca ningún formulario.
- **Verificación manual:** el desarrollador regenera desde la app, en tepic-test, el asiento de una NC de
  bonificación nueva de prueba con ATAU-4438 a largo plazo y comprueba que el descuento va a 827 y no a 570. Se
  confirma con una captura o con la descripción de lo visto.

## Workflow follow-up

- Entregar los Excel a la contadora. Con su ok sobre el mayor, segunda etapa con `jkmate-update` sobre este change
  o en un change nuevo:
  - `config-17` en tepic-prod, repitiendo antes PRE-1/PRE-2 para confirmar que las listas coinciden;
  - corrección de los 19 ajustes T7013 (795969 a 795987) y de sus pólizas con E-A/E-B, como en la T7112
    (respaldo, staging, SP de corrección, controles y rollback).
- Paso 99 del script 18 (`DROP` de `TMP_T7126_*`) cuando la segunda etapa ya no necesite las fotos.
- Archivar con `jkmate-archive` cuando se cierre la segunda etapa, o antes si la segunda etapa va en otro change.
