# Tasks

Base: tepic-prod, por `firebird-clientes` con `base: "tepic-prod"`. Cada sentencia que escribe va con
`change: "apt-polizas-ajuste-nc-t7013"`. Scripts en `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`.

## 1. Estructura (tepic-prod)

- [x] 1.1 Con ok, correr `tepic-prod-07-polizas-estructura.sql` (crea `TMP_T7013_CREAR_POLIZA`). Anotar en
  `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md` (Confirmados):
  - `TMP_T7013_CREAR_POLIZA`, **antes** de `TMP_EX_T7013_CONTROL`, porque depende de ella;
  - condición para borrarlo: change archivado;
  - sentencia: paso 99 del script 07.

  Verificación:
  - `RDB$PROCEDURES` muestra `TMP_T7013_CREAR_POLIZA` con `RDB$VALID_BLR = 1`;
  - la fila está en `objetos-a-borrar.md`, en ese orden.

## 2. Controles previos (tepic-prod)

- [x] 2.1 Correr PRE-1 a PRE-4 de `tepic-prod-08-polizas-controles.sql`.

  Verificación:
  - PRE-1: 19 filas, con líneas, imputaciones y total iguales a la traza;
  - PRE-2 y PRE-3: 0 filas;
  - PRE-4: `GENERADOR = MAX_NUMERO`.

  Si PRE-1 difiere (la contadora editó un asiento) o PRE-4 no coincide, se para y se decide con el
  desarrollador.

## 3. Carga de las pólizas (tepic-prod)

- [x] 3.1 Pedir un ok para las 19 y confirmar `P_COD_USUARIO_CREO` (por defecto 1530, CAJA TESORERIA;
  design, Open Questions). Ejecutar `SELECT * FROM TMP_T7013_CREAR_POLIZA(<COD_ASIENTO>, <usuario>)`:
  - de 795969 a 795987, en orden;
  - una llamada por asiento, con `change`;
  - se para al primer error.

  Verificación: cada llamada devuelve `NRO_COMPROBANTE` correlativo, `TOTAL` igual al de la traza, y
  `N_LINEAS` y `N_IMPUT` iguales a los de PRE-1.
- [x] 3.2 Correr POST-1, POST-2 y POST-3 de `tepic-prod-08`.

  Verificación:
  - POST-1: 19 filas sin NULL, con totales y fechas iguales al asiento;
  - POST-2: 0 filas;
  - POST-3: `GENERADOR = MAX_NUMERO` y `REPETIDOS = 0`.

  Se informan los números de póliza que hayan quedado intercalados con otras pólizas.

## 4. Cierre

- [x] 4.1 Agregar a `docs/explorations/7013-asientos-ajuste-nc.md` una sección "Pólizas" con:
  - la tabla de las 19 (asiento, `NRO_COMPROBANTE`, `COD_MOVIMIENTO_FONDO`, fecha y total);
  - el resultado de los controles;
  - cómo revertir (`tepic-prod-09`);
  - la advertencia: no anular ni editar estas pólizas desde la app; si cambia un asiento, se revierte su
    póliza y se vuelve a crear (design, Risks).

  Verificación: la sección existe y su tabla coincide con POST-1.

## 5. Fecha 30/11/2026 (design D6)

- [x] 5.1 Con ok, correr las 3 sentencias de `tepic-prod-10-fecha-30-11.sql`, en orden, con `change`. Si
  falla una sentencia, se para. El rollback es `tepic-prod-10-fecha-30-11-rollback.sql`.

  Verificación:
  - los 19 asientos de la traza, sus 19 comprobantes (`FECHA` y `FECHA_CONTABLE`) y sus 19 movimientos
    tienen fecha 2026-11-30;
  - `TEPIC_AJUSTES_NC_T7013.FECHA` no cambió;
  - el documento de cierre (sección "Pólizas") se actualiza con la fecha nueva.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se toca ningún formulario.
- **Verificación manual:** el desarrollador abre "Ver Movimientos de Fondos" en tepic-prod, filtra el
  talonario 10707 en enero de 2026 y comprueba lo siguiente.
  - Aparece la póliza de `AJUSTE T7013 NC DOBLES 2026-01`, con total 60.161,00, sus cuentas y sus centros
    de costo.
  - Su asiento contable es el 484011.

  Se confirma con una captura.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando 4.1 esté entregado.
- La limpieza de `TMP_T7013_CREAR_POLIZA` la hace `apt-limpieza-fin-excepcion-tepic-prod`.
