# Indicadores de esfuerzo

Cifras para el resumen ejecutivo y la sección de trabajo de análisis. Usá 3 o 4 por informe, solo las
que el relevamiento sostiene. Se amplía con el paso 6 según lo que el desarrollador aprueba o
descarta.

## Aprobados

| Indicador | Cómo se calcula | Sección |
|---|---|---|
| Pedidos atendidos | Cantidad de ítems de la base | Resumen |
| Mejoras puestas en producción | Ítems "En producción", más ítems "En curso" que ya tuvieron un cambio aplicado | Resumen |
| Registros históricos corregidos | Suma de filas de correcciones de datos (de `aplicados/` o de la exploración), sin contar dos veces el mismo registro | Resumen |
| Trabajos en curso | Ítems "En curso" más changes propuestos todavía sin aplicar | Resumen |
| Corridas de verificación | Cantidad de corridas de un cruce, con su inicio y su final ("de 13,037 a 24 diferencias") | Trabajo de análisis |
| Causas identificadas y resueltas | Causas distintas registradas en la exploración | Trabajo de análisis |
| Casos testigo validados con el área | Consultas con respuesta registrada | Trabajo de análisis |

## Descartados

| Indicador | Por qué |
|---|---|
| Cantidad de commits, changes o scripts | Es una medida interna: al cliente no le dice nada |
