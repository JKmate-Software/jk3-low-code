## Context

Ver `proposal.md` - Why para la motivacion. Este documento cubre solo el como.

Estado de base ya verificado (ver proposal - Impact). **Correccion importante sobre un
analisis previo de este mismo change**: se habia asumido que `MODULOS_AYUDAS`,
`PROGRESO_AYUDA` y `HIST_DET_AYUDAS_USUARIOS` no estaban aplicadas y que el draft
(`workspace/manuales.sql`) tenia un bug de FK - ambas cosas eran incorrectas (la busqueda
inicial solo filtro tablas por el termino "MANUAL" y no las encontro). El estado real:

- `MANUALES`, `MODULOS_DE_MANUALES`, `MANUALES_MODULOS`, `MODULOS_AYUDAS`, `PROGRESO_AYUDA` y
  `HIST_DET_AYUDAS_USUARIOS` estan **todas aplicadas**. ABMs existentes en
  `JK3-ADA/Forms/111741575-manuales/` y `JK3-ADA/Forms/111741576-modulos_de_manuales/`.
  Ninguno de los dos tiene spec de OpenSpec previa (se construyeron fuera del flujo).
- `MODULOS_AYUDAS` ya tiene 3 filas de contenido piloto para el modulo "Configuracion
  Inicial" (`COD_MODULO=12`): ayudas "CB Sucursal", "Vendedores Funeraria" y "Tipo Servicio".
  `PROGRESO_AYUDA` y `HIST_DET_AYUDAS_USUARIOS` estan vacias (nadie las uso todavia, logico -
  no hay formulario visor ni logica de progreso enganchada aun).
- `AYUDAS_ASISTIDAS_JK3` y `DET_AYUDAS_ASISTIDAS_JK3` (motor de ayuda asistida existente, 914
  ayudas activas) tienen cada una **dos columnas identificadoras paralelas**:
  `COD_AYUDA_ASISTIDA_JK3` / `COD_DET_AYUDA_ASISTIDA_JK3` (codigo portable de JKmate,
  compartido entre instancias de clientes) y `COD_AYUDA_ASISTIDA_JK3_COD` /
  `COD_DET_AYUDA_ASISTIDA_JK3_COD` (PK local de cada base, generada por trigger/generador).
  Confirmado con el desarrollador: la primera es el codigo de catalogo central, la segunda es
  puramente local. Esto ya se refleja de forma consistente en las tablas aplicadas:
  - `MODULOS_AYUDAS.COD_AYUDA_ASISTIDA_JK3` referencia la columna **portable** (diseño
    correcto: el contenido de un manual es candidato a portarse entre clientes), pero sin FK
    que la respalde localmente - la columna portable no tiene `UNIQUE` declarado hoy (aunque
    en la practica es unica en los 914 registros).
  - `PROGRESO_AYUDA.COD_AYUDA_ASISTIDA_JK3` y
    `HIST_DET_AYUDAS_USUARIOS.COD_DET_AYUDA_ASISTIDA_JK3_COD` referencian la **PK local**, con
    FK real aplicada (`FK_PROGRESO_AYUDA_AYUDA`, `FK_HIST_DET_AYUDAS_USUARIOS2`) - correcto,
    el progreso es dato local de esta instancia.
  - Consecuencia practica: `MODULOS_AYUDAS.COD_AYUDA_ASISTIDA_JK3` y
    `PROGRESO_AYUDA.COD_AYUDA_ASISTIDA_JK3` tienen el mismo nombre de columna pero **no son
    comparables directamente** - un join ingenuo por igualdad de nombre cruzaria mal los
    datos. Hay que puentear por `AYUDAS_ASISTIDAS_JK3` (ver Decisions).

## Goals / Non-Goals

**Goals:**
- Definir el schema corregido de las tablas pendientes y donde vive cada script.
- Definir los SPs/webservices nuevos con naming consistente con `firebird-conventions` /
  `jk3-javascript-conventions`.
- Dejar claro donde se engancha la logica de progreso dentro del motor de ayuda asistida
  existente, sin reimplementar ese motor.

**Non-Goals:**
- No se diseña el motor de ayuda asistida en si (ya existe y funciona).
- No se decide todavia el listado final de ayudas del modulo piloto "Configuracion Inicial"
  linea por linea - eso se resuelve como parte del trabajo de carga de contenido (tasks.md),
  no como decision de diseño.

## Decisions

### No migrar `MODULOS_AYUDAS` a la PK local; reforzar su integridad tal cual esta
Se mantiene `MODULOS_AYUDAS.COD_AYUDA_ASISTIDA_JK3` apuntando al codigo portable de JKmate
(no a la PK local) - es el diseño correcto para contenido de manual pensado para portarse
entre instancias de clientes, y ya tiene 3 filas de contenido piloto cargadas con esa
semantica. Alternativa descartada: migrar la columna a `COD_AYUDA_ASISTIDA_JK3_COD` para que
coincida con `PROGRESO_AYUDA` - se descarta porque rompe la portabilidad que la columna
portable ya provee y no aporta nada que la FK nueva (ver abajo) no resuelva. Se agrega:
- `ALTER TABLE AYUDAS_ASISTIDAS_JK3 ADD CONSTRAINT UQ_AYUDAS_ASISTIDAS_JK3_COD UNIQUE
  (COD_AYUDA_ASISTIDA_JK3)` - ya es unica en los 914 registros existentes, no rompe datos.
- `ALTER TABLE MODULOS_AYUDAS ADD CONSTRAINT FK_MODULOS_AYUDAS_AYUDA FOREIGN KEY
  (COD_AYUDA_ASISTIDA_JK3) REFERENCES AYUDAS_ASISTIDAS_JK3 (COD_AYUDA_ASISTIDA_JK3)` - la FK
  que hoy falta, contra la columna que `MODULOS_AYUDAS` ya usa en la practica.

### Puente obligatorio entre codigo portable y PK local en las consultas de progreso
Como `MODULOS_AYUDAS.COD_AYUDA_ASISTIDA_JK3` (portable) y
`PROGRESO_AYUDA.COD_AYUDA_ASISTIDA_JK3` (PK local) no son comparables por igualdad directa
pese a compartir nombre de columna, todo SP que cruce ambas tablas SHALL pasar por
`AYUDAS_ASISTIDAS_JK3` como puente:

```sql
FROM MODULOS_AYUDAS MA
JOIN AYUDAS_ASISTIDAS_JK3 A
  ON A.COD_AYUDA_ASISTIDA_JK3 = MA.COD_AYUDA_ASISTIDA_JK3        -- portable = portable
LEFT JOIN PROGRESO_AYUDA PA
  ON PA.COD_AYUDA_ASISTIDA_JK3 = A.COD_AYUDA_ASISTIDA_JK3_COD    -- PK local = PK local
  AND PA.COD_USUARIO = :COD_USUARIO
```

Aplica a `PROC_GET_MANUALES_USUARIO`, `PROC_GET_MANUAL_PENDIENTE` (lectura) y a
`PROC_INS_PROGRESO_AYUDA` (traduccion antes del upsert). Es el riesgo tecnico mas concreto de
este change - un join por igualdad de nombre sin este puente produce cruces silenciosamente
incorrectos.

Evidencia adicional que confirma el patron: `DET_AYUDAS_ASISTIDAS_JK3.COD_AYUDA_ASISTIDA_JK3`
(la FK hacia su ayuda padre, sin constraint declarada) tambien matchea el **codigo portable**
de `AYUDAS_ASISTIDAS_JK3` (verificado con las 3 ayudas del piloto: 112346/112581/11174398 con
filas asociadas, 0 filas contra las PK locales 63/67/547). Es decir, el motor de ayuda
asistida en si mismo (ayuda -> pasos) tambien vincula por codigo portable, no por PK local -
consistente con que `MODULOS_AYUDAS` haga lo mismo. Esto sugiere que `PROC_INS_PROGRESO_AYUDA`
debe recibir como parametro el `COD_AYUDA_ASISTIDA_JK3` **portable** (lo que el motor
probablemente tiene a mano al terminar un paso) y traducirlo a la PK local internamente antes
del upsert contra `PROGRESO_AYUDA` - a confirmar como parte de la tarea 1.1 (localizar el
punto de enganche real), que ahora incluye explicitamente resolver que codigo entrega el motor
en ese momento.

### Alcance de manual: columna `ALCANCE CHAR(1)` con CHECK, no tabla aparte
Se agrega `MANUALES.ALCANCE CHAR(1) NOT NULL DEFAULT 'U' CHECK (ALCANCE IN ('U','E'))`
('U' = usuario, 'E' = empresa) en vez de una tabla de configuracion aparte. Alternativa
descartada: `SMALLINT` booleano `ES_EMPRESA` - se prefiere `CHAR(1)` con dos valores
explicitos porque es mas legible en las queries de `mis_manuales` y deja lugar a un tercer
valor futuro sin migrar tipo de dato (no se modela ese futuro, solo se deja la puerta
abierta con el CHECK).

### Calculo de progreso on-the-fly, no materializado
`PROGRESO_AYUDA` guarda un registro por `(COD_USUARIO, COD_AYUDA_ASISTIDA_JK3_COD)`. El
porcentaje de modulo/manual se calcula con un `PROC_GET_MANUALES_USUARIO` que hace el join
contra `MODULOS_AYUDAS`/`MANUALES_MODULOS` en el momento de la consulta, en vez de mantener
un campo `PORCENTAJE`/`COMPLETADO` cacheado en `MANUALES`/`MODULOS_DE_MANUALES`. Alternativa
descartada: materializar y actualizar por trigger - se descarta por ahora porque agrega
complejidad de sincronizacion sin necesidad probada (914 ayudas totales, un manual piloto de
un puñado de ayudas - el join es liviano). Si el volumen crece y aparece un problema de
performance real, se revisita en un change aparte.

### SPs nuevos (naming segun `firebird-conventions`)
- `PROC_GET_MANUALES_USUARIO` (publico): dado un `COD_USUARIO`, devuelve manuales visibles,
  modulos, ayudas y estado de progreso (aplicando la semantica de `ALCANCE`). Consumido por
  el webservice del mismo nombre en el formulario "mis_manuales".
- `PROC_INS_PROGRESO_AYUDA` (publico): recibe `COD_USUARIO` y el `COD_AYUDA_ASISTIDA_JK3`
  **portable** (lo que el motor de ayuda asistida entrega al terminar un paso - ver Decisions),
  lo traduce internamente a la PK local via `AYUDAS_ASISTIDAS_JK3`, y hace upsert de
  `PROGRESO_AYUDA` con `COMPLETADO=1` y `FECHA_COMPLETADO=CURRENT_DATE`. Se llama desde el
  enganche del motor de ayuda asistida (ver mas abajo) y no requiere un `PRV_*` separado por
  ser una operacion simple de un solo registro.
- `PROC_LIST_MODULOS_MANUAL` / `PROC_INS_MANUALES_MODULOS` / `PROC_DEL_MANUALES_MODULOS`
  (publicos): backing de la grilla nueva en el ABM "Manuales" para `MANUALES_MODULOS`.
  Edicion de `ORDEN` sobre un vinculo ya existente: no via SP dedicado -- decision del
  desarrollador es que la columna `ORDEN` de la grilla se configure editable directo contra
  `MANUALES_MODULOS` (`modificar_columna_grilla`), sin pasar por `PROC_INS_MANUALES_MODULOS`
  (que sigue siendo solo alta, rechaza duplicados).

Todos siguen el contrato `RESULTADO`/`MENSAJE_ERROR` por ser invocados directamente desde un
webservice JK3 (no hay SP intermedio).

### Control de listado en "Mis Manuales": HTMLBOX, no DATAGRID
La vista principal de "Mis Manuales" (tasks 5.2/5.3) se implementa con un control `HTMLBOX`
(HTML libre via `TEXTO`, poblado dinamicamente por JS al cargar) en vez de un `DATAGRID`.
Motivo: el contenido es una jerarquia de 3 niveles (manual -> modulo -> ayuda) con barra de
progreso en 2 de esos niveles (modulo y manual, ver spec `recorrido-manual-con-progreso`) - un
`DATAGRID` modela filas/columnas planas, no jerarquia anidada, y forzarla via `ONPINTARCELDA`
u otros trucos de grilla agrega complejidad sin necesidad. Un `HTMLBOX` con HTML/CSS libre
(cards por manual, secciones por modulo, barra de progreso con `<div>` de ancho porcentual)
da control total de layout con el costo de implementarlo a mano en JS en vez de bindeo nativo
de grilla - aceptable porque esta vista es de solo lectura salvo la accion de completar una
ayuda (que dispara el motor de ayuda asistida existente, no una edicion de grilla).

Riesgo conocido: `crear_control` viene rechazando `tipoControl: HTMLBOX` en esta instancia
(bug de entorno documentado, no un error de naming) - si se confirma, el control se crea
manualmente desde el IDE JK3 y se ajusta despues con `modificar_control`/`mover_control`.

### Bug encontrado en 5.3: parametro de webservice sin verificar
Al escribir `playwright/specs/mis_manuales.spec.js` (task 9.1) se encontro que `cargarMisManuales`
(evento `FORM_SCRIPTS` de "Mis Manuales") invocaba `PROC_GET_MANUALES_USUARIO` con
`{ COD_USUARIO: _cod_usuario }`, pero el parametro real registrado en el webservice es
`I_COD_USUARIO` (igual a la firma del SP) -- nunca se habia verificado con
`consultar_parametros_webservice` en la task 5.3 (si en la 6.1, para `PROC_INS_PROGRESO_AYUDA`).
Consecuencia: el SP recibia `I_COD_USUARIO IS NULL`, devolvia `RESULTADO=0`/`"Falta el usuario"`,
y `#htmlMisManuales` quedaba vacio -- no se detecto en la verificacion en frio de 5.3/5.4 porque
esa verificacion miraba que el evento existiera y tuviera el codigo esperado, no el resultado de
ejecutarlo contra la instancia real. Corregido a `I_COD_USUARIO` y reverificado con el spec de
Playwright pasando en verde. Leccion para el resto del change: `consultar_parametros_webservice`
antes de escribir cualquier llamada nueva a `WebserviceJKMT.Ejecutar`, no solo cuando "se nota
raro".

### Comportamiento real de "no duplicar": upsert, no rechazo con error
Al escribir `playwright/specs/manuales.spec.js` (task 9.2) se probo contra la instancia real
intentar vincular un modulo ya vinculado (`COD_MODULO=12` a `COD_MANUAL=1`, que ya lo tenia) y
se encontro que la grilla nativa **no rechaza la operacion con un error** -- hace upsert: el
registro de `MANUALES_MODULOS` para ese par sigue siendo unico (no se crea una fila nueva), pero
su `ORDEN` se sobreescribe con el valor recien ingresado, sin aviso. El primer intento de correr
este spec dejo justamente ese efecto colateral sobre el dato real del piloto (`ORDEN` de
"Configuracion Inicial" en "Funeraria" paso de 1 a 99) -- revertido con
`db-scripts/mis_manuales/aplicados/20260915-revertir-orden-configuracion-inicial.sql`.

Decision del desarrollador: aceptar este comportamiento tal cual, no agregar validacion nueva
(ej. un evento `AntesAgregarFilaForm` que compare contra los pares existentes y bloquee). Motivo:
la grilla es la que ya existia de un intento previo (ver nota de abajo) con binding nativo sin
eventos: no se relanza esa decision solo por este matiz, la clave primaria compuesta de
`MANUALES_MODULOS` de todos modos impide que existan dos filas para el mismo par -- el riesgo
practico (pisar un `ORDEN` sin querer) se considera aceptable para un ABM de uso interno del
equipo, no de un cliente final. El spec `manuales/orden-modulos-en-manual` se actualizo para
reflejar este comportamiento real (upsert) en vez de "rechaza la operacion".

### Nota post-implementacion: grilla de MANUALES_MODULOS ya existia
Al implementar se encontro que el ABM "Manuales" (`111741575`) ya tenia armada la grilla hija
de `MANUALES_MODULOS` (panel "Modulos del Manual", `DATAGRID` con `TABLA_ASOCIADA=
MANUALES_MODULOS`, columnas `COD_MODULO`/`ORDEN` editables) -- probablemente parte del
"intento previo" que menciona `proposal.md`. Esa grilla persiste directo contra la tabla
(binding nativo, sin webservices ni eventos) y ya cumple los 3 requirements del spec
`manuales/orden-modulos-en-manual` (vincular, orden editable, no duplicar via
`PK_MANUALES_MODULOS`). Decision del desarrollador: dejarla como esta. Consecuencia:
`PROC_LIST_MODULOS_MANUAL` / `PROC_INS_MANUALES_MODULOS` / `PROC_DEL_MANUALES_MODULOS` (y sus
webservices) quedan creados pero sin consumidor por ahora -- no se usan para esta grilla, no
se borran.

### Webservices y formulario nuevo
Cada SP publico se expone con `crear_webservice_desde_procedure` (nombre = nombre del SP,
sin prefijo, segun `jk3-javascript-conventions`). El formulario nuevo "mis_manuales" es un
formulario custom (no `generarAbm`) que consume `PROC_GET_MANUALES_USUARIO` /
`PROC_INS_PROGRESO_AYUDA` via `WebserviceJKMT.Ejecutar`.

### Enganche con el motor de ayuda asistida existente
No se reimplementa el motor de ayuda asistida. El primer task de esa parte del alcance es
localizar el punto exacto donde el motor marca una ayuda (`DET_AYUDAS_ASISTIDAS_JK3`) como
finalizada (probablemente el manejo de `JS_ACCION_SIGUIENTE`/`JS_ACCION_ACTUAL`) y agregar
ahi la llamada a `PROC_INS_PROGRESO_AYUDA` para el usuario actual - ver Open Questions.

## Risks / Trade-offs

- [El punto de enganche real del motor de ayuda asistida no esta confirmado todavia] ->
  Mitigacion: primer task de implementacion es localizarlo y documentarlo en el propio
  formulario/AGENTS.md correspondiente antes de tocar nada; si el motor vive fuera de
  cualquier formulario checked-out (codigo compartido), se aisla como su propio task antes
  de seguir.
- [Calculo on-the-fly puede degradar si un manual crece mucho en ayudas/usuarios] ->
  Mitigacion: aceptado para el piloto (bajo volumen); revisar materializacion en un change
  aparte si aparece un problema real de performance.
- [`db-scripts/` para un change que toca mas de un formulario no tiene ubicacion obvia segun
  `db-scripts/README.md`] -> Mitigacion: se usa `db-scripts/manuales/pendientes/` por
  default (tablas nuevas cuelgan conceptualmente del catalogo `MANUALES`), pero se confirma
  con el desarrollador antes de ejecutar cualquier script (ver tasks.md).

## Migration Plan

1. Aplicar el ajuste de schema (columna `ALCANCE` en `MANUALES`, `UNIQUE` en
   `AYUDAS_ASISTIDAS_JK3.COD_AYUDA_ASISTIDA_JK3`, FK nueva en `MODULOS_AYUDAS`) via script en
   `db-scripts/manuales/pendientes/`, con confirmacion explicita antes de ejecutar. No hace
   falta crear ninguna tabla - las 3 tablas de progreso/vinculo ya estan aplicadas.
2. Crear SPs y webservices nuevos, linkeados a los formularios que corresponda.
3. Agregar la grilla de `MANUALES_MODULOS` al ABM "Manuales" existente (aditivo, no rompe el
   ABM actual).
4. Crear el formulario "mis_manuales" y su integracion de menu/login (aditivo).
5. Cargar contenido piloto en `MODULOS_AYUDAS` para el modulo "Configuracion Inicial" del
   manual "Funeraria".

Rollback: los pasos 1-4 son aditivos (columna nueva con default, constraint nueva sobre datos
ya unicos, formulario nuevo, grilla nueva) sobre tablas que ya tenian datos de produccion
(3 filas piloto en `MODULOS_AYUDAS`) - un rollback es dropear la columna/constraint nuevas y
lo creado en este change, sin tocar las filas preexistentes. El unico paso que agrega datos
reales nuevos es completar el contenido piloto (5), acotado al manual "Funeraria".

## Open Questions

- Ubicacion exacta del punto de enganche del motor de ayuda asistida (que archivo/evento
  marca una ayuda como finalizada) - se resuelve como primer task de implementacion, no
  cambia el alcance ni los specs si la respuesta es "vive en el formulario X" o "vive en un
  JS compartido Y": en ambos casos la tarea es agregar ahi la llamada a
  `PROC_INS_PROGRESO_AYUDA`.
