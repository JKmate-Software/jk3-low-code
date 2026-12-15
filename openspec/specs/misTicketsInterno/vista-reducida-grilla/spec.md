# vista-reducida-grilla Specification

## Purpose

Permite compactar visualmente `GRID_MISTICKETS` de `abm/misTicketsInterno` para que el usuario vea
más filas de un vistazo, sin perder acceso al texto completo ni afectar el mecanismo de filtros
existente.

## Requirements

### Requirement: Checkbox de vista reducida independiente de los filtros
El formulario `abm/misTicketsInterno` SHALL mostrar un control checkbox `chk_modo_reducido`
(`COD_TIPO_CONTROL` 2) dentro de `CONTROL_FORM_17042222`, ubicado inmediatamente después de
`filtro-fecha-hasta` (`17042266`). Este control SHALL mantenerse desacoplado del mecanismo de
filtros descrito en `misTicketsInterno/filtros-siempre-visibles`: no SHALL sumar al contador de
filtros activos de `BTN_LIMPIAR` (`17042224`), y presionar `BTN_LIMPIAR` NOT SHALL modificar su
estado tildado/destildado.

#### Scenario: Limpiar filtros no afecta el checkbox
- **WHEN** el usuario tilda `chk_modo_reducido` y luego presiona `BTN_LIMPIAR`
- **THEN** `chk_modo_reducido` permanece tildado y el contador de filtros activos de
  `BTN_LIMPIAR` no lo contempla

### Requirement: Modo normal sin cambios
Con `chk_modo_reducido` destildado, `GRID_MISTICKETS` SHALL renderizar todas sus columnas
exactamente como lo hace hoy el bloque que arma `resultados` en
`eventos/170421179-FORM_SCRIPTS.js` antes de `FuncionesGrillas.llenarGrillaConPost`.

#### Scenario: Checkbox destildado por defecto
- **WHEN** se carga `abm/misTicketsInterno` y el usuario no tildó `chk_modo_reducido`
- **THEN** la columna `CONTROL_GRID_17042216_1` muestra `#T-<numero>`, `CONTROL_GRID_17042216_12`
  muestra el ícono `icon-calendar` junto al texto de agenda, y `CONTROL_GRID_17042216_6` muestra el
  prefijo "hace" en el texto de `tiempoTranscurrido(...)`

### Requirement: Formato compacto de columna NRO en modo reducido
Con `chk_modo_reducido` tildado, la columna `CONTROL_GRID_17042216_1` (campo `COD_RECLAMO`) SHALL
mostrar únicamente el número de ticket, sin el prefijo `#T-`.

#### Scenario: NRO sin prefijo en modo reducido
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene `COD_RECLAMO` = 123
- **THEN** la columna `NRO` muestra `123`

### Requirement: Truncado con tooltip en columnas de texto largo
Con `chk_modo_reducido` tildado, las columnas `CONTROL_GRID_17042216_2` (`ASUNTO`),
`CONTROL_GRID_17042216_10` (`CLIENTE`), `CONTROL_GRID_17042216_11` (`RESPONSABLE`) y
`CONTROL_GRID_17042216_12` (`AGENDA`) SHALL truncar su texto con "..." cuando supera un ancho
máximo relativo al viewport (unidades `vw`, no píxeles fijos — ver design.md, corrección
post-implementación: `%` relativo a la celda resultó un no-op porque esta grilla no acota el ancho
de sus columnas). Cuando el texto de una celda está truncado, el sistema SHALL habilitar un
tooltip/popover Bootstrap (mismo mecanismo `data-bs-toggle="tooltip"` usado en
`CONTROL_FORM_17042217`) que muestre el texto completo al pasar el cursor por encima.

#### Scenario: Texto truncado muestra tooltip con el valor completo
- **WHEN** `chk_modo_reducido` está tildado y el texto de `ASUNTO` supera el ancho máximo en `vw`
  definido para esa columna
- **THEN** la celda muestra el texto truncado terminado en "..." y, al pasar el cursor por
  encima, un tooltip Bootstrap muestra el texto completo sin truncar

#### Scenario: El truncado no rompe el layout responsive al abrir/cerrar el sidebar
- **WHEN** `chk_modo_reducido` está tildado y el usuario abre o cierra el sidebar del sistema
- **THEN** el truncado de `ASUNTO`, `CLIENTE`, `RESPONSABLE` y `AGENDA` sigue aplicándose (ancho
  máximo en `vw`, relativo al viewport, no a la celda) y la tabla no rompe su layout responsive

### Requirement: Columna AGENDA sin ícono en modo reducido
Con `chk_modo_reducido` tildado, la columna `CONTROL_GRID_17042216_12` (`AGENDA`) SHALL ocultar el
ícono `icon-calendar` que antecede al texto de la última agenda, manteniendo el mismo layout de 2
líneas (evento + fecha) que el modo normal, cada línea truncada por separado y con un único
tooltip combinado (evento + fecha) en el contenedor de ambas líneas. Pese a ocultar el ícono, el dot
de pertenencia al usuario actual (ver `misTicketsInterno/listado-agenda-tickets` — Requirement: Dot
de pertenencia al usuario actual sobre el ícono de agenda) SHALL seguir mostrándose con los mismos 3
estados (azul / morado / sin dot) y el mismo tooltip, posicionado a la izquierda de las 2 líneas de
texto y centrado verticalmente respecto a ellas.

#### Scenario: Agenda sin ícono en modo reducido
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene una agenda asociada
- **THEN** la columna `AGENDA` muestra el evento y la fecha en 2 líneas (cada una truncada si
  corresponde) sin el ícono `icon-calendar`, y al pasar el cursor por encima de cualquiera de las 2
  líneas un tooltip Bootstrap muestra el texto completo de ambas

#### Scenario: Dot visible en modo reducido para agenda propia
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene una agenda cuyo `AGENDA_COD_USUARIO`
  es el del usuario actual
- **THEN** el dot (azul, o morado si además vence hoy) se muestra a la izquierda de las 2 líneas de
  texto, centrado verticalmente, igual que en modo normal, aunque el ícono `icon-calendar` esté
  oculto

#### Scenario: Sin dot en modo reducido para agenda ajena
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene una agenda cuyo `AGENDA_COD_USUARIO`
  no es el del usuario actual
- **THEN** no se muestra ningún dot en esa fila

### Requirement: Columna ACTUALIZADO sin prefijo "hace" en modo reducido
Con `chk_modo_reducido` tildado, la columna `CONTROL_GRID_17042216_6` (`ULTIMA_ACTUALIZACION`)
SHALL mostrar el resultado de `tiempoTranscurrido(...)` sin el prefijo "hace".

#### Scenario: Fecha relativa sin prefijo
- **WHEN** `chk_modo_reducido` está tildado y `tiempoTranscurrido(...)` devolvería "hace 2 días" en
  modo normal
- **THEN** la columna `ACTUALIZADO` muestra "2 días"

### Requirement: Valores "SIN ASIGNADO" se muestran como "-" en modo reducido
Con `chk_modo_reducido` tildado, cualquier columna cuyo valor en modo normal sea "SIN ASIGNADO"
(`RESPONSABLE`, `CLIENTE`, `AGENDA`, `TIPO_SISTEMA`/`CONTROL_GRID_17042216_3` y
`PRIORIDAD`/`CONTROL_GRID_17042216_4`) SHALL mostrarse como "-".

#### Scenario: Responsable sin asignar en modo reducido
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene `RESPONSABLE` sin asignar (valor "SIN
  ASIGNADO" en modo normal)
- **THEN** la columna `RESPONSABLE` muestra "-"

#### Scenario: Tipo y prioridad sin asignar en modo reducido
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene `TIPO_SISTEMA` y/o `PRIORIDAD` sin
  asignar (valor "SIN ASIGNADO" en modo normal)
- **THEN** las columnas `TIPO` y `PRIORIDAD` muestran "-"
