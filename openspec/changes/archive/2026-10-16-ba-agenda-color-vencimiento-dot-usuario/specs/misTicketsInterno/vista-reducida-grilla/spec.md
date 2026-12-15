## MODIFIED Requirements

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
