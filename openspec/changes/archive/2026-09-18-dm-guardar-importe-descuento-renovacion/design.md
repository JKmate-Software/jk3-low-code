## Context

Ver `proposal.md` - Why. `PROC_RENOVAR_CONFIG_USU` ya lee `:IMPORTE` desde
`CONFIG_CUOTAS_PERIODICAS` (lo usa hoy para el INSERT en `CONFIG_CUOTA_PER_RENOVA`). El cálculo de
descuento que hay que replicar hoy solo vive en JS (`ActualizarRegistroSolicitud()`,
`eventos/111161007-FORM_SCRIPTS.js`), que itera `FuncionesGrillas.data("GRID_CUOTAS").filas` — esa
grilla se carga desde `PROC_DESC_FIJOS_X_CONFIG`, que lee la tabla real
`DESCUENTOS_FIJOS_CUOTAS_PERIOD` (`COD_CONFIGURACION`, `ORDEN`, `COD_CAT_DESCUENTO`, `DESCUENTO`,
`TIPO_DESCUENTO`, `CONCEPTO`, `DESDE_FECHA`, `HASTA_FECHA`).

## Goals / Non-Goals

**Goals:**
- Persistir `IMPORTE_DESCUENTO` en `CONFIG_CUOTA_PER_RENOVA` calculado enteramente en SQL, sin
  depender de ningún valor de UI.
- Que el cálculo sea equivalente al que ya hace el JS (mismo criterio Porcentaje/Fijo).

**Non-Goals:**
- No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_RENOVAR_CONFIG_USU` (ver
  proposal.md - No-goals).
- No se recalcula `nuevoImporte` vía `JKMT_EVAL_CONFIG` dentro del procedure (ver Decisión abajo).
- No se filtra por `DESDE_FECHA`/`HASTA_FECHA` de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` — el JS actual
  tampoco filtra por esas fechas al sumar `GRID_CUOTAS` (suma todas las filas cargadas), así que
  replicar "la misma lógica" significa no filtrar tampoco en SQL.

## Decisions

**Base del cálculo porcentual: `CONFIG_CUOTAS_PERIODICAS.IMPORTE`, no un `nuevoImporte`
recalculado.**

El JS usa `nuevoImporte`, resultado de `JKMT_EVAL_CONFIG` (invocado solo cuando el usuario aprieta
"Actualizar", vía `ActualizarRegistroSolicitud()`). `BTNRENOVACION_CLICK.js` no depende de haber
pasado por "Actualizar" antes — solo valida `txtCodConfiguracion` e invoca
`PROC_RENOVAR_CONFIG_USU`. Reproducir exactamente `JKMT_EVAL_CONFIG` dentro del procedure de
renovación implicaría repetir un procedure pesado (validaciones/expresiones de
`TEMP_VARIABLES_SERV_SOC_CC`) en cada renovación, con datos que ya usa el procedure existente
disponibles a mano.

Se confirmó con el desarrollador (ver proposal.md): usar directamente `:IMPORTE`, la misma
variable que el procedure ya trae de `CONFIG_CUOTAS_PERIODICAS` para el INSERT existente en
`CONFIG_CUOTA_PER_RENOVA.IMPORTE`. Trade-off aceptado: si `CONFIG_CUOTAS_PERIODICAS.IMPORTE`
quedó desactualizado (el usuario no apretó "Actualizar" antes de renovar), el
`IMPORTE_DESCUENTO` calculado usa ese importe posiblemente viejo — igual que el resto del
procedure ya hace hoy con el `IMPORTE` que persiste sin recalcularlo.

**Cálculo con un único `SELECT SUM(...)`, no un cursor/`FOR SELECT`.**

A diferencia del `FOR SELECT ... DO` que usa `JKMT_EVAL_CONFIG` para lógica más compleja (por fila,
expresiones), acá alcanza con una sola consulta agregada:

```sql
SELECT SUM(
  CASE WHEN D.TIPO_DESCUENTO = 'Porcentaje'
       THEN :IMPORTE * (D.DESCUENTO / 100)
       ELSE D.DESCUENTO
  END
)
FROM DESCUENTOS_FIJOS_CUOTAS_PERIOD D
WHERE D.COD_CONFIGURACION = :COD_CONFIGURACION
INTO :IMPORTE_DESCUENTO;

IF (:IMPORTE_DESCUENTO IS NULL) THEN
  IMPORTE_DESCUENTO = 0;
```

Preferido sobre un cursor por ser una operación set-based (convención del repo,
`firebird-conventions`), y porque no hay lógica condicional por fila más allá del propio `CASE`.

**Tipo/nullability de la columna nueva: `NUMERIC(18,2) DEFAULT 0 NOT NULL`.**

Consistente con la columna hermana `IMPORTE` (mismo tipo, misma tabla). `DEFAULT 0` para que el
`ALTER TABLE` no falle sobre filas históricas existentes, y `NOT NULL` porque el cálculo siempre
produce un valor (0 cuando no hay descuentos, ver spec — escenario "sin descuentos fijos").

## Risks / Trade-offs

- **[Riesgo] `CONFIG_CUOTAS_PERIODICAS.IMPORTE` desactualizado al momento de renovar** →
  Mitigación: ninguna en este change (decisión aceptada explícitamente, ver Decisión arriba); si
  se vuelve un problema real en producción, es una mejora a evaluar aparte (recalcular importe
  antes de renovar), no parte de este change.
- **[Riesgo] `ALTER TABLE` sobre `CONFIG_CUOTA_PER_RENOVA`, tabla con FK desde/hacia
  `CONFIG_CUOTAS_PERIODICAS` y `USUARIOS`** → Mitigación: agregar columna nueva con `DEFAULT`, sin
  tocar ninguna constraint existente — operación no destructiva, no requiere backfill manual.

## Migration Plan

1. Escribir el script DDL (`ALTER TABLE` + `CREATE OR ALTER PROCEDURE`) en
   `db-scripts/generacion_servicios_sociales/pendientes/`.
2. Mostrárselo al desarrollador y esperar confirmación explícita antes de ejecutarlo (regla del
   repo).
3. Ejecutar (si el agente puede, vía `query_database`) o pedir ejecución manual; mover a
   `aplicados/` con prefijo de fecha recién después de confirmada la aplicación.
4. Sin rollback automático: revertir implicaría un `ALTER TABLE DROP IMPORTE_DESCUENTO` +
   `CREATE OR ALTER PROCEDURE` con el cuerpo anterior — no se automatiza en este change, ya que no
   hay indicio de necesitarlo (columna nueva no rompe nada existente).
