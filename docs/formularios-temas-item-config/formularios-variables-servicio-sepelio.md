# Formulario de servicio de sepelio: variables, prellenado y guardado

Este documento explica la arquitectura del sistema de formularios dinámicos usado en
[js/formulario_servicio_sepelios/scripts.js](../js/formulario_servicio_sepelios/scripts.js),
y documenta una serie de bugs de aislamiento de datos entre servicios encontrados y
corregidos (cross-contamination: un servicio terminaba mostrando/pisando datos de otro).

## Qué es este formulario

Formulario dinámico y configurable (checklist) asociado a un `SERVICIO_SEPELIO`. Se arma
en base a una plantilla (`COD_FORMULARIO`) que define qué "temas" e "ítems" tiene, y cada
ítem puede tener una variable asociada que se **prellena automáticamente** con datos ya
existentes del servicio/contrato/extinto (para no tener que tipearlos de nuevo), o puede
ser un campo libre que el usuario completa a mano.

## Las dos capas de persistencia (no confundir una con la otra)

Este es el punto más importante para entender el sistema, y la fuente de la confusión que
llevó a varias horas de debugging: hay **dos sistemas de guardado completamente
independientes**, que parecen relacionados pero no comparten código de lectura ni de
escritura.

### Capa 1: Prellenado automático (`VARIABLES_FORMATOS`)

- Es un **cache de una sola generación**, efímero por diseño (aunque en la práctica nunca
  se limpia — ver "Pendientes" más abajo).
- Cada vez que se abre/regenera un formulario que todavía no fue guardado, se pide un
  número nuevo (`NUM_SOLICITUD_FORMATO`, via `GEN_ID(GEN_NUM_SOLICITUD_FORMATO,1)` en
  `Get_ID_Variables`), y se recorren los procedures `DATOSF_*` (`DATOSF_SERVICIO_SEPELIO`,
  `DATOSF_CONTRATOS`, `DATOSF_SERVICIO_EXTINTO`, `DATOSF_PROPUESTA`, `DATOSF_INHUMADOS`,
  `DATOSF_COTITULARES`, `DATOSF_CREDITOS`, `DATOSF_CONFIG_CUOPER`, `DATOSF_CLIENTE`, etc.)
  que van llenando `VARIABLES_FORMATOS` variable por variable, vía `SETVAR_FORMATO_CARACTER`
  / `_NUMERICO` / `_ENTERO` / `_FECHA` / `_HORA` / `_FECHA_HORA` / `_NUEVO` / `_BOOLEANO`.
- Se lee con `PROC_GET_VALORES_VARIABLE(MACRO_ENTRA, NUM_SOLICITUD_FORMATO)` — usado por
  `cargarVariables()` en el JS para llenar la pantalla la primera vez.
- También lo usa el sistema de emisión de cartas (`EMITIR_FORMATO_CARTA`,
  `EMITIR_FORMATO_CARTA_PROPUESTA`, `REEMPLAZAR_VARIABLE_FORMATO`) para reemplazar macros
  tipo `[NOMBRE_VARIABLE]` en el texto de una carta/contrato.
- **Una vez que el usuario guarda el formulario, esta capa deja de importar** — nadie
  vuelve a leerla para ese registro.

### Capa 2: Respuestas guardadas (`HIST_FORM_TEMAS_ITEMS_TEMAS` + `SERVICIOS_SEPELIOS_HIST_FORM`)

- Es el **guardado real y permanente** del checklist, tal como quedó completado por el
  usuario (incluye tanto los campos prellenados por variable como los que el usuario tipeó
  a mano).
- `HIST_FORM_TEMAS_ITEMS_TEMAS` guarda el valor de cada ítem-instancia. PK:
  `COD_HIST_FORMULARIO_TEMA_ITEM` (surrogate, generado por `GEN_ID`).
- `SERVICIOS_SEPELIOS_HIST_FORM` es la tabla puente que asocia
  `COD_FORM_HIST_SERV_SEP` (la instancia de formulario de un servicio puntual) con las
  filas de `HIST_FORM_TEMAS_ITEMS_TEMAS` que le pertenecen. PK compuesta:
  `(COD_FORM_HIST_SERV_SEP, COD_HIST_FORMULARIO_TEMA_ITEM)`.
- Se escribe con `PROC_SET_VALORFORMSERVSEP` (el "guardar" del checklist, se llama una vez
  por cada ítem tocado).
- Se lee con `PROC_GET_RESP_FORM_HIST_SERVSEP` (via `Get_Resp_Form_Ser_Sep` en el JS) —
  scoped por `COD_FORM_HIST_SERV_SEP`. Esta consulta **no toca `VARIABLES_FORMATOS` para
  nada**.
- Un `COD_FORM_HIST_SERV_SEP` se crea con `PROC_INS_FORMULARIO_SERV_SEPEL` cuando se genera
  el formulario de un servicio por primera vez.

### Flujo end-to-end (resumen)

```
Servicio nuevo, formulario nunca guardado
  -> Get_ID_Variables()                          [NUM_SOLICITUD_FORMATO nuevo]
  -> Insertar_Datos_Variables_Sep(...)            -> DATOSF_SERVICIO_SEPELIO -> SETVAR_FORMATO_*
  -> Insertar_Datos_Variables_Contratos(...)      -> DATOSF_CONTRATOS       -> SETVAR_FORMATO_*
  -> cargarVariables(NUM_SOLICITUD_FORMATO)       -> PROC_GET_VALORES_VARIABLE  (lee VARIABLES_FORMATOS)
  -> [usuario completa/edita el checklist en pantalla]
  -> por cada ítem tocado: PROC_SET_VALORFORMSERVSEP(COD_FORM_HIST_SERV_SEP, COD_ITEM_TEMA, valor, ...)
     -> escribe HIST_FORM_TEMAS_ITEMS_TEMAS + SERVICIOS_SEPELIOS_HIST_FORM

Formulario ya guardado, se vuelve a consultar
  -> Get_Resp_Form_Ser_Sep(COD_FORM_HIST_SERV_SEP) -> PROC_GET_RESP_FORM_HIST_SERVSEP
     (lee HIST_FORM_TEMAS_ITEMS_TEMAS, VARIABLES_FORMATOS ya no se usa para este registro)
```

## Bugs encontrados y corregidos

Los tres bugs de fondo tenían la misma forma: una fila que debía ser exclusiva de una
combinación de claves terminaba siendo compartida/reutilizada entre servicios (o entre dos
apariciones del mismo ítem), por una definición de clave/join incompleta.

### 1. `VARIABLES_FORMATOS` — PK incompleta (capa de prellenado)

**Archivo:** [sql/tablaVariablesFormatos.sql](../sql/tablaVariablesFormatos.sql)

La PK era solo `COD_VARIABLE`, cuando la tabla necesita una fila por
`(COD_VARIABLE, NUM_SOLICITUD_FORMATO)` — una por cada generación de cualquier formulario
del sistema completo (no solo sepelios). Con la PK vieja, solo podía existir **una fila por
variable en toda la base**, así que cualquier generación de cualquier servicio pisaba el
valor de cualquier otra.

**Fix:**
- [sql/ALTER_PK_VARIABLES_FORMATOS.sql](../sql/ALTER_PK_VARIABLES_FORMATOS.sql) — amplía la
  PK a `(COD_VARIABLE, NUM_SOLICITUD_FORMATO)`.
- [sql/RECOMPILAR_SETVAR_FORMATO.sql](../sql/RECOMPILAR_SETVAR_FORMATO.sql) — recompila los
  8 `SETVAR_FORMATO_*` agregando `MATCHING (COD_VARIABLE, NUM_SOLICITUD_FORMATO)` explícito.

**Gotcha de Firebird a tener en cuenta a futuro:** `UPDATE OR INSERT` sin `MATCHING`
explícito resuelve qué columnas usar para el match **en el momento en que el procedure se
compila** (PREPARE), usando la PK vigente en ese momento — queda "horneado" en el BLR
compilado. Cambiar la PK de una tabla con `ALTER TABLE` **no actualiza los procedures ya
compilados**; hay que recompilarlos (`CREATE OR ALTER` de nuevo, aunque el cuerpo no
cambie) para que tomen la PK nueva. Por eso agregamos `MATCHING` explícito: así no depende
de que alguien se acuerde de recompilar si la PK vuelve a cambiar en el futuro.

**Auditoría:** se revisaron los 15 procedures que tocan `VARIABLES_FORMATOS`
(`SETVAR_FORMATO_CARACTER/ENTERO/NUMERICO/FECHA/HORA/FECHA_HORA/NUEVO/BOOLEANO`,
`PROC_GET_VALORES_VARIABLE`, `PROC_GET_VALOR_VARIABLE`, `REEMPLAZAR_VARIABLE_FORMATO`,
`PROC_BLANQUEAR_VARIABLES_NA`, `EMITIR_FORMATO_CARTA`, `EMITIR_FORMATO_CARTA_PROPUESTA`,
`PROC_COPIAR_VARIABLES_FORMATO`) — todos ya asumían la PK compuesta como diseño correcto,
ninguno necesitó cambios de código.

### 2. `PROC_SET_VALORFORMSERVSEP` — JOIN tautológico (capa de guardado)

**Archivo:** [sql/PROC_SET_VALORFORMSERVSEP.sql](../sql/PROC_SET_VALORFORMSERVSEP.sql)

Este es el procedure que corre el botón "Guardar" del checklist, una vez por cada ítem.
Antes de insertar, busca si el servicio actual ya tiene una respuesta guardada para ese
ítem (para hacer UPDATE en vez de INSERT). La condición del JOIN tenía un typo:

```sql
-- ANTES (bug): compara la columna contra si misma, siempre verdadero
inner join SERVICIOS_SEPELIOS_HIST_FORM s on
  s.COD_HIST_FORMULARIO_TEMA_ITEM = s.COD_HIST_FORMULARIO_TEMA_ITEM and
  s.COD_FORM_HIST_SERV_SEP =  :COD_FORM_HIST_SERV_SEP
```

Como la condición no relaciona de verdad `S` con `H`, el "¿ya existe?" terminaba
encontrando cualquier fila de `HIST_FORM_TEMAS_ITEMS_TEMAS` que matcheara el ítem
(`COD_FORMULARIO` + `COD_ITEM_TEMA` + `COD_SUB_ITEM_TEMA`) de **cualquier servicio**,
siempre que el servicio actual tuviera guardada al menos una respuesta de cualquier otro
ítem. Eso hacía `UPDATE` sobre la fila ajena en vez de crear una nueva — pisando
permanentemente el valor guardado de otro servicio, y dejando ambos servicios apuntando a
la misma fila física para siempre (via `SERVICIOS_SEPELIOS_HIST_FORM`).

**Fix:** `s.COD_HIST_FORMULARIO_TEMA_ITEM = h.COD_HIST_FORMULARIO_TEMA_ITEM` (unir de
verdad la tabla puente con la fila de valor).

### 3. `PROC_SET_VALORFORMSERVSEP` — falta `COD_TEMA` en el match

Mismo procedure, bug relacionado: el WHERE del "¿ya existe?" no incluía `COD_TEMA`. Un
mismo `COD_ITEM_TEMA` puede estar configurado para aparecer en más de un `COD_TEMA` dentro
del mismo `COD_FORMULARIO` (dos ítems distintos en el checklist que apuntan a la misma
variable/ítem base). Sin `COD_TEMA` en el match, la segunda aparición se confundía con la
primera y las pisaba entre sí dentro del **mismo** servicio (una quedaba con el valor
correcto, la otra vacía o con el valor de la primera).

**Fix:** agregar `and coalesce(h.COD_TEMA,-1) = coalesce(:COD_TEMA,-1)` al WHERE.

## Cómo diagnosticar este tipo de bug a futuro

1. **Determinar en qué capa está el problema.** ¿El formulario ya fue guardado para ese
   servicio (`SELECT * FROM SERVICIOS_SEPELIOS_HIST_FORM WHERE COD_FORM_HIST_SERV_SEP = X`
   devuelve filas)? Si sí, el dato que ves viene de la Capa 2 (guardado real) — cualquier
   fix del lado de `VARIABLES_FORMATOS` es irrelevante para ese registro. Si no, estás
   viendo la Capa 1 (prellenado).
2. **Para rastrear un valor en `VARIABLES_FORMATOS`:** conseguir el `NUM_SOLICITUD_FORMATO`
   real de la generación (loguea por consola en `Get_ID_Variables`, ver
   [scripts.js](../js/formulario_servicio_sepelios/scripts.js) línea ~363), y comparar
   contra lo que hay en la tabla:
   ```sql
   SELECT NUM_SOLICITUD_FORMATO, VALOR_CARACTER
   FROM VARIABLES_FORMATOS
   WHERE COD_VARIABLE = (SELECT COD_VARIABLE FROM VARIABLES WHERE MACRO = 'LA_MACRO')
   ORDER BY NUM_SOLICITUD_FORMATO DESC;
   ```
3. **Para rastrear un valor en `HIST_FORM_TEMAS_ITEMS_TEMAS`:** buscar por
   `COD_FORM_HIST_SERV_SEP` via `SERVICIOS_SEPELIOS_HIST_FORM`, y fijarse si el
   `COD_HIST_FORMULARIO_TEMA_ITEM` en cuestión también aparece asociado a otro
   `COD_FORM_HIST_SERV_SEP` (eso confirmaría que la fila está compartida entre servicios).

## Pendiente (no resuelto todavía)

- **Lecturas sin scope en `DATOSF_CONTRATOS.sql`** (macros `CLIMEDIO`, `COTRESPAGO`,
  `TITULARPAR`/`RESPOTITU`): leen directo de la tabla catálogo `VARIABLES.VALOR_CARACTER`
  (un campo global, no por solicitud) en vez de `VARIABLES_FORMATOS` scoped por
  `NUM_SOLICITUD_FORMATO`. No se llegó a confirmar si esto se reproduce en la práctica (el
  campo catálogo no parece tener ningún otro escritor conocido), pero es un anti-patrón que
  conviene corregir.
- **Crecimiento sin límite de `VARIABLES_FORMATOS`**: nada borra filas viejas. Como
  `NUM_SOLICITUD_FORMATO` sale de un generador que se usa para todos los formatos/cartas
  del sistema (no solo sepelios), la tabla crece para siempre. Falta decidir una estrategia
  (borrado explícito al consumir, columna de fecha + job periódico, o ambas — ver
  `PROC_COPIAR_VARIABLES_FORMATO` como precedente de que sí se espera manipular filas por
  `NUM_SOLICITUD_FORMATO` puntualmente).
- **Posibles `MACRO` duplicados en la tabla catálogo `VARIABLES`**: `MACRO` no tiene
  constraint UNIQUE. Si hay duplicados, `SELECT FIRST 1 COD_VARIABLE FROM VARIABLES WHERE
  MACRO = :MACRO` (usado en los 8 `SETVAR_FORMATO_*`) resuelve de forma no determinística a
  uno de los dos. Chequeo pendiente:
  ```sql
  SELECT MACRO, COUNT(*) FROM VARIABLES GROUP BY MACRO HAVING COUNT(*) > 1;
  ```
- **Auditoría incompleta de `DATOSF_*`**: no se revisaron `DATOSF_PROPUESTA`,
  `DATOSF_INHUMADOS`, `DATOSF_COTITULARES`, `DATOSF_CREDITOS`, `DATOSF_CONFIG_CUOPER`,
  `DATOSF_CLIENTE` en busca del mismo anti-patrón de lectura sin scope encontrado en
  `DATOSF_CONTRATOS.sql`.

## Archivos de esta corrección

- [sql/ALTER_PK_VARIABLES_FORMATOS.sql](../sql/ALTER_PK_VARIABLES_FORMATOS.sql)
- [sql/RECOMPILAR_SETVAR_FORMATO.sql](../sql/RECOMPILAR_SETVAR_FORMATO.sql)
- [sql/PROC_SET_VALORFORMSERVSEP.sql](../sql/PROC_SET_VALORFORMSERVSEP.sql) (editado in-place)
