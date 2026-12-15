## MODIFIED Requirements

### Requirement: Validación de nombre obligatorio al crear
El modal "Etiquetas" SHALL exigir un nombre no vacío antes de invocar el webservice de alta; si el
campo nombre está vacío, el sistema SHALL mostrar una notificación (`BSNotify`) indicando que el
campo es obligatorio y SHALL NOT invocar el webservice de alta.

El procedure `PROC_INS_ETIQUETA_TAREAS` SHALL rechazar el alta si ya existe, de forma global (sin
importar qué usuario la creó), una etiqueta con el mismo nombre, devolviendo `RESULTADO = 0` y
`MENSAJE_ERROR` descriptivo (contrato `RESULTADO`/`MENSAJE_ERROR` ya vigente en el procedure). Si
`crearEtiquetaPersonal()` recibe esa respuesta, SHALL mostrar el error con `BSNotify` (tipo error) —
no con `BSAlert` — y SHALL NOT dar de alta la etiqueta duplicada.

Al hacer click en `BTN_CREAR_ETIQUETA_CLICK`, el sistema SHALL deshabilitar ese botón de inmediato y
SHALL volver a habilitarlo al recibir la respuesta del webservice de alta (tanto en el callback de
éxito como en el de error), de forma que no pueda dispararse un segundo alta mientras la primera
está en curso.

#### Scenario: Intento de alta sin nombre
- **WHEN** el usuario hace click en "Crear etiqueta" con el input de nombre vacío
- **THEN** se muestra un `BSNotify` de validación y no se ejecuta ninguna llamada al webservice de alta

#### Scenario: Alta con nombre completo
- **WHEN** el usuario completa el nombre y hace click en "Crear etiqueta"
- **THEN** se invoca el webservice de alta con el nombre ingresado

#### Scenario: Alta con nombre ya existente
- **WHEN** el usuario completa el nombre de una etiqueta que ya existe entre todas las etiquetas
  existentes (de cualquier usuario) y hace click en "Crear etiqueta"
- **THEN** `PROC_INS_ETIQUETA_TAREAS` devuelve `RESULTADO = 0` con `MENSAJE_ERROR` descriptivo,
  `crearEtiquetaPersonal()` muestra ese mensaje con `BSNotify` (tipo error) y la etiqueta duplicada
  no se crea

#### Scenario: Alta con nombre ya existente perteneciente a otro usuario
- **WHEN** el usuario completa el nombre de una etiqueta que ya fue creada previamente por otro
  usuario distinto (no entre sus propias etiquetas) y hace click en "Crear etiqueta"
- **THEN** `PROC_INS_ETIQUETA_TAREAS` igualmente devuelve `RESULTADO = 0` con `MENSAJE_ERROR`
  descriptivo, porque la validación de duplicado es global y no se limita a las etiquetas del
  usuario que intenta crearla

#### Scenario: Botón deshabilitado durante la llamada al webservice
- **WHEN** el usuario hace click en `BTN_CREAR_ETIQUETA_CLICK`
- **THEN** el botón queda deshabilitado de inmediato y permanece así hasta que el webservice de alta
  responde

#### Scenario: Botón rehabilitado tras alta exitosa
- **WHEN** el webservice de alta responde con éxito
- **THEN** `BTN_CREAR_ETIQUETA_CLICK` vuelve a habilitarse

#### Scenario: Botón rehabilitado tras error (duplicado, validación o red)
- **WHEN** el webservice de alta responde con un error (nombre duplicado, hexadecimal inválido, u
  otro error de red/servidor)
- **THEN** `BTN_CREAR_ETIQUETA_CLICK` vuelve a habilitarse y no queda bloqueado permanentemente

#### Scenario: Doble click no dispara dos altas
- **WHEN** el usuario hace doble click en `BTN_CREAR_ETIQUETA_CLICK` antes de que responda la primera
  llamada
- **THEN** solo se invoca una vez el webservice de alta, porque el botón ya quedó deshabilitado tras
  el primer click
