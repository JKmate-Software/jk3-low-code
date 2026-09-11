# Gestión de días no trabajados empleados: filtro "Solo días no trabajados"

El formulario **"Gestión de días no trabajados empleados"** permite consultar, por rango de
fechas, el control de trabajo de los empleados: cuánto tiempo trabajó cada uno frente a lo que
tenía que trabajar ese día.

## ¿Qué hace el checkbox "Solo días no trabajados"?

- **Destildado**: la grilla muestra el control de trabajo de todos los empleados en el rango de
  fechas seleccionado, sin ningún filtro — incluidos los que cumplieron o superaron su horario.
- **Tildado**: la grilla filtra y muestra únicamente los empleados con un **incumplimiento de
  horario** — trabajaron menos minutos de los que tenían que trabajar ese día. Esto incluye tanto
  una ausencia total (no trabajó nada) como un incumplimiento parcial (por ejemplo, se retiró
  antes de completar su jornada).

> [!WARNING]
> Antes de esta corrección, el checkbox tildado solo mostraba las ausencias totales (0 minutos
> trabajados) y no detectaba los incumplimientos parciales. Si notás que un caso de retiro
> anticipado no aparecía al tildar el checkbox, ese comportamiento ya está corregido.

## Detalle técnico (para desarrolladores)

El checkbox decide, en el evento `cargarGrillaHorarios()` del formulario
(`abm/dias_no_trabajados_empleados`), qué webservice invocar:

- Tildado → `DiasNoTrabajadosEmpleados` (`COD_METODO_WEBSERVICE` 1125058)
- Destildado → `ControlTrabajoEmpleados` (`COD_METODO_WEBSERVICE` 1125059)

Ambos consultan el mismo procedure `PROC_GET_CONTROL_TRABAJO(FECHA_DESDE, FECHA_HASTA,
PCOD_USUARIO, COD_NOVEDAD_DIA_REPOSO, PCOD_EMPLEADO)`, que ya calcula `MINUTOS_TRABAJADOS` y
`MINUTOS_A_TRABAJAR` por fila sin aplicar ningún filtro — el filtro lo aplica cada webservice
consumidor en su propio SSQL.

El SSQL de `DiasNoTrabajadosEmpleados` filtraba con `WHERE MINUTOS_TRABAJADOS = 0` (solo
ausencias totales). Se corrigió a `WHERE MINUTOS_TRABAJADOS < MINUTOS_A_TRABAJAR`, que cubre
tanto la ausencia total como el incumplimiento parcial, sin afectar `ControlTrabajoEmpleados`
(que sigue sin filtro).

El filtro se aplicó en el SSQL del webservice y no en `PROC_GET_CONTROL_TRABAJO`, para no tener
que modificar la firma de un procedure compartido por dos webservices con necesidades de
filtrado distintas.
