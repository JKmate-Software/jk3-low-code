# Fix: filtro de incumplimiento en DiasNoTrabajadosEmpleados (tk #5948)

## Contexto

El formulario `abm/dias_no_trabajados_empleados` (`COD_PROCESO_SISTEMA` 1125015051) carga la
grilla de control de trabajo (`GRILLA_CONTROL_TRABAJO`) desde el evento `cargarGrillaHorarios()`,
que decide qué webservice invocar según el checkbox `solo_dia_no_trabajados`:

- Tildado → `DiasNoTrabajadosEmpleados` (`COD_METODO_WEBSERVICE` 1125058)
- Destildado → `ControlTrabajoEmpleados` (`COD_METODO_WEBSERVICE` 1125059)

Ambos consumen el mismo procedure `PROC_GET_CONTROL_TRABAJO(FECHA_DESDE, FECHA_HASTA,
PCOD_USUARIO, COD_NOVEDAD_DIA_REPOSO, PCOD_EMPLEADO)`, que ya calcula `MINUTOS_TRABAJADOS` y
`MINUTOS_A_TRABAJAR` por fila sin aplicar ningún filtro — el filtro de incumplimiento lo aplica
cada webservice consumidor en su propio SSQL.

## Problema

`DiasNoTrabajadosEmpleados` filtraba con `WHERE P.MINUTOS_TRABAJADOS = 0`, es decir, solo
ausencias totales. Un empleado con incumplimiento parcial (`0 < MINUTOS_TRABAJADOS <
MINUTOS_A_TRABAJAR`, por ejemplo un retiro anticipado) no aparecía al tildar el checkbox.

## Fix

Se corrigió el SSQL de `DiasNoTrabajadosEmpleados` (1125058) vía `modificar_webservice`:

```diff
- WHERE P.MINUTOS_TRABAJADOS = 0
+ WHERE P.MINUTOS_TRABAJADOS < P.MINUTOS_A_TRABAJAR
```

`ControlTrabajoEmpleados` (1125059) no se tocó — sigue sin filtro, es el comportamiento esperado
para cuando el checkbox está destildado.

## Decisión de diseño

El filtro se aplicó en el SSQL del webservice, no en `PROC_GET_CONTROL_TRABAJO`. El procedure es
compartido por dos webservices con necesidades de filtrado distintas (uno sin filtro, uno con);
filtrar dentro del procedure hubiera requerido agregar un parámetro nuevo solo para que
`ControlTrabajoEmpleados` lo pase en `NULL`/`false` — una modificación de firma de un SP
compartido, con riesgo de romper otros consumidores no identificados, para un beneficio
equivalente al de editar un solo SSQL.

## Change de referencia

`openspec/changes/archive/corregir-filtro-incumplimiento-dias-no-trabajados-empleados` (ver
`design.md` para el detalle completo de la decisión).
