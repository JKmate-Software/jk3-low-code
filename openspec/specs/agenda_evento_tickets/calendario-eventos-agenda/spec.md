# agenda_evento_tickets/calendario-eventos-agenda Specification

## Purpose

Define qué eventos muestra el calendario `#calendar` de la agenda del portal de tickets según el rango
visible y la agenda (o usuario cliente) activa, y cómo se titula el período mostrado.

## Requirements

### Requirement: Recarga de eventos al cambiar el rango visible
El calendario `#calendar` SHALL pedir y mostrar los eventos del rango visible cada vez que ese rango
cambie, ya sea por las flechas `linkAnterior`/`linkSiguiente` o por los botones `ButtonMonth`
(Mensual), `ButtonWeek` (Semanal) y `ButtonDay` (Diario). El rango enviado SHALL ser
`FECHA_DESDE` = primer día visible y `FECHA_HASTA` = último día visible (formato `AAAA-MM-DD`).
Para un usuario interno SHALL usar `PROC_GET_EVTOS_X_USUARIO` con `PCOD_USUARIO`/`PCOD_AGENDA` de la
agenda seleccionada en `GRIDAGENDAS`; para un usuario cliente (`PROC_GET_CLIENTES_USUARIO` devuelve
filas) SHALL usar `PROC_GET_EVTOS_X_USU_CLIENTE` con `P_COD_USUARIO`.

#### Scenario: Avanzar una semana
- **WHEN** un usuario interno con la agenda "Guerra Carolina" seleccionada en `GRIDAGENDAS` está en la
  vista Semanal del 28/9 al 4/10 y hace clic en `linkSiguiente`
- **THEN** el calendario muestra la semana del 5/10 al 11/10 con los eventos que devuelve
  `PROC_GET_EVTOS_X_USUARIO` para esa agenda con `FECHA_DESDE` 2026-10-05 y `FECHA_HASTA` 2026-10-11,
  y no muestra eventos de la semana anterior

#### Scenario: Retroceder un período
- **WHEN** el usuario hace clic en `linkAnterior` en cualquier vista
- **THEN** el calendario muestra los eventos del período anterior pedidos con su propio rango

#### Scenario: Cambiar a vista Mensual
- **WHEN** el usuario está en la vista Semanal y hace clic en `ButtonMonth`
- **THEN** el calendario muestra el mes con los eventos de todo el rango visible del mes (incluidos los
  días de meses vecinos que se ven en la grilla)

#### Scenario: Cambiar a vista Diaria
- **WHEN** el usuario hace clic en `ButtonDay`
- **THEN** el calendario muestra solo los eventos de ese día, pedidos con `FECHA_DESDE` = `FECHA_HASTA`
  = ese día

#### Scenario: Usuario cliente navegando
- **WHEN** un usuario cliente (sin panel de agendas) navega con las flechas o cambia de vista
- **THEN** el calendario muestra los eventos del nuevo rango que devuelve
  `PROC_GET_EVTOS_X_USU_CLIENTE` para ese usuario

#### Scenario: Sin agenda seleccionada
- **WHEN** un usuario interno no tiene ninguna fila seleccionada en `GRIDAGENDAS` y navega o cambia de
  vista
- **THEN** el calendario queda sin eventos y no se invoca `PROC_GET_EVTOS_X_USUARIO`

### Requirement: Se muestran solo los eventos del rango vigente
Ante varios cambios de rango seguidos, el calendario SHALL mostrar únicamente los eventos del último
rango visible, aunque las respuestas de pedidos anteriores lleguen después. Cada recarga SHALL
reemplazar los eventos mostrados, sin duplicarlos.

#### Scenario: Clics rápidos en las flechas
- **WHEN** el usuario hace clic tres veces seguidas en `linkSiguiente` sin esperar las respuestas
- **THEN** al terminar de llegar las respuestas el calendario muestra solo los eventos del tercer
  período, cada uno una sola vez

### Requirement: Disparadores existentes de recarga se mantienen
El calendario SHALL volver a pedir los eventos del rango visible al seleccionar o deseleccionar una
agenda en `GRIDAGENDAS` (evento `GRIDAGENDAS_SELECCIONFILA`), al resolverse la identidad del usuario
en la carga inicial, al grabar un evento (`PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` +
`PROC_INS_EVENTO_ASISTENTES`) y al finalizarlo (`PROC_FINALIZAR_EVENTO`).

#### Scenario: Cambio de agenda después de navegar
- **WHEN** el usuario avanzó a la semana del 5/10 y selecciona otra agenda en `GRIDAGENDAS`
- **THEN** el calendario muestra los eventos de la nueva agenda para la semana del 5/10 (no la semana
  inicial)

#### Scenario: Deseleccionar la agenda
- **WHEN** el usuario deselecciona la fila de agenda activa en `GRIDAGENDAS`
- **THEN** el calendario queda sin eventos

#### Scenario: Grabar un evento en otro período
- **WHEN** el usuario navegó a otro mes y graba un evento nuevo desde `btnGuardarEvento`
- **THEN** el calendario sigue en ese mes y muestra el evento recién grabado junto con los demás del
  rango

### Requirement: Título del período visible
El título `#dia_actual` SHALL reflejar el período visible después de cualquier navegación o cambio de
vista: mes y año (ej. "octubre 2026") en las vistas Mensual y Semanal, y el día completo
(ej. "jueves 1 de octubre de 2026") en la vista Diaria.

#### Scenario: Cambio de vista actualiza el título
- **WHEN** el usuario está en la vista Semanal de octubre 2026 y hace clic en `ButtonDay`
- **THEN** `#dia_actual` muestra el día visible en formato largo

#### Scenario: Volver a vista Mensual
- **WHEN** el usuario está en la vista Diaria y hace clic en `ButtonMonth`
- **THEN** `#dia_actual` muestra mes y año del mes visible
