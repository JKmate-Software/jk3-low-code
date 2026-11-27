# encuesta-conformidad-servicio Specification

## Purpose

Permite relevar la conformidad del cliente con un servicio de sepelio ya prestado, mediante una
plantilla de checklist dinámico (temas/preguntas cerradas y abiertas) reutilizando el motor de
formularios de `formulario_servicio_sepelios` / `generador_automatico_formularios`.

## Requirements

### Requirement: Plantilla de encuesta de conformidad disponible para servicios de sepelio
El sistema SHALL exponer una plantilla de formulario `CONFORMIDAD DEL SERVICIO` (macro
`CONFSERV`) en `FORMULARIO_TEMA_ITEMS_CONFIG` con `INCLUIR_SERVICIOS_SEPELIOS = 1`, de forma que
pueda seleccionarse desde `formulario_servicio_sepelios` para cualquier `SERVICIO_SEPELIO`, igual
que el resto de los checklists de servicio.

#### Scenario: La plantilla aparece disponible para un servicio de sepelio
- **WHEN** se consulta `PROC_GET_FORMULARIOS_SEPELIO` (o se lista el catálogo de formularios
  disponibles para un `SERVICIO_SEPELIO`)
- **THEN** la plantilla `CONFSERV` ("CONFORMIDAD DEL SERVICIO") aparece entre las opciones
  disponibles para agregar al servicio

#### Scenario: La encuesta no se adjunta sola a un servicio nuevo
- **WHEN** se crea un `SERVICIO_SEPELIO` nuevo
- **THEN** no se genera automáticamente una fila en `FORMULARIOS_SERV_SEPEL` para `COD_FORMULARIO`
  = el de `CONFSERV` (`POR_DEFECTO_SERV_SEP = 0`); debe agregarse manualmente cuando corresponda
  hacer el seguimiento de conformidad

### Requirement: Preguntas de escala reutilizan el catálogo de escalas de respuesta cerrada
Toda pregunta de la encuesta que use una escala de opciones fijas (satisfacción de 5 niveles, o
Sí/Parcialmente/No) SHALL configurarse como `ITEMS_TEMAS.TIPO = 'Menu'` con `DATASET` apuntando a
`ESCALAS_RESPUESTA_CERRADA_OPC` filtrado por `COD_ESCALA`, en vez de repetir las opciones como SQL
literal en cada ítem.

#### Scenario: Guardar una respuesta de escala numera el valor para reporting
- **WHEN** el usuario completa en pantalla una pregunta `TIPO='Menu'` de esta encuesta (ej.
  "¿Cómo fue la atención recibida al momento de solicitar la asistencia?") y presiona "Guardar"
  (dispara `FRAMEFORMGEN_guardarResultados` → `PROC_SET_VALORFORMSERVSEP`)
- **THEN** `HIST_FORM_TEMAS_ITEMS_TEMAS.VALOR_NUM` queda con el `ORDEN` de la opción elegida en
  `ESCALAS_RESPUESTA_CERRADA_OPC` (1 a 5, o 1 a 3) y `VALOR_CHAR` con su descripción textual

#### Scenario: Cambiar el texto de una opción de escala no requiere tocar cada pregunta
- **WHEN** se actualiza la `DESCRIPCION` de una fila de `ESCALAS_RESPUESTA_CERRADA_OPC` (ej.
  cambiar "Buena" por "Aceptable" en `COD_ESCALA = 1`)
- **THEN** todas las preguntas de esta encuesta que usan esa escala reflejan el nuevo texto sin
  modificar su `ITEMS_TEMAS.DATASET`

### Requirement: Cobertura completa de categorías de conformidad del servicio
La plantilla `CONFSERV` SHALL incluir, en este orden, los 10 temas/preguntas relevados con el
cliente: Primer contacto, Información y cobertura, Trato y respeto, Choferes, Personal de sala,
Limpieza y Mantenimiento, Acompañamiento, Inconvenientes, Mejora y Destacado — los primeros 6 de
tipo `Menu` contra el catálogo de escalas, "Inconvenientes" de tipo `Lógico`, y "Mejora"/"Destacado"
de tipo `Memo` (texto libre).

#### Scenario: Se guarda una respuesta libre de texto largo
- **WHEN** el usuario completa el ítem `Memo` de "Mejora" o "Destacado" con un comentario extenso
- **THEN** `PROC_GET_RESP_FORM_HIST_SERVSEP` devuelve ese texto completo para ese
  `COD_FORM_HIST_SERV_SEP` sin truncar (`HIST_FORM_TEMAS_ITEMS_TEMAS.VALOR_CHAR` es `BLOB SUB_TYPE
  TEXT`)
