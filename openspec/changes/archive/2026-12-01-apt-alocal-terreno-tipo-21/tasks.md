# Tasks

Bases y scripts:

- **Bases** (`firebird-clientes`): `base: "tepic-test"` para la prueba y `base: "tepic-prod"` para la
  corrección.
- **Scripts:** en `db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/`. Son bases de cliente y quedan fuera del
  flujo `pendientes/` → `aplicados/`:
  - [tepic-prod-01-universo.sql](../../../db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/tepic-prod-01-universo.sql)
    (lectura);
  - [tepic-prod-02-correccion.sql](../../../db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/tepic-prod-02-correccion.sql)
    (escritura, atómica);
  - [tepic-prod-03-controles.sql](../../../db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/tepic-prod-03-controles.sql)
    (lectura);
  - [tepic-prod-04-rollback.sql](../../../db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/tepic-prod-04-rollback.sql)
    (solo si hay que revertir; se completa en 3.2).
- **Ejecución (design D6):**
  - script 02 y, si hace falta, el 04: un ok explícito del desarrollador por base, con el parámetro
    `change` = `apt-alocal-terreno-tipo-21`;
  - lecturas: sin `change`;
  - si `validateSql` rechaza el bloque, lo corre el desarrollador a mano y confirma. No se reescribe.
- **Prod fuera de la excepción vigente:** esta corrección no está entre lo que cubre la excepción DIOT de
  tepic-prod. La escritura lleva su ok puntual.

## 1. Prueba en tepic-test

- [x] 1.1 Correr U1 y PRE-1 y PRE-2 de `tepic-prod-01` en tepic-test. Guardar U1 como
  `docs/explorations/apt-alocal-terreno-tipo-21-universo-test.csv`.

  Verificación: PRE-1 con `CON_CP = 0`, `SIN_DATOS_MIG = 0` y `CONTRATOS = DISTINTOS`, y PRE-2 con 1 fila.
  Se informa la cantidad por tipo. Si es distinta de la de prod (220 + 6), se informa y se sigue con la de
  esta base. Si el universo es 0, se informa y se pasa a 2.1 sin correr 1.2.
- [x] 1.2 Con ok, correr `tepic-prod-02` en tepic-test con `params = [<filas de U1>]` y `change`.

  Verificación: `N_UNIVERSO = N_UPD = N_INS = <filas de U1>`. Si devuelve `-1`, el universo cambió: se
  repite 1.1.
- [x] 1.3 Correr POST-1, POST-2 y POST-3 de `tepic-prod-03` en tepic-test.

  Verificación:
  - POST-1: 0 filas;
  - POST-2: `SIN_CP`, `PARCELA_DISTINTA`, `IMPORTE_DISTINTO` y `CUOTAS_DISTINTAS` en 0;
  - POST-3: 99959 es tipo 21 con parcela 1176270 (JAZMIN-A-15), importe 15.088,96 y 209 cuotas, si la
    propuesta existe en la copia.

## 2. Aviso previo

- [x] 2.1 Avisarle a contabilidad que 226 contratos (con los números de prod de 3.1) pasan de servicio
  (tipo 18/19) a terreno (tipo 21), y que eso cambia su clasificación en `PROC_COBROS_ACT` y en el cruce
  ISR. Anotar en esta task quién lo recibió y la fecha.

  Aviso: 2026-12-01, lo dio el desarrollador a contabilidad (sin nombre del receptor) y contabilidad dio el ok.

  Verificación: el desarrollador confirma el aviso, o dice explícitamente que no hace falta.

## 3. Corrección en tepic-prod

- [x] 3.1 Correr U1 y PRE-1 y PRE-2 de `tepic-prod-01` en tepic-prod, justo antes de corregir. Guardar U1
  como `docs/explorations/apt-alocal-terreno-tipo-21-universo.csv`.

  Verificación: PRE-1 con `CON_CP = 0`, `SIN_DATOS_MIG = 0` y `CONTRATOS = DISTINTOS`. Las filas de U1 son
  las del CSV. Si no da 220 de tipo 18 y 6 de tipo 19, se informa la diferencia y se sigue solo con el ok
  del desarrollador sobre el número nuevo.
- [x] 3.2 Completar los marcadores de `tepic-prod-04-rollback.sql` con los `COD_CONTRATO` del CSV de 3.1:
  R1 con todos, R2 con los de tipo 18 y R3 con los de tipo 19.

  Verificación:
  - no queda ningún `<...>` en el archivo;
  - R1 tiene tantos códigos como filas el CSV;
  - R2 + R3 suman lo mismo que R1.
- [x] 3.3 Con ok, correr `tepic-prod-02` en tepic-prod con `params = [<filas de U1 de 3.1>]` y `change`.

  Verificación: `N_UNIVERSO = N_UPD = N_INS = <filas de U1>`. Si devuelve `-1`, se repite desde 3.1.
- [x] 3.4 Correr POST-1, POST-2 y POST-3 de `tepic-prod-03` en tepic-prod.

  Verificación:
  - POST-1: 0 filas;
  - POST-2: `CONTRATOS` igual a las filas de U1 y el resto de las columnas en 0;
  - POST-3: 99959 es tipo 21 con JAZMIN-A-15, 15.088,96 y 209 cuotas, y 99960 sigue tipo 19 sin parcela.

## 4. Cierre

- [x] 4.1 Dejar en `docs/explorations/apt-alocal-terreno-tipo-21.md`:
  - causa, universo y regla aplicada (design D3);
  - resultado de 1.x y 3.x, con las cantidades;
  - cómo revertir (script 04);
  - el aviso a contabilidad;
  - lo que quedó fuera de alcance: 60 propuestas solo con `ALOCAL-0001`, `ALOCAL-0002` sobre parcelas en
    otros estados, y el estado 44 de las parcelas.

  Verificación: el archivo existe y sus cantidades coinciden con 3.1 y 3.4.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se toca ningún formulario, y el smoke genérico no
  valida datos de contratos.
- **Verificación manual:** el desarrollador abre en tepic-prod la consulta del contrato 99959 (propuesta
  74176) y comprueba que muestra la parcela JAZMIN-A-15 y el tipo TERRENOS Y NICHOS. Se confirma con
  captura o con una descripción de lo visto.
  Confirmada por el desarrollador el 2026-12-01: los datos se ven bien en producción.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando 4.1 esté entregado y la verificación manual confirmada. No hay DDL en
  DESARROLLO, así que no hay migración para subir.
