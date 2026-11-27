# Design

## Context

Ver proposal.md, "Why". Con el cambio o (`apt-tarea-6937-isr-otorgamiento-al-corte`),
`PROC_CONSULTA_ISR_TEPIC` informa el estatus de otorgamiento al corte con esta regla, en este orden:

1. Un cancelado con baja hasta `FECHA_HASTA` se informa como "Otorgado".
2. Si el primer servicio es posterior a `FECHA_HASTA`, se informa como "No Otorgado".
3. Si no, se informa la descripción de `ESTADOS_OTORGAMIENTOS` según
   `CONTRATOS.COD_ESTADO_OTORGAMIENTO`.

Los 4 `COD_CONTRATO` (3 contratos) no están cancelados y no tienen servicios. Por eso caen en la regla 3 y el reporte
muestra su estado actual, 3 (Otorgado). Estado en tepic-prod, consultado el 2026-11-26:

- `COD_ESTADO_OTORGAMIENTO = 3` en `COD_CONTRATO` 130855, 130856, 132905 y 140713.
- Valores de `ESTADOS_OTORGAMIENTOS`: 1 Cancelado, 2 No Otorgado, 3 Otorgado, 4 Parcialmente
  Otorgado y 6 Sin Afectar.

## Goals / Non-Goals

**Goals:**
- Que CEN6084, CEN6364 y CEN7134 queden "No Otorgado" en el sistema, y por lo tanto en el reporte ISR, como
  pidió IT.

**Non-Goals:**
- Tocar los otros 4 contratos del caso 7 (MA6637, MA6970, MA9796 y MA9884): IT confirmó que están
  bien como "Otorgado".
- Agregar una regla general en el SP.

## Decisions

1. **Corregir el dato en `CONTRATOS`, no el SP.**
   - Alternativa descartada: una regla "sin servicio hasta el corte = No Otorgado". Ya se descartó
     en el design del 6937 porque rompe 83 contratos otorgados sin servicio que coinciden con
     Intelisis. Además, IT confirmó que la mitad del caso 7 está bien como "Otorgado".
   - Alternativa descartada: una excepción por número de contrato dentro del SP. Esconde el dato
     erróneo y lo deja mal en el resto del sistema.

2. **Un solo `UPDATE` por PK, con un control de estado previo.** La condición
   `AND COD_ESTADO_OTORGAMIENTO = 3` hace que, si alguien cambió el estado entre el respaldo y la
   aplicación, la sentencia afecte menos de 4 filas y se note.

3. **Rollback con los valores leídos en el momento**, no con los de este design: la task 1.1 los
   vuelve a leer de tepic-prod y arma el `UPDATE` inverso.

4. **Validación: volver a correr `workspace/ISR/carga-v2/10-jk-otorgamiento-al-corte.sql`** (lo corre
   el desarrollador en IBExpert, ≈ 1 minuto) y repetir por MCP la comparación de la task 3.2 del
   6937.
   - Alternativa descartada: actualizar a mano los 4 renglones de `TMP_ISR_V2_JK`. No prueba que el
     SP lea bien el dato nuevo.

## Risks / Trade-offs

- **[Riesgo] Cambio de datos en producción fuera de la excepción de tepic-prod.**
  → Mitigación: 4 filas por PK, respaldo previo y ok explícito del desarrollador sobre el script
  (`jkmate-apply`).
- **[Riesgo] Otro proceso lee `COD_ESTADO_OTORGAMIENTO`** (formularios de contratos, uso de
  servicios).
  → Mitigación: el valor nuevo es el que corresponde a contratos sin servicio. Si más adelante se
  carga un servicio, el circuito normal actualiza el estado.
- **[Riesgo] Las tablas de validación se borran con `99-tmp-drop.sql` (≈ 2026-11-28).**
  → Mitigación: aplicar y validar antes. Si ya no existen, la validación se hace corriendo el SP
  solo para estos contratos y se anota en la task.

## Migration Plan

1. Respaldar el estado actual (task 1.1).
2. Aplicar el `UPDATE` en tepic-prod con ok (task 2.1).
3. Validar con la recarga y la comparación (tasks 3.x).
4. Si algo falla, aplicar el rollback.
