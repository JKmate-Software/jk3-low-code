## Why

En el entorno del cliente, el análisis del ABM `actualizacionImporteSolicitudesPlanes` (botón
`btnAnalisis`) falla con error de división por cero. El procedure `PROC_GET_ANAL_ACT_IMP_VAR` calcula
`PORC_VARIACION_GRAL = (IMPORTE_NUEVO_DESC / IMPORTE_CON_DESC - 1) * 100` sin proteger el
denominador: basta con que una sola configuración de la sesión tenga importe anterior neto de
descuento igual a 0 para que toda la consulta aborte y el usuario no vea ningún resultado.

`IMPORTE_CON_DESC` queda en 0 cuando:
- `SUM(T.IMPORTE) = 0` y no hay descuento vigente (`PROC_GET_DESC_CONFIG` devuelve por defecto
  `TIPO_DESCUENTO = '-'` y `DESCUENTO = 0`, por lo que entra a la rama porcentual). Es el caso más
  probable (cuota nueva o bonificada).
- Descuento porcentual del 100%.
- Descuento de tipo `'Importe'` igual al importe anterior.

Sin filas en `TEMP_VARIABLES_SERV_SOC` para la sesión el error no ocurre (no se entra al `FOR`).

## What Changes

- Proteger el cálculo de `PORC_VARIACION_GRAL` en `PROC_GET_ANAL_ACT_IMP_VAR`, en ambas ramas del
  `IF (TIPO_DESCUENTO = 'Importe')`, replicando la convención ya usada por `PROC_ACT_PORC_IMP_TEMP`
  para `PORC_VARIACION`, pero decidiendo solo por el denominador:
  - `IMPORTE_CON_DESC = 0` y `IMPORTE_NUEVO_DESC = 0` → `0`
  - `IMPORTE_CON_DESC = 0` y `IMPORTE_NUEVO_DESC > 0` → `1000`
  - `IMPORTE_CON_DESC = 0` y `IMPORTE_NUEVO_DESC < 0` → `-1000`
  - en cualquier otro caso → fórmula actual sin cambios.
- Los valores NULL se siguen propagando como hoy (NULL no dispara la protección).

No breaking: no cambia la firma (parámetros ni columnas de salida) del procedure.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/variacion-neta-sin-importe-previo`: el análisis de
  actualización de importes debe devolver resultados aun cuando alguna configuración tenga importe
  anterior neto de descuento igual a 0, con un valor convencional de variación neta en lugar de
  abortar.

### Modified Capabilities
(ninguna — no hay spec archivado previo que cubra el cálculo de `PORC_VARIACION_GRAL`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes`
  — sin cambios en el formulario; lo consume vía el evento `BTNANALISIS_CLICK` del control
  `btnAnalisis`, que llena `GRILLA_ANALISIS`.
- **Consumidores (`JKMT_DONDE_SE_USA('PROC_GET_ANAL_ACT_IMP_VAR', NULL, NULL, NULL)`)**:
  - Webservice `PROC_GET_ANAL_ACT_IMP_VAR` → formulario `abm/actualizacionImporteSolicitudesPlanes`,
    evento `BTNANALISIS_CLICK` / control `btnAnalisis` — **riesgo MEDIO** (solo cambia la lógica
    interna, misma firma). Efecto visible: filas que hoy hacen fallar la consulta pasan a mostrar
    `PORC_VARIACION_GRAL` = `0`, `1000` o `-1000`.
  - No aparecen otros consumidores.
- **Tools MCP para el cambio estructural**: ninguna (no hay cambios de controles, columnas ni
  eventos).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_ANAL_ACT_IMP_VAR` (solo lógica interna),
  escrito como script en `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/` y ejecutado
  únicamente tras confirmación explícita del desarrollador.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — el webservice ya está linkeado.
- **Relación con otros changes**: `dm-analisis-actimpsolplanes-campos-faltantes` (activo) agrega la
  columna `PORC_VARIACION_GRAL` a `GRILLA_ANALISIS`; no toca el procedure, así que no hay conflicto.

**Fuera de alcance**:
- `PROC_ACT_PORC_IMP_TEMP`: tiene el mismo hueco (nuevo < 0 con anterior = 0 divide por cero); se deja
  afuera por decisión del desarrollador.
- Limpieza de la variable `FECHA_DESDE` (se calcula y no se usa) y de la triple llamada a
  `PROC_GET_DESC_CONFIG` por fila.
