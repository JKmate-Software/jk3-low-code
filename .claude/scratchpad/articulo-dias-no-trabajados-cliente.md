# Gestión de días no trabajados empleados: cómo funciona el filtro "Solo días no trabajados"

El formulario **"Gestión de días no trabajados empleados"** permite consultar, por rango de
fechas, cuánto trabajó cada empleado frente a lo que tenía que trabajar ese día.

## ¿Qué hace el checkbox "Solo días no trabajados"?

- **Destildado**: la grilla muestra a todos los empleados del rango de fechas seleccionado, sin
  ningún filtro — incluidos los que cumplieron o superaron su horario.
- **Tildado**: la grilla muestra únicamente a los empleados que **no cumplieron su horario**, ya
  sea porque:
  - no trabajaron nada ese día (ausencia total), o
  - trabajaron menos tiempo del que les correspondía (por ejemplo, se retiraron antes de
    completar su jornada).

> [!WARNING]
> Antes de esta corrección, al tildar el checkbox solo se mostraban las ausencias totales (el
> empleado que no trabajó nada ese día). Los casos de retiro anticipado no aparecían. Ese
> comportamiento ya está corregido: ahora el checkbox tildado muestra ambos casos.
