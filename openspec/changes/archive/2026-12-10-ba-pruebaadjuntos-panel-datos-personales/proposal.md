**Tarea JKmate:** #7169 -- Agregar panel "Datos personales" con 4 campos bloqueados en abm/pruebaAdjuntos

## Why

El prototipo `abm/pruebaAdjuntos` (capability `prueba_adjuntos/prototipo-recorte-foto-perfil`) hoy
solo muestra el panel de recorte de foto de perfil. Para seguir validando la UX de ese prototipo
antes de llevarlo a un formulario real, hace falta sumarle un panel de ejemplo con datos personales
de solo lectura, y restringir la visibilidad del panel de foto a usuarios administradores (el
prototipo no debería quedar expuesto a cualquier usuario).

## What Changes

- Crear un panel nuevo "Datos personales" (RESPONSIVE `col-12`) en `abm/pruebaAdjuntos`, con 4
  controles de tipo input precargados con valores ficticios y bloqueados para edición: Nombre
  (texto), Alias (texto), Email (texto), Teléfono (numérico).
- Cambiar el RESPONSIVE del panel contenedor de `#PERFIL_FOTO` a `col-12`.
- **BREAKING** (comportamiento observable del prototipo): condicionar la visibilidad del panel que
  contiene `#PERFIL_FOTO` a que `_usuario.ES_ADMIN = 1` (vía evento `onLoad`), ocultándolo para el
  resto de los usuarios.

## Capabilities

### New Capabilities
- `prueba_adjuntos/panel-datos-personales-bloqueado`: panel "Datos personales" con 4 campos
  (nombre, alias, email, teléfono) precargados con valores ficticios y bloqueados para edición,
  a ancho completo (`col-12`).

### Modified Capabilities
- `prueba_adjuntos/prototipo-recorte-foto-perfil`: el panel que contiene `#PERFIL_FOTO` pasa de su
  ancho actual a `col-12`, y su visibilidad queda condicionada a `_usuario.ES_ADMIN = 1` (antes se
  mostraba a cualquier usuario).

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421180-pruebaAdjuntos` (`abm/pruebaAdjuntos`).
- **Tools MCP**: `crear_control` (panel "Datos personales" + 4 inputs), `modificar_control`
  (RESPONSIVE de ambos paneles a `col-12`), `crear_evento_formulario`/edición de `.js` en `eventos/`
  (lógica `onLoad` para ocultar el panel de `#PERFIL_FOTO` según `_usuario.ES_ADMIN`), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema (los 4 campos quedan con valores ficticios hardcodeados
  en el formulario; no se persiste nada ni se consulta ningún webservice/procedure nuevo).
- **Dependencias nuevas**: ninguna (`dependencias/dependencias.json` no requiere cambios — no se usa
  ningún webservice/browser/reporte nuevo).
