**Tarea JKmate:** #6618 -- Fix modal #modal-derivar en misTareas: selects rotos + mejora visual

## Why

El modal "Derivar tarea" (`#modal-derivar`) del formulario `misTareas` no permite derivar una tarea: el
select `#selDesDerivar` no carga la lista de desarrolladores porque su `DATASET` invoca
`PROC_GET_DESARROLLADORES(0)`, un procedure que no acepta parámetros de entrada. Además, los dos
selects del modal ocupan el 100% del ancho (`RESPONSIVE col-12`) de forma desproporcionada para su
contenido, dando una apariencia descuidada frente al resto de los modales del formulario.

## What Changes

- Corregir el `DATASET` del control `#selDesDerivar` (`170422493`) de
  `SELECT * FROM PROC_GET_DESARROLLADORES(0)` a `SELECT * FROM PROC_GET_DESARROLLADORES`, para que el
  select cargue la lista de desarrolladores y permita seleccionar uno.
- Cambiar el `RESPONSIVE` de `#selTipoDerivar` (`170422496`) y `#selDesDerivar` (`170422493`) de
  `col-12` a un ancho proporcional al contenido (ej. `col-md-6` uno al lado del otro), vía la tool MCP
  `modificar_control`.
- Ajustar espaciado/alineación del modal `#modal-derivar` (`170422490`) para que sea visualmente
  consistente con otros modales del formulario (ej. `#modal-editar-desc`, `#modal-agenda-tarea`).
- Corregir el espacio vertical desproporcionado entre `#nombreAsigDerivar` y la fila de selects
  (`#selTipoDerivar`/`#selDesDerivar`), vía `modificar_control`.
- Investigar y corregir la altura excesiva de `#selTipoDerivar` y `#selDesDerivar` (se renderizan
  como listboxes grandes en vez de un dropdown compacto), vía `modificar_control`.
- Cambiar el label del control `#txtNotaDerivar` (`170422494`) de "Motivo" a "Descripción", para
  reflejar su uso real.
- Agregar un indicador visual (asterisco rojo) a los labels de los campos obligatorios del modal
  (`#nombreAsigDerivar`, `#selTipoDerivar`, `#selDesDerivar`, `#txtNotaDerivar`).

## Capabilities

### New Capabilities
- `misTareas/select-desarrollador-derivar-funcional`: el select de desarrollador del modal "Derivar
  tarea" carga y permite seleccionar un desarrollador destino.
- `misTareas/dimensionamiento-modal-derivar`: los selects del modal "Derivar tarea" tienen un ancho
  proporcional a su contenido, una altura compacta estándar, un espaciado consistente entre campos,
  labels correctos, e indicador visual (asterisco rojo) en los campos obligatorios — el modal es
  visualmente consistente con el resto del formulario. (Nota: el indicador de obligatorio se agregó
  como requirement dentro de esta misma capability en vez de crear una capability nueva, para no
  invocar la creación de un archivo nuevo desde este flujo de actualización — ver `/openspec-continue-change`
  si se prefiere separarlo en el futuro.)

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ninguna capability ya documentada; el defecto en
`#selDesDerivar` nunca tuvo spec propia.)

## Impact

- **Código/formulario afectado**: `misTareas` (`COD_PROCESO_SISTEMA 170421183`), controles del modal
  `#modal-derivar` (`170422490`): `#selTipoDerivar` (170422496), `#selDesDerivar` (170422493),
  `#nombreAsigDerivar` (170422500), `#txtNotaDerivar` (170422494), `#BTN_DERIVAR` (170422497). Ningún
  archivo `form.json`/`form.html` se edita a mano (son de solo lectura, se regeneran al compilar).
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `#selDesDerivar` (DATASET),
  sobre `#selTipoDerivar`/`#selDesDerivar` (RESPONSIVE y altura), sobre `#nombreAsigDerivar` (espaciado
  inferior), sobre `#txtNotaDerivar` (label) y sobre los 4 campos obligatorios del modal (indicador de
  obligatorio), seguido de `compilar_y_previsualizar` obligatorio para regenerar `form.html`/`form.json`.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT — el procedure
  `PROC_GET_DESARROLLADORES` no se modifica, solo cómo lo invoca el `DATASET` del control.
- **Dependencias nuevas**: ninguna — `PROC_GET_DESARROLLADORES` ya está en uso por el formulario, no
  se agrega ningún webservice/browser/reporte nuevo a `dependencias/dependencias.json`.
