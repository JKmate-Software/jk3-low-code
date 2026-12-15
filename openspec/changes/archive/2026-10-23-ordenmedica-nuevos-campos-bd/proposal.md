**Tarea JKmate:** #6433 -- Orden Médica - Script BD: nuevos campos en ORDENES_MEDICAS y DET_ORDENES_MEDICAS

## Why

El ABM Orden Médica (`1000010195-ordenmedica`) se rearma tomando como modelo el Recetario
(`1000010155-recetario`). Ahí médico, paciente, obra social y diagnóstico vienen de funciones
externas (API), y las prácticas del detalle salen de la función externa `innovamedPracticas`. Hoy
`ORDENES_MEDICAS` y `DET_ORDENES_MEDICAS` no tienen dónde guardar esos datos. Este change es la base
de esquema sobre la que se apoyan las demás tareas del ABM: SP de grabación y lectura, cabecera,
detalle y botón "Generar Orden Médica".

## What Changes

- Cabecera `ORDENES_MEDICAS`: se agregan `COD_OBRA_SOCIAL`, `COD_PLAN_OBRA_SOCIAL`,
  `COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO`, `COD_DIAGNOSTICO`, `INDICACIONES` y
  `CONFIDENCIAL`. Todas aceptan NULL.
- Detalle `DET_ORDENES_MEDICAS`: se agregan `COD_PRACTICA` (el id que devuelve
  `innovamedPracticas`, sin FK), `COD_DIAGNOSTICO` y `CANTIDAD`. Todas aceptan NULL.
- Detalle `DET_ORDENES_MEDICAS`: `PRACTICA` y `DIAGNOSTICO` pasan de `VARCHAR(100)` a
  `VARCHAR(200)`. En Firebird no se puede achicar un VARCHAR, así que esta ampliación no se revierte
  por DDL.
- Las columnas existentes que la nueva versión no usa (`COD_COBERTURA_MEDICA`, `COD_SEGURO`,
  `COD_ARTICULO`, `COD_CODIGO_CIE`) quedan como están.

## Capabilities

### New Capabilities
- `ordenmedica/datos-orden-medica`: qué datos de la orden médica (cabecera y prácticas del detalle)
  puede guardar la base para el nuevo ABM, sin perder compatibilidad con las órdenes que ya existen.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: ninguno en este change. `JK3-ADA/Forms/1000010195-ordenmedica/`
  no se toca (SPs, controles y eventos van en otras tareas). Hoy el formulario no referencia estas
  tablas desde sus eventos ni desde `dependencias/dependencias.json`.
- **Tools MCP para cambio estructural**: ninguna (sin controles, columnas de grilla ni eventos).
- **Cambios de BD**: `ALTER TABLE` sobre `ORDENES_MEDICAS` (8 columnas nuevas) y
  `DET_ORDENES_MEDICAS` (3 columnas nuevas y 2 ampliadas). Script en
  `db-scripts/ordenmedica/pendientes/nuevos-campos-ordenes-medicas.sql` y respaldo previo en
  `db-scripts/ordenmedica/rollback/nuevos-campos-ordenes-medicas-rollback.sql`.
- **Objetos dependientes** (revisados en `AREVALO64_FINISHED` con `RDB$DEPENDENCIES`): no hay
  vistas. Dependen de las tablas el trigger `CRE_ORDENES_MEDICAS` y los SPs
  `PROC_DEL_DET_ORDENES_MEDICAS`, `PROC_ELIMINAR_ORDEN_MEDICA`, `PROC_GET_ORDENES_MEDICAS`,
  `PROC_GET_ORDENES_MEDI_CLI`, `PROC_GET_ORDENES_MEDI_CONS`, `PROC_GET_ORDENES_MEDI_TUR`,
  `PROC_GET_ORDEN_MEDICA`, `PROC_INSERTA_DET_ORDEN_MEDICA` y `PROC_INSERT_ORDEN_MEDICA`. Ninguno
  usa las columnas nuevas. Los únicos que usan `PRACTICA`/`DIAGNOSTICO` del detalle son:
  - `PROC_INSERTA_DET_ORDEN_MEDICA`: sus parámetros de entrada `PRACTICA` y `DIAGNOSTICO` siguen
    en `VARCHAR(100)`.
  - `PROC_GET_ORDENES_MEDICAS`: sus salidas `DIAGNOSTICO` y `EXAMEN` siguen en `VARCHAR(100)`.

  Hasta que la tarea del SP de grabación y lectura los lleve a 200, el ABM sigue limitado a 100
  caracteres. Este change no los modifica, así que no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
