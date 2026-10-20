# Plantilla: tarea de asistencia recurrente

Para una **tarea contenedora** que junta, durante un período (una semana, un mes), los pedidos chicos y
frecuentes de un cliente o un área: arreglos de datos, consultas, explicaciones. No describe un
trabajo puntual: define qué se registra de cada pedido, y cada pedido se anota después como
comentario de la tarea.

- **Verificar objetos JK3**: no (saltear el paso 3 del skill).
- **Tipo de asignación sugerido**: 3 (Sql) si son principalmente arreglos de datos; si no, preguntar.
- **NOMBRE**: incluir cliente/área y período ("Asistencia al área contable de Plenitud - semana 19 al
  23/10/2026").
- **FECHA_COMPROMISO**: el último día del período. Si el usuario dice "esta semana" o "este mes",
  proponer las fechas y confirmarlas.
- **HORAS_ESTIMADAS**: vacío por defecto (la dedicación es variable); completarlo solo si el usuario
  da una bolsa de horas.
- **Mínimo obligatorio**: Resumen, Registro de cada pedido y Resultado esperado.

## Registrar pedidos después

Cuando el usuario pida anotar un pedido en la tarea del período ("anotá en la tarea de asistencia de
Plenitud que..."), usar `agregar_comentario_tarea` con los datos de "Registro de cada pedido". Para
ubicar la tarea (`crear_tarea` no devuelve su código), buscarla con `listar_tareas_desarrollador`
por nombre y período, y confirmar con el usuario cuál es si hay más de una. Mostrar el comentario
antes de enviarlo.

## Estructura

```markdown
## Resumen
[Tarea contenedora para registrar los pedidos de asistencia de <cliente/área> durante <período>,
principalmente <tipo de pedidos>. Cada pedido se anota como comentario de esta tarea.]

## Contexto
[Por qué se agrupan: pedidos chicos y frecuentes que no justifican un ticket o una tarea cada uno.]

## Registro de cada pedido (como comentario)
- Fecha y quién lo pidió.
- Qué pidió y en qué formulario o proceso.
- Qué se hizo: consulta, corrección de datos o explicación.
- Si hubo arreglo de datos: tablas y registros afectados, y la sentencia o el script usado.
- Tiempo aproximado.
- Si destapa un error del sistema o se repite: pasarlo a un ticket o a una tarea aparte.

## Criterios para arreglos de datos
[Solo si incluye arreglos de datos.]
- Antes de modificar, consultar y guardar el estado previo de los registros (rollback).
- Ninguna modificación en la base de producción sin confirmación del pedido por parte de quien lo
  pidió.
- Si la causa es un error del sistema y no de carga, el arreglo de datos no alcanza: abrir un ticket
  o una tarea para corregir el origen.

## Resultado esperado
- Al cerrar el período, todos los pedidos atendidos quedan registrados en los comentarios.
- Los pedidos que se repiten o que vienen de un error del sistema quedan derivados a un ticket o a
  una tarea.

## Referencias
- Cliente: [nombre] ([área]).
```
