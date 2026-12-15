**Tarea JKmate:** #6796 -- Agregar colores predeterminados al selector de etiquetas en abm/misTareas

## Why

El selector de color del modal "Etiquetas" (`SELECTOR_COLOR_ETIQUETA`, en `#modal-etiquetas`) hoy
solo ofrece "sin color" o abrir la paleta libre (color picker sat/luz + matiz). Para los colores que
se usan con frecuencia, el usuario tiene que abrir la paleta cada vez en vez de elegirlos con un
click. Se pide un atajo de 8 colores fijos, sin cambiar el mecanismo real de guardado (sigue siendo
el mismo hex de fondo que ya usa la paleta).

## What Changes

- Agregar 8 círculos de color predeterminados (valores hex fijos, elegidos por el desarrollador,
  con gama variada y legible sobre fondo claro/oscuro) dentro de `SELECTOR_COLOR_ETIQUETA`, ubicados
  entre el círculo "sin color" y el ícono de paleta libre.
- Click en un círculo predeterminado selecciona ese hex como color de fondo de la etiqueta, con el
  mismo flujo que ya existe al confirmar un color desde la paleta libre: mismo preview en el ícono
  de paleta (texto derivado vía la función JS compartida de contraste), mismo valor enviado como
  `P_COLOR` al webservice de alta, misma validación de hexadecimal.
- No se agrega ningún valor nuevo a persistir: los 8 colores predeterminados son solo un atajo de UI
  sobre el mismo mecanismo de color hexadecimal libre ya vigente.
- Se reemplaza el requirement actual que prohíbe ofrecer círculos de color predefinidos (decisión
  tomada en un change anterior) por uno que sí los permite, en esta forma acotada.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `misTareas/etiquetas-personales-usuario`: el requirement "Selector de color hexadecimal libre con
  texto auto-derivado" cambia — se agregan 8 círculos de color predeterminados entre "sin color" y
  la paleta libre, que setean el hex de fondo igual que la paleta, en vez de prohibir todo círculo
  predefinido.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/170421183-misTareas/`, control
  `SELECTOR_COLOR_ETIQUETA` dentro de `#modal-etiquetas`, y su(s) evento(s) JS asociados (selección
  de color / render del preview en el ícono de paleta).
- **Tools MCP para el cambio estructural:** `modificar_control` (o `crear_control` si los círculos
  predeterminados requieren subcontroles nuevos dentro de `SELECTOR_COLOR_ETIQUETA`) para agregar
  los 8 círculos; `crear_evento_control`/edición directa del `.js` ya existente para el handler de
  click de cada círculo, reutilizando la función compartida de derivación de color de texto.
  Protocolo de compilación (`compilar_y_previsualizar`) obligatorio tras los cambios estructurales.
- **Cambios de BD:** sin cambios de esquema — se reutiliza el mismo campo `COLOR`/`P_COLOR`
  hexadecimal ya persistido por la paleta libre.
- **Dependencias nuevas:** ninguna — no se agrega webservice/browser/reporte nuevo.
- **Riesgo:** bajo — es un atajo de UI sobre un mecanismo de guardado ya existente; no cambia la
  firma de ningún webservice ni agrega columnas.
