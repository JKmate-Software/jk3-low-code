**Tarea JKmate:** #6466 -- Innovamed - PROC_GET_PRACTICA_INNOVAMED y PROC_GET_DET_PRACTICA_INNOVAMED: leer la orden médica real (tomando como referencia los de receta)

## Why

`PROC_GET_PRACTICA_INNOVAMED` y `PROC_GET_DET_PRACTICA_INNOVAMED` devuelven hoy un ejemplo fijo (el
del instructivo de Innovamed: paciente "Tissera", médico "Castro", dos prácticas inventadas) sin leer
ninguna tabla. Con eso no se puede prescribir una orden médica real en Innovamed. La orden ya guarda
todo lo necesario desde las tareas #6433 y #6440 (`ORDENES_MEDICAS` / `DET_ORDENES_MEDICAS`), y los
procedures de receta (`PROC_GET_RECETA_INNOVAMED` / `PROC_GET_DET_RECETA_INNOVAMED`) ya resuelven el
mismo mapeo para recetas.

## What Changes

- `PROC_GET_PRACTICA_INNOVAMED` pasa a leer la orden `P_COD_PRACTICA_MEDICA` (= `COD_ORDEN_MEDICA`):
  - paciente (`CLIENTES` + domicilio);
  - médico (`PROVEEDORES`) y matrícula (`MATRICULAS_MEDICOS`, `TIPOS_MATRICULAS_MEDICOS`,
    `PROVINCIAS`, `PROFESIONES`, `SUBCATEGORIAS_PROVEEDORES`);
  - cobertura (obra social y plan de la orden, con `NRO_AFILIADO`);
  - diagnóstico, indicaciones y observaciones de la orden;
  - lugar de atención = domicilio del médico;
  - subemisor = sanatorio de la orden.
- `PROC_GET_DET_PRACTICA_INNOVAMED` devuelve una fila por renglón de `DET_ORDENES_MEDICAS` de la orden
  con `COD_PRACTICA` cargado (práctica, cantidad, diagnóstico con su código CIE-10 y observaciones).
- Valores fijos decididos por el desarrollador: `CLIENTE_APP_ID = 498`, `IMPRIMIR_DIAGNOSTICO = 'S'`,
  `POSTDATADAS_CANTIDAD/DIAS = 0`. En NULL: `LUGAR_NOMBRE_CONSULTORIO`, `MEDICO_ID_REFEPS`,
  `EXTRA_SINIESTRO`, `EXTRA_PRESTADOR`, `FECHA_EMISION`.
- No se copian los errores de los procedures de receta: el JOIN del sanatorio, `DOMICILIO_CALLE`
  pisado, la profesión cargada con la especialidad y la cobertura que falla con varias filas.
- La firma de entrada y salida de los dos procedures no cambia.

## Capabilities

### New Capabilities
- `ordenmedica/integracion-innovamed-practica`: qué datos de una orden médica (cabecera y renglones)
  entregan los procedures que consume la integración con Innovamed para prescribir prácticas.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: ninguno. No se toca `JK3-ADA/Forms/1000010195-ordenmedica/` ni
  su JS.
- **Tools MCP para cambios estructurales**: ninguna (no hay controles, columnas ni eventos).
- **Cambios de BD** (sin cambios de esquema; solo se reemplaza el cuerpo de dos procedures existentes):
  - `db-scripts/ordenmedica/pendientes/proc-get-practica-innovamed.sql`
    (`CREATE OR ALTER PROCEDURE PROC_GET_PRACTICA_INNOVAMED`)
  - `db-scripts/ordenmedica/pendientes/proc-get-det-practica-innovamed.sql`
    (`CREATE OR ALTER PROCEDURE PROC_GET_DET_PRACTICA_INNOVAMED`)
  - Rollback del fuente actual en `db-scripts/ordenmedica/rollback/`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_GET_PRACTICA_INNOVAMED`: sin consumidores en JK3.
  - `PROC_GET_DET_PRACTICA_INNOVAMED`: sin consumidores en JK3.
  - Tampoco aparecen consumidores de los procedures de receta. Todo indica que los llama directamente
    la integración externa con Innovamed.
  - Riesgo para esa integración: **MEDIO** (cambia solo la lógica interna, con la misma firma). Ahora
    recibe datos reales en vez del ejemplo, y el detalle puede devolver 0 filas.
