## 1. Preparación (omsa-test)

- [ ] 1.1 Extraer el estado actual de `ORIGEN_APLI_DETAL` de omsa-test a
  `db-scripts/cubos_paneles/rollback/omsa-75684-01-origen-apli-detal-rollback.sql`: cabecera y
  cuerpo completos (`RDB$PROCEDURE_SOURCE` y parámetros por `firebird-clientes`, `base: "omsa-test"`,
  solo `SELECT`), con `TIPO_COMPROBANTE VARCHAR(40)` y el literal de "Reversión de fondos" escrito
  como `STARTING WITH 'Reversi'` (ver design, decisión 2). Verificación: el archivo existe y su
  cuerpo coincide con el fuente, salvo esa línea.
- [ ] 1.2 Comparar el cuerpo de
  `db-scripts/cubos_paneles/otras-bases/omsa-75684-01-origen-apli-detal-ampliar-tipo-comprobante.sql`
  con el fuente de omsa-test (diff sin espacios ni CR). Verificación: solo cambian la salida
  `TIPO_COMPROBANTE` (40 → 100), la condición de "Reversión de fondos" y el comentario del
  #75684.
- [ ] 1.3 Correr en omsa-test los controles previos de los tres scripts (solo `SELECT`, por
  `firebird-clientes`). Verificación:
  - 01: largo 7.397 y hash `2632661296656754676`; salida en 40; un solo tipo que empieza con
    "Reversi".
  - 02: ninguno de los 3 SPs existe.
  - 03: no hay panel con ese nombre; `GEN_PANELES >= MAX(COD_PANEL)`.

## 2. Aplicación en omsa-test (a mano)

- [ ] 2.1 El desarrollador corre a mano en omsa-test (IBExpert/isql), en orden:
  - `db-scripts/cubos_paneles/otras-bases/omsa-75684-01-origen-apli-detal-ampliar-tipo-comprobante.sql`
  - `db-scripts/cubos_paneles/otras-bases/omsa-75684-02-proc-list-origen-apli-det-plan.sql`
  - `db-scripts/cubos_paneles/otras-bases/omsa-75684-03-panel-origen-aplicacion-grupo-plan.sql`

  Cada uno con sus controles previos y posteriores, y `COMMIT` solo si dan lo esperado. Verificación:
  - 01: salida en 100 y el SP corre con un mes.
  - 02: el control 2.a devuelve 0 filas.
  - 03: PARAMS 2, INDICADORES 2, DIMS 25, FILAS 10, COLUMNAS 0, BARRA 15, `COD_PANEL = GEN_PANELES`.
- [ ] 2.2 Releer en omsa-test (por `firebird-clientes`, solo `SELECT`) los SPs creados y el panel
  por `NOMBRE`, y anotar el `COD_PANEL`. Verificación: coinciden con los scripts.

## 3. Verificación de datos en omsa-test (octubre 2026)

- [ ] 3.1 Totales: `PROC_LIST_ORIGEN_APLI_DET_PLAN` contra `ORIGEN_APLI_DETAL`, por cuenta y tipo de
  resultado (control 2.a del script 02). Verificación: 0 diferencias.
- [ ] 3.2 Grupos de recibos directos: para un recibo de un carnet de 1 a 10.000, uno de 10.001 a
  13.418 y el carnet 13.459, la fila de ingreso lleva `OMSA / BASICO`, `COMUNIDAD` y `COMUNIDAD`.
  Una "TRANSFERENCIA FONDOS" lleva `OTROS INGRESOS` y un pago a proveedor, `NO APLICA`.
  Verificación: resultados anotados.
- [ ] 3.3 CBU: los recaudos 4494 (por REF), 5249 (por REF) y 5570 (sin REF) se reparten en grupos
  que suman 4.800.000, 1.820.200 y 3.205.400. Verificación: sumas anotadas. Cruce: los grupos del
  recaudo coinciden con los de sus recibos (`PRV_GET_CUOTAS_GRUPO_MOV` por recibo).
- [ ] 3.4 Totales por grupo del mes (control 2.b). Verificación: la suma de los tres grupos es igual al
  total de INGRESO; `OTROS INGRESOS` contiene las "Transferencia de fondos" y lo que no es cobro de
  cuotas.
- [ ] 3.5 Medir el tiempo de `PROC_LIST_ORIGEN_APLI_DET_PLAN` con un mes y con un año. Verificación:
  tiempos anotados; si con un año pasa de un minuto, queda para el mensaje de cierre al cliente
  (rangos más cortos).

## 4. Verificación en el visor de omsa-test

- [ ] 4.1 Verificar que el visor "Cubos Paneles" de omsa-test (proceso 100841153) tiene la corrección
  de la primera ejecución (`rg-cubos-paneles-indicadores-primera-ejecucion`): su `FORM_SCRIPTS` igual
  al de DESARROLLO. Verificación: igual, o el desarrollador lo actualiza desde la central antes de
  seguir.
- [ ] 4.2 Abrir el panel en el visor de omsa-test con octubre 2026. Verificación:
  - Pide Fecha desde y Fecha hasta.
  - Agrupa Tipo Resultado › Grupo de plan › Cuenta › …, con DEBE y HABER sumados.
  - Debajo de INGRESO están `OMSA / BASICO`, `COMUNIDAD` y `OTROS INGRESOS` con los totales de 3.4.
  - Permite exportar.

## 5. Producción de OMSA

- [ ] 5.1 Antes de aplicar, el desarrollador corre en producción los controles previos de los tres
  scripts y extrae el rollback de `ORIGEN_APLI_DETAL` de producción (si el hash coincide, sirve el de
  1.1). Verificación: los controles dan lo mismo que en 1.3; si el hash del 01 difiere, no se aplica y
  se regenera el script desde producción.
- [ ] 5.2 El desarrollador aplica los scripts 01, 02 y 03 a mano en producción, con los mismos
  controles que en 2.1. Verificación: `COMMIT` hecho con los controles correctos y `COD_PANEL`
  anotado.
- [ ] 5.3 Abrir el panel en el visor de producción con noviembre 2026. Verificación: la cuenta
  "RECAUDO CREDICOOP CBU" (6.346.900) queda repartida entre grupos; los totales por cuenta coinciden
  con `ORIGEN_APLI_DETAL` (control 2.a con noviembre); los grupos de cobro de cuotas suman alrededor
  de 62,4 M (56,0 M de recibos en fondos + 6,3 M de CBU).

## Testing automatizado (Playwright)

No aplica. El change no toca ningún formulario de DESARROLLO: crea SPs y datos de configuración en la
base de OMSA, y el visor "Cubos Paneles" no cambia. No hay entrada nueva en
`playwright/formularios.json` ni spec que escribir.

## Verificación manual

Las tareas 4.2, 5.2 y 5.3 se verifican a mano: el resultado está en la base del cliente (estado
externo). Cada una exige la confirmación del desarrollador, de preferencia con captura del visor.
