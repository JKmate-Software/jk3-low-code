## Purpose

Guardar con nombre la selección de filas de una grilla (hoy, los tipos de comprobante que se consideran egreso en
`abm/informe_egresos_motivo`) para volver a usarla, compartida entre todos los usuarios.

## ADDED Requirements

### Requirement: Grilla de tipos de comprobante
`GRILLA_TIPOS_COMP` es una SELGRID con multiselección. SHALL listar los tipos de comprobante que devuelve
`PROC_LIST_TIPOS_COMP_EGRESOS`:
- Tipos con al menos un movimiento en `MOVIMIENTOS_FONDOS`, de todas las empresas.
- Sin los de categoría "Reversión de fondos".
- Columnas `DESCRIPCION`, `CATEGORIA` y `EMPRESA`, ordenadas por categoría y descripción.

Sin selección guardada cargada, la grilla MUST arrancar sin ninguna fila marcada.

#### Scenario: Apertura del formulario
- **WHEN** se abre `abm/informe_egresos_motivo`
- **THEN** `GRILLA_TIPOS_COMP` muestra los tipos de comprobante de fondos sin ninguna fila marcada y `SEL_SELECCION`
  queda vacío

### Requirement: Vista de tipos seleccionados
Junto a `GRILLA_TIPOS_COMP`, el check `CHK_SOLO_SELECCIONADOS` ("Mostrar solo seleccionados"), al marcarlo,
SHALL dejar en la grilla solo las filas marcadas. Al desmarcarlo, vuelven todas las filas y se conservan las marcas.

La vista MUST NOT cambiar qué tipos se usan en `BTN_BUSCAR`, `BTN_GUARDAR_SELECCION` o `BTN_GUARDAR_COMO`.

#### Scenario: Ver solo los seleccionados
- **WHEN** hay 3 tipos marcados entre 148 y el usuario marca `CHK_SOLO_SELECCIONADOS`
- **THEN** `GRILLA_TIPOS_COMP` muestra solo esas 3 filas, marcadas, y al desmarcar el check vuelven las 148 con
  las mismas 3 marcadas

### Requirement: Cargar una selección guardada
`SEL_SELECCION` es un SELECT AJAX. SHALL ofrecer las selecciones de `GRILLA_SELECCIONES` del formulario y el
control `GRILLA_TIPOS_COMP`, que devuelve `PROC_LIST_GRILLA_SELECCIONES`, de cualquier usuario.

Al elegir una, `GRILLA_TIPOS_COMP` MUST quedar marcada exactamente con los tipos guardados en
`DET_GRILLA_SELECCIONES` para esa selección. Al vaciar `SEL_SELECCION`, la grilla se desmarca entera.

#### Scenario: Cargar una selección de otro usuario
- **WHEN** el usuario B elige en `SEL_SELECCION` la selección "Tipos de egreso" que creó el usuario A
- **THEN** `GRILLA_TIPOS_COMP` queda marcada con los mismos tipos de comprobante que guardó A

#### Scenario: Usar una selección modificada sin guardarla
- **WHEN** el usuario carga una selección, desmarca un tipo y presiona `BTN_BUSCAR` sin guardar
- **THEN** el listado usa los tipos marcados en pantalla, sin el tipo desmarcado, y la selección guardada sigue
  igual en `DET_GRILLA_SELECCIONES`

### Requirement: Guardar como selección nueva
`BTN_GUARDAR_COMO` SHALL crear una selección nueva con `PROC_INS_GRILLA_SELECCION`:
- Con el nombre de `NOMBRE_SELECCION` y los tipos marcados en `GRILLA_TIPOS_COMP`.
- Registra en `GRILLA_SELECCIONES` el formulario, el control, el usuario que la crea (`COD_USUARIO_CREA`) y la
  fecha y hora de alta.
- Al terminar, la deja cargada en `SEL_SELECCION`.

MUST rechazarse con `RESULTADO = 0` en tres casos:
- Nombre vacío.
- Ya existe una selección con el mismo nombre (sin distinguir mayúsculas) para ese formulario y control.
- No hay ninguna fila marcada.

#### Scenario: Guardar como con datos válidos
- **WHEN** el usuario marca tres tipos, escribe "Tipos de egreso" en `NOMBRE_SELECCION` y presiona `BTN_GUARDAR_COMO`
- **THEN** se crea una fila en `GRILLA_SELECCIONES` con ese nombre y su `COD_USUARIO_CREA`, tres filas en
  `DET_GRILLA_SELECCIONES`, y `SEL_SELECCION` muestra "Tipos de egreso"

#### Scenario: Nombre repetido
- **WHEN** ya existe "Tipos de egreso" para ese formulario y control, y el usuario usa `BTN_GUARDAR_COMO` con
  "tipos de egreso"
- **THEN** `PROC_INS_GRILLA_SELECCION` devuelve `RESULTADO = 0` con el mensaje de nombre repetido y no crea nada

#### Scenario: Nombre vacío o sin filas marcadas
- **WHEN** el usuario presiona `BTN_GUARDAR_COMO` con `NOMBRE_SELECCION` vacío o sin filas marcadas
- **THEN** `PROC_INS_GRILLA_SELECCION` devuelve `RESULTADO = 0` con el mensaje correspondiente y no crea nada

### Requirement: Guardar sobre la selección cargada
`BTN_GUARDAR` SHALL reemplazar, con `PROC_MOD_GRILLA_SELECCION`, los tipos de la selección cargada en
`SEL_SELECCION` por los marcados en `GRILLA_TIPOS_COMP`:
- Lo puede hacer cualquier usuario.
- Conserva el nombre y `COD_USUARIO_CREA`.
- Registra `COD_USUARIO_MODIFICA` y la fecha y hora de modificación.

MUST rechazarse con `RESULTADO = 0` si no hay selección cargada o si no hay ninguna fila marcada. No existe la
opción de eliminar una selección.

#### Scenario: Guardar cambios de otro usuario
- **WHEN** el usuario B carga "Tipos de egreso" (creada por A), marca un tipo más y presiona `BTN_GUARDAR`
- **THEN** `DET_GRILLA_SELECCIONES` de esa selección queda con los tipos marcados, `COD_USUARIO_CREA` sigue siendo
  A y `COD_USUARIO_MODIFICA` es B

#### Scenario: Guardar sin selección cargada
- **WHEN** el usuario presiona `BTN_GUARDAR` con `SEL_SELECCION` vacío
- **THEN** el formulario muestra el mensaje de `PROC_MOD_GRILLA_SELECCION` de que hay que cargar una selección o
  usar "Guardar como"
