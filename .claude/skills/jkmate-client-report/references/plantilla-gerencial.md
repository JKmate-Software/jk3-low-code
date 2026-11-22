# Plantilla — Informe gerencial

**Lector**: dirección o gerencia del cliente. Lee el resumen, mira las cifras y, a lo sumo, recorre
los títulos. **Extensión**: 1 a 2 páginas, sin el anexo.

**Nivel técnico**: nulo. Sin nombres de procedimientos, tablas, campos, changes ni formularios
técnicos. Se nombran los procesos y reportes como los conoce el cliente ("la DIOT", "el reporte de
ISR", "la carga de comprobantes de proveedores").

## Esqueleto del doc

```
# Informe de actividades — <Cliente>
<fecha de emisión> · <autor>

Para: <tratamiento y nombre>, <cargo>. Período: <desde> al <hasta>.

## Resumen ejecutivo
## Resultados por área
## Trabajo de análisis y verificación
## En curso y próximos pasos
## Pendientes de <Cliente>
## Anexo: detalle de pedidos atendidos
```

## Secciones

**Resumen ejecutivo** (un párrafo de 3 a 5 oraciones + una tabla de cifras).
- Primera oración: el logro principal del período, con su número.
- Una tabla de 3 o 4 cifras: pedidos atendidos, mejoras en producción, registros corregidos, ítems en
  curso. Solo cifras que el relevamiento sostiene.

**Resultados por área**: un `###` por área con su número (1, 2, 3...). Por ítem (`**1.1 Título**`),
2 o 3 oraciones:
- qué pasaba (el problema en términos de negocio),
- qué hicimos,
- qué gana el cliente.

**Trabajo de análisis y verificación**: lo que no se ve en las pantallas y explica el esfuerzo. Cruces
contra otras fuentes, corridas sucesivas hasta cerrar diferencias, datos históricos revisados,
validaciones con el área. 3 a 5 viñetas con cifras. Si hay una serie que muestra la convergencia (por
ejemplo, diferencias por corrida), mencioná solo el inicio y el final; la serie completa va en el
informe de área.

**En curso y próximos pasos**: viñetas, una por ítem en curso, con qué falta y, si se conoce, la
fecha estimada.

**Pendientes de <Cliente>**: decisiones o datos que el cliente tiene que dar, con quién (área) y para
qué se necesitan. Si no hay, una oración que lo diga.

**Anexo**: una tabla `Nº | Pedido | Referencia | Estado`, con un renglón por ítem (la referencia es
el número de ticket o tarea). Estados: Terminado, En producción, En curso.
