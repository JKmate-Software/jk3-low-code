# Tasks

Bases: tepic-test y tepic-prod, por `firebird-clientes` con `base` explícito. Cada sentencia que escribe va
con `change: "apt-tarea-7112-iva-bonif-cremacion-ajustes"`; los `SELECT` no. Scripts en
`db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`. En prod, un ok explícito por grupo de sentencias.

## 1. Configuración en tepic-test (design D6)

- [ ] 1.1 Con ok, correr `config-12-reglas-iva-bonif.sql` en tepic-test: PRE, UPDATE 1, UPDATE 2, POST.

  Verificación:
  - PRE: 4 filas con 4496 (regla 28) y 4526 (regla 32);
  - cada UPDATE afecta exactamente 2 filas (si no, se para);
  - POST: las 4 filas con 4188 / 4178 y `QUEDAN_IVA_EN_543_573 = 0`.

## 2. Cálculo de la corrección en tepic-test (design D1)

- [ ] 2.1 Correr A-NCD, A-NCP, B-NCD y B-NCP de `tepic-test-11-calcular-correccion.sql`.

  Verificación:
  - A: 38 filas (NCD 16, NCP 22) que coinciden con la tabla del análisis
    (`docs/explorations/tarea-7112-asientos-nc-cuentas-iva.md`); totales NCD 575,13 / 76,81 y NCP
    2.565,18 / 330,98;
  - B: por origen, período y cuenta, la suma de `NETO_CC` es igual al `X` de A.
- [ ] 2.2 Completar `tepic-prod-14-correccion-datos.sql` con los `INSERT` reales (76 de cuenta y los de CC),
  siguiendo su encabezado, y anotar en el encabezado las sumas de control por origen (N, SUMA, SUMA_ABS, CHK
  de PRE-2) calculadas del resultado del script 11.

  Verificación: el archivo no tiene marcadores `<...>`; las sumas anotadas cuadran con 2.1 y la suma de
  `DIF` por origen y período es 0.

## 3. Estructura y respaldo en tepic-prod (design D3, D5)

- [ ] 3.1 Con ok, correr `tepic-prod-13-correccion-estructura.sql` pasos 1 a 4 (tablas, respaldo,
  excepción, SP), en orden, una sentencia por llamada, parando al primer error.

  Verificación:
  - respaldo: CAB 19 (todas con movimiento y comprobante), DET_ASI 596, IMP_ASI 1.165, DET_MOV 596,
    IMP_MOV 1.165;
  - `RDB$PROCEDURES` muestra `TMP_T7112_CORREGIR_AJUSTE` con `RDB$VALID_BLR = 1`.
- [ ] 3.2 Anotar en `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`
  (Confirmados) los objetos `TMP_T7112_*` y `TMP_EX_T7112_CONTROL`, en el orden del paso 99 del script 13
  (SP antes que la excepción y que las tablas). Condición para borrarlos: change archivado.

  Verificación: las filas están en el archivo, en ese orden.

## 4. Staging y controles previos en tepic-prod

- [ ] 4.1 Con ok, correr `tepic-prod-14-correccion-datos.sql`.

  Verificación: `TMP_T7112_CORR_CUENTA` con 76 filas; `TMP_T7112_CORR_CC` con la cantidad de filas de B.
- [ ] 4.2 Correr PRE-1, PRE-2 y PRE-3 de `tepic-prod-15-correccion-controles.sql`.

  Verificación:
  - PRE-1: 19 filas; líneas, imputaciones y total actuales iguales a la traza y al respaldo;
    `TOTAL_MOV = NETO_COMP = TOTAL`; `CORREGIDO_EN` NULL;
  - PRE-2: `SUMA = 0` y N, SUMA_ABS y CHK iguales a los anotados en 2.2;
  - PRE-3: 0 filas.

  Si algo difiere (la contadora editó un ajuste o una póliza, o el staging no cuadra), se para y se decide
  con el desarrollador.

## 5. Corrección de los 19 ajustes en tepic-prod (design D3, D4)

- [ ] 5.1 Pedir un ok para las 19 llamadas. Ejecutar `SELECT * FROM TMP_T7112_CORREGIR_AJUSTE(<COD_ASIENTO>)`
  de 795969 a 795987, en orden, una por llamada con `change`, parando al primer error.

  Verificación: cada llamada devuelve su `NRO_COMPROBANTE`; `TOTAL` igual a `TOTAL_ANTES` o menor (D4);
  `N_LINEAS`/`N_IMPUT` coherentes con las líneas que se borraron o agregaron (resultado esperado del análisis).
- [ ] 5.2 Correr POST-1 a POST-4 de `tepic-prod-15`.

  Verificación:
  - POST-1 y POST-2: 0 filas;
  - POST-3: 19 filas con `CORREGIDO_EN`; `DEBE = HABER = T.TOTAL = TOTAL_MOV = NETO_COMP = IMPORTE_DET`;
  - POST-4: no quedan líneas de 543/573 en los ajustes NCD 2026-02 y 05 a 08 ni en NCP 02 a 11; NCD 03
    queda con 543 −33,66 y 573 −9,16; NCD 04 con 543 −30,46 y 573 −9,16; NCD 01 con 543 −25,34 y 573
    −2,04; NCP 01 con 543 −91,84 y 573 −15,40; NCD 08 tiene línea 4188 al debe por 66,99.

  Si falla un control, se revierte con `tepic-prod-16-correccion-rollback.sql` (con ok) y se decide con el
  desarrollador.

## 6. Configuración en tepic-prod (design D6)

- [ ] 6.1 Con ok, correr `config-12-reglas-iva-bonif.sql` en tepic-prod: PRE, UPDATE 1, UPDATE 2, POST.

  Verificación: igual que 1.1.

## 7. Documentación

- [ ] 7.1 Agregar a `docs/explorations/7013-asientos-ajuste-nc.md` una sección "Corrección T7112" con: la
  causa (reglas 28 y 32 de SERV-0005/SERV-0031), una tabla por asiento con total antes y después (POST-3),
  la aclaración de que los Excel y la sección "Asientos cargados" tienen los importes previos, y cómo revertir
  (`tepic-prod-16`, inverso de `config-12`).

  Verificación: la sección existe y su tabla coincide con POST-3.
- [ ] 7.2 Actualizar "Alcance acordado" de `docs/explorations/tarea-7112-asientos-nc-cuentas-iva.md` con lo
  aplicado y lo que quedó afuera (NC de diciembre, otras reglas de IVA dudosas).

  Verificación: la sección refleja el estado final.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se toca ningún formulario.
- **Verificación manual:** el desarrollador abre "Ver Movimientos de Fondos" en tepic-prod, talonario 10707,
  y comprueba en la póliza del ajuste NCD 2026-03 que 543 quedó al haber por 33,66 con sus centros de costo y
  que el IVA está en 235. Se confirma con una captura.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando 7.1 y 7.2 estén entregadas.
- La limpieza de los objetos `TMP_T7112_*` la hace `apt-limpieza-fin-excepcion-tepic-prod`.
- Las NC de bonificación de diciembre con el error (10 asientos) y las otras reglas de IVA dudosas se deciden
  aparte.
