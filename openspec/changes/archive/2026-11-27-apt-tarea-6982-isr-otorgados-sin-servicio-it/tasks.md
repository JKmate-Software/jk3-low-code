# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Script:** se aplica con el ok explícito del desarrollador sobre el script mostrado, en una
  sola sentencia por `execute-query` con `change: "apt-tarea-6982-isr-otorgados-sin-servicio-it"`.
  Es un cambio de datos en `CONTRATOS`, fuera de la excepción de tepic-prod.
- **Recarga de `TMP_ISR_V2_JK`:** la corre el desarrollador en IBExpert.
- **Plazo:** todo antes del `99-tmp-drop.sql` (≈ 2026-11-28).

## 1. Respaldo y controles previos

- [x] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-6982-isr-otorgados-sin-servicio-it-rollback.sql`
  con un `SELECT COD_CONTRATO, COD_ESTADO_OTORGAMIENTO FROM CONTRATOS WHERE COD_CONTRATO IN (130855, 130856, 132905, 140713)`
  en tepic-prod. El archivo lleva un encabezado de respaldo, los valores leídos y el `UPDATE` inverso
  por contrato. Verificación: 4 filas leídas, todas con `COD_ESTADO_OTORGAMIENTO = 3`; si alguna
  difiere, parar y avisar.
- [x] 1.2 Revisar los triggers de `CONTRATOS` en tepic-prod (`RDB$TRIGGERS`, tipo y fuente).
  Verificación: ningún trigger activo `BEFORE/AFTER UPDATE` (tipos 3 y 4) usa
  `COD_ESTADO_OTORGAMIENTO`, o queda anotado qué hace. Hoy solo `TR_CONTRATOS_2` (tipo 1, before
  insert) lo menciona.
  Resultado (2026-11-27): 4 filas en 3. Sin triggers de usuario de tipo 3 o 4; los `CHECK_*` de
  tipo 4 son de sistema (FK). Solo `TR_CONTRATOS_2` (before insert) usa el campo.

## 2. Corrección de datos

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6982-isr-otorgados-sin-servicio-it.sql`
  (1 sentencia). Verificación: 4 filas afectadas, y un `SELECT` posterior muestra
  `COD_ESTADO_OTORGAMIENTO = 2` en los 4 `COD_CONTRATO`.
  Resultado (2026-11-27): aplicado en tepic-prod (JARDINESTEPIC.FDB), con el ok del desarrollador.
  El `SELECT` posterior da 2 en los 4.
  - Script: `aplicados/20261127-apt-tarea-6982-isr-otorgados-sin-servicio-it.sql`.
  - Respaldo: `rollback/20261127-apt-tarea-6982-isr-otorgados-sin-servicio-it-rollback.sql`.

## 3. Validación

- [x] 3.1 El desarrollador corre en IBExpert `workspace/ISR/carga-v2/10-jk-otorgamiento-al-corte.sql`.
  Verificación: 21.367 filas y sumas de importes iguales al control del `09`, igual que en la task
  3.1 de `apt-tarea-6937-isr-otorgamiento-al-corte`.
  Resultado (2026-11-27): 21.367 filas, sumas iguales al `09` y 0 filas con importe distinto.
  Hay que correr solo desde el `MERGE`: los `ALTER TABLE ... ADD` del principio fallan porque esas
  columnas ya existen desde el 25/11. Con el script completo, el primer intento no actualizó nada.
- [x] 3.2 Comparar por MCP `TMP_ISR_V2_JK.ESTATUS_OTORG_CORTE` contra `TMP_ISR_V2_EXCEL`, con el
  mismo cruce de la task 3.2 del 6937. Verificación:
  - **40 diferencias**: 9 de la situación C, 17 con servicio en enero de 2026, 10 del caso 6 y 4
    del caso 7 (MA6637, MA6970, MA9796 y MA9884);
  - los 4 renglones de CEN6084, CEN6364 y CEN7134 coinciden con Intelisis ("No Otorgado");
  - ningún renglón que antes coincidía pasa a diferir.
  Resultado (2026-11-27):
  - 40 diferencias, que son exactamente las 44 anteriores menos 130855, 130856, 132905 y 140713;
  - los 4 renglones CEN coinciden con el Excel;
  - 0 valores con CR/LF.

## 4. Documentación

- [x] 4.1 Actualizar `docs/explorations/isr-intelsis-v2-saldo-devol-canc-otorgamiento.md` (sección
  4) y `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` (caso 7 y
  resumen). Hay que registrar:
  - la respuesta de IT del 2026-11-26;
  - los 3 contratos corregidos (4 renglones);
  - que las diferencias restantes quedan aceptadas como están en JakeMate.

  Verificación: los dos documentos muestran el total nuevo de la 3.2 y el caso 7 como cerrado.
  Resultado (2026-11-27):
  - `saldo-devol-canc-otorgamiento.md`: nota en el resumen y sección 4.2 nueva, con la matriz y los
    40 renglones por grupo;
  - `diferencias-por-caso-contabilidad.md`: caso 7 CERRADO, con el resultado por renglón, y un
    resumen final con 40 diferencias.
- [x] 4.2 Regenerar `docs/explorations/isr-intelsis-v2-otorgamiento-44-diferencias.csv` / `.xlsx`
  con una columna "Respuesta IT": "Corregido en JakeMate" para los 4 renglones y "Aceptado como
  JakeMate" para el resto. Verificación: 44 renglones y la columna nueva sin vacíos.
  Resultado (2026-11-27): 44 renglones, 4 corregidos y 40 aceptados, sin vacíos. El `.xlsx` se
  rearmó desde el CSV con separador `;`: en la versión anterior, "Que_revisar" estaba partido en
  dos columnas por las comas del texto.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`; la verificación son las consultas de los
  grupos 2 y 3.
- [x] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024, y busca CEN6084, CEN6364 y CEN7134. Verificación, que confirma el desarrollador
  con captura o descripción: el estatus de otorgamiento de los 4 renglones es "No Otorgado".
  Resultado (2026-11-27): el desarrollador confirmó en el panel que los 4 renglones salen "No
  Otorgado".

## Workflow follow-up

- Archivar con `jkmate-archive`. No hay DDL para subir al repositorio de migraciones (es un cambio
  de datos).
