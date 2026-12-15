## MODIFIED Requirements

### Requirement: Listado agrupado por manual, módulo y ayuda con indicadores de estado
El control `htmlMisManuales` SHALL reemplazar el listado de cards simples actual por un listado
agrupado en tres niveles: por cada manual (`COD_MANUAL`/`NOMBRE_MANUAL`), un encabezado con
avatar de iniciales y una barra de progreso con el `PORC_MANUAL`; dentro, por cada módulo
(`COD_MODULO`/`NOMBRE_MODULO`), su nombre y el `PORC_MODULO`; dentro de cada módulo, cada ayuda
(`COD_AYUDA_ASISTIDA_JK3`/`NOMBRE_AYUDA`) SHALL mostrarse con un badge de estado
("Completada" si `COMPLETADO = 1`, "Pendiente" en caso contrario) con colores distintos para
cada estado, y el texto de acción "Abrir" (ayuda pendiente) o "Repasar" (ayuda completada). Al
hacer click sobre ese texto de acción, el sistema SHALL disparar la ejecución de la ayuda
asistida real correspondiente a `COD_AYUDA_ASISTIDA_JK3` -- la misma experiencia que tiene el
usuario cuando corre esa ayuda asistida desde el formulario/proceso original. El resto de la
fila de ayuda (fuera del texto de acción) sigue sin ninguna acción real asociada.

#### Scenario: Ayuda completada se distingue visualmente de una pendiente
- **WHEN** una ayuda tiene `COMPLETADO = 1` en la respuesta de `PROC_GET_MANUALES_USUARIO`
- **THEN** se muestra con badge "Completada" y el texto de acción "Repasar", con un color
  distinto al de una ayuda con `COMPLETADO = 0` (que muestra badge "Pendiente" y texto "Abrir")

#### Scenario: Click en el texto de acción abre la ayuda asistida real
- **WHEN** el usuario hace click en el texto "Abrir" de una ayuda pendiente, o "Repasar" de una
  ayuda completada
- **THEN** el sistema ejecuta la ayuda asistida real correspondiente al `COD_AYUDA_ASISTIDA_JK3`
  de esa fila, con la misma experiencia que tiene el usuario al correrla desde el
  formulario/proceso original

#### Scenario: Click sobre una fila de ayuda no navega a ningún lado
- **WHEN** el usuario hace click sobre una fila de ayuda del listado, fuera del texto de acción
  "Abrir"/"Repasar" (por ejemplo, sobre el título, el badge de estado o el círculo)
- **THEN** no se dispara ninguna navegación, apertura de ayuda asistida, ni llamada a
  `WebserviceJKMT.Ejecutar("PROC_INS_PROGRESO_AYUDA", ...)` -- el comportamiento no interactivo
  del resto de la fila se mantiene igual
