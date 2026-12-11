# Tasks

## 1. Respaldo

- [x] 1.1 Extraer el fuente vigente de `PROC_ASIG_NROCOMP_PREIMPPREJK3` en DESARROLLO a `db-scripts/EmisionChequera/rollback/01-proc-asig-nrocomp-preimppre-jk3-rollback.sql` (`extract_ddl` de `jk3-*` o `SELECT RDB$PROCEDURE_SOURCE` por `firebird-desarrollo`, como `CREATE OR ALTER` completo con la misma firma). Verificar que `HASH(RDB$PROCEDURE_SOURCE)` sigue siendo 395177399455552830 (relevado el 2026-12-11); si cambió, revisar contra `pendientes/01-...` antes de seguir.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 `db-scripts/EmisionChequera/pendientes/01-proc-asig-nrocomp-preimppre-jk3.sql`: `PROC_ASIG_NROCOMP_PREIMPPREJK3` con el fuente de Zunda más el `UPDATE PRE_VENCIMIENTOS_COMPROBANTES` (design D1, D2). Verificar `RDB$VALID_BLR = 1`, la misma firma (`TRANSACCION`, `COD_TALONARIO`, `FECHA`, sin salidas) y que el fuente contiene `UPDATE PRE_VENCIMIENTOS_COMPROBANTES` antes de `PREIMP_ACTUALIZAR_COMPROBANTES`.

## 3. Testing

- [x] 3.1 Testing con Claude in Chrome contra PLENITEST (telemedicina.jakemate.net:15200): en "Impresion Comprobantes JK3" (`abm/ImpresionComprobantes`, 1111210211), imprimir el precomprobante `COD_PREIMPRESION` 270900 (talonario 53, cliente 5273205), que tiene dos vencimientos en `PRE_VENCIMIENTOS_COMPROBANTES`. Genera un comprobante real en DESARROLLO: pedir el ok del desarrollador antes. Verificar por `firebird-desarrollo`:
  - `VENCIMIENTOS_COMPROBANTES` tiene dos filas para el `NRO_COMPROBANTE` asignado (`ORDEN` 1: 20/12/2026; `ORDEN` 2: 10/01/2027, `RECARGO` 500).
  - `DET_COMPROBANTES` tiene el detalle del comprobante.
  - El cupón impreso (`PROC_DATOS_REPORTE_CUPONJK3`) muestra los vencimientos.

  Registrar qué se ejercitó. Si 270900 ya no está disponible, emitir uno nuevo con vencimientos desde `abm/EmisionChequera` para un cliente que indique el desarrollador.
  - 2026-12-11, con ok del desarrollador: talonario 53, usuario JAKEMATE, se seleccionó 270900 y se presionó "Comenzar Impr." -> "Proceso Finalizado" -> comprobante `L-0001-00000001`. `VENCIMIENTOS_COMPROBANTES`: ORDEN 1 20/12/2026 RECARGO 0 y ORDEN 2 10/01/2027 RECARGO 500. `DET_COMPROBANTES`: 1 fila.
  - Cupón sin verificar: `PROC_DATOS_REPORTE_CUPONJK3` no devuelve filas para este comprobante (lee `COMPROBANTES_EMISION_CUOTAS`, que es el circuito de cupones agrupados). La verificación del cupón de Zunda queda a cargo del desarrollador (dicho el 2026-12-11).
  - Ajenos al change: en DESARROLLO `PREIMP_REGISTRAR_COMPROBANTES` borra el `PRE_COMPROBANTES` al registrar (en la copia de Zunda ese `DELETE` está comentado). Al seleccionar la fila, `PROC_GET_DET_PRE_COMP_X_PREIMP` dio "conversion error from string ..." en la grilla de detalle, sin frenar la impresión.
- [x] 3.2 Escenario sin vencimientos: imprimir (o verificar en la misma tanda de 3.1) un precomprobante sin filas en `PRE_VENCIMIENTOS_COMPROBANTES`. Se numera y se registra sin error.
  - 2026-12-11: cerrada por análisis, con acuerdo del desarrollador. `abm/EmisionChequera` exige vencimientos y `abm/emisiondechequeras` se cuelga al cargar en PLENITEST (ajeno al change). Con 0 filas, el `UPDATE` agregado no hace nada; el resto del SP es el fuente de Zunda.
- [x] 3.3 Testing automatizado (Playwright): `abm/ImpresionComprobantes` ya está en `playwright/formularios.json`; el smoke genérico lo cubre (sin spec nuevo; el change no toca el formulario). Correr `npm test -- -g "ImpresionComprobantes"` en la carpeta real del repo y registrar el resultado, separando los errores de consola ajenos al change.
  - 2026-12-11 (`--project=PLENITEST`): 1 passed (`1111210211-ImpresionComprobantes abre y sus controles responden`), sin fallas.

## Workflow follow-up

- Pase a Zunda: solo `PROC_ASIG_NROCOMP_PREIMPPREJK3` (antes, extraer su versión vigente como rollback). Sin formulario ni webservices.
- Recuperar en Zunda los cupones ya impresos (design D3): hecho por el desarrollador en producción el 2026-12-11, quedó OK. Hasta el pase del SP, repetir el `INSERT` después de cada impresión.
- Antes de subir la migración en `jkmate-archive`: comparar el hash de `PROC_ASIG_NROCOMP_PREIMPPREJK3` en las bases de `firebird-clientes`. La migración pisa cualquier versión propia de un cliente.
- Pendiente con el cliente: el `DESCUENTO` de la grilla de vencimientos no llega a `VENCIMIENTOS_COMPROBANTES` ni al cupón. Consultar si lo usan. Va en el mensaje de cierre, no como mensaje intermedio.
- Fuera de alcance, para otra tarea: las demás `PRE_DET_*` (alícuotas, gastos, descuentos, recargos, det_ali) tampoco se numeran al imprimir.
- Archivar con `jkmate-archive`.
