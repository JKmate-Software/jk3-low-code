**Tarea JKmate:** #7023 -- Select de motivos predefinidos en modal de editar horas (misTareas)

## Why

En el modal de edición manual de horas de `misTareas` (`modal-editar-horas-manual`), el motivo de la
corrección es un textarea de texto libre obligatorio. Hay un caso que se repite muy seguido -el
desarrollador se olvida de pausar la tarea y esta queda `EN_CURSO` de un día para el otro, acumulando
más horas de las esperadas- y hoy cada desarrollador redacta ese motivo desde cero, con la pérdida de
consistencia que eso implica. Ofrecer un select de motivos predefinidos que autocompleten el textarea
reduce esa fricción sin perder la posibilidad de seguir escribiendo texto libre.

## What Changes

- Agregar un control select nuevo (`selectMotivoEdicionManual` o equivalente) a la izquierda del
  textarea `txtMotivoEdicionManual`, en la misma línea, dentro de `modal-editar-horas-manual`.
- El select incluye 5 opciones: "Ninguno" (vacía el textarea) y cuatro motivos predefinidos --
  "Sin conexion al sistema", "Horas en otra tarea", "Olvido de pausar" y "Olvido poner en curso" --
  cada uno con su texto predefinido, redactado en primera persona (el textarea se muestra en el
  historial como "Editado por: <texto>", como si lo escribiera el propio desarrollador) y sin
  tildes (el VFS no renderiza bien los acentos en los literales de `DATASET`/eventos de este
  formulario -- se ven como "." en `form.html`).
- Al elegir cualquier opción del select (incluido "Ninguno"), el evento `onChange` reemplaza el
  contenido de `txtMotivoEdicionManual`: con el texto predefinido de esa opción, o con texto vacío
  si la opción es "Ninguno".
- El textarea sigue siendo editable por el usuario después del autocompletado (no se bloquea ni
  queda `readonly`).
- No cambia la lógica de guardado del motivo: sigue viajando como texto libre al webservice de
  edición manual, sin importar si se originó por selección o por tipeo manual.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/edicion-manual-horas-tarea`: se agrega un requisito nuevo sobre el select de motivos
  predefinidos que autocompleta el textarea de motivo; el requisito existente "El motivo de edición
  es obligatorio" no cambia en su validación (sigue exigiendo texto no vacío al guardar,
  independientemente de si se completó a mano o vía el select).

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/170421183-misTareas/` (modal `modal-editar-horas-manual`,
  control existente `txtMotivoEdicionManual`, COD_PROCESO_SIST_CONTROL_PADRE `170772731`).
- **Tools MCP para el cambio estructural:** `crear_control` (nuevo select, tipo SELECT estático) +
  `modificar_control` (ajustar `RESPONSIVE` de `txtMotivoEdicionManual` para compartir la fila con el
  nuevo select) + `crear_evento_control` (evento `onChange`/`onClick` del nuevo select que escribe en
  `txtMotivoEdicionManual` vía `$("#txtMotivoEdicionManual").val(...)`), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema. Las 5 opciones predefinidas del select ("Ninguno",
  "Sin conexion al sistema", "Horas en otra tarea", "Olvido de pausar", "Olvido poner en curso") se
  cargan como lista estática en el propio control (sin tabla ni SP nuevo), ya que el alcance no
  define un catálogo configurable de motivos (ver "Fuera de alcance" en la tarea original).
- **Dependencias nuevas:** ninguna (no se agrega webservice/browser/reporte).
