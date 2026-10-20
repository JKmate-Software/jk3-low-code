## Context

`SERVICIOS_SEPELIOS_CONTRATOS` es solo tabla de vínculo `COD_CONTRATO`<->`COD_SERVICIO_SEPELIO`
(PK compuesta), sin columna propia de previsión/prenecesidad. El flag real vive en
`CONTRATOS.ES_PRENECESIDAD` (`SMALLINT`). `TIPO_SERVICIO` además tiene `ES_PREVISION`,
`ES_PRENECESIDAD` y `CONTRATOS_PREV_UTILI` a nivel de configuración del tipo de servicio (no del
contrato individual).

El webservice que hoy alimenta `/abm/funeraria_contratos` (`Get_Contrato_Ser_Sep_Prenecesidad`,
que expone `PROC_GET_CONTRATOS_SERV_SEPELIO`) no filtra por `ES_PRENECESIDAD` -- trae todos los
contratos del servicio. `JKMT_DONDE_SE_USA('PROC_GET_CONTRATOS_SERV_SEPELIO', ...)` confirma que
ese mismo webservice lo consumen **5 formularios**: `funeraria_contratos`,
`formulario_servicio_sepelios`, `funeraria_dat_per`, `funeraria_parcelas`,
`impresion_formularios`. Modificar el procedure compartido cambiaría el listado para los otros 4
sin que haya evidencia de que corresponda -- por eso la decisión de diseño es no tocarlo.

Verificado con datos reales de esta instancia: `CONTRATOS.ES_PRENECESIDAD` nunca vale `0` (29 filas
`NULL`, 14921 filas `1`) y `SERVICIOS_SEPELIOS_CONTRATOS` tiene un único vínculo cargado en total --
no hay mezcla real de prenecesidad/previsión que filtrar en `funeraria_contratos`. La hipótesis
inicial de que el webservice compartido "mezclaba" ambos tipos era incorrecta: `CONTRATOS` es, en
los hechos, una tabla exclusiva de prenecesidad.

`PROC_GET_MENU_LAT_FUN` resuelve el menú lateral de funeraria con un bloque `IF (COALESCE(HAB_X,
0) = 1) THEN ... SUSPEND` por ítem, uno por flag de `TIPO_SERVICIO` (`HAB_CONTRATOS` ↔
`PERMITE_MODIF_CONTRATOS`, ítem actual `/abm/funeraria_contratos` orden 17). Agregar un ítem nuevo
condicionado a `TIPO_SERVICIO.CONTRATOS_PREV_UTILI` sigue exactamente ese patrón sin tocar los
bloques existentes. `JKMT_DONDE_SE_USA('PROC_GET_MENU_LAT_FUN', ...)` no devuelve consumidores
adicionales (solo se invoca para generar el menú), así que el riesgo de tocarlo es BAJO.

**Corrección (invalida DOS supuestos anteriores, el segundo a su vez corrige un primer intento
de arreglo):** los contratos de previsión NO se insertan en `SERVICIOS_SEPELIOS_CONTRATOS`/
`CONTRATOS` -- exclusivo de prenecesidad. La entidad de negocio "contrato de previsión" es una fila
de `CONFIG_CUOTAS_PERIODICAS` (PK `COD_CONFIGURACION`; tiene `DESCRIPCION`, `FECHA_INICIO`,
`IMPORTE`, `COD_VENDEDOR`, `COD_ESTADO_DEUDA`, `FIRMO_CONTRATO`, etc.).

El vínculo con un servicio sepelio puntual **NO** es confiable vía `CONFIG_CUOTA_PER_CLIENTES.
COD_SERVICIO_SEPELIO` (un intento de corrección anterior asumió que sí, por tener FK directa a
`SERVICIO_SEPELIO` -- error de razonar solo por el esquema sin chequear datos reales). Verificado
con datos reales de esta instancia: el mismo `(COD_CLIENTE, COD_CONFIGURACION, ORDEN)` =
`(7448599, 634671, 1)` aparece en `SERVICIO_SEPELIO_ARTICULOS` para **tres** servicios distintos
(`COD_SERVICIO_SEPELIO` 60642, 60643, 60644 -- la configuración de previsión cubrió artículos de
los tres), pero `CONFIG_CUOTA_PER_CLIENTES.COD_SERVICIO_SEPELIO` para esa misma fila solo registra
uno (`60644`) -- de las 7 combinaciones reales de `(servicio, cliente, configuración)` que existen
hoy en la base, 2 ya no coinciden con ese campo. No sirve como filtro por servicio.

La fuente confiable es **`SERVICIO_SEPELIO_ARTICULOS.COD_CONFIGURACION`**: cada artículo
efectivamente cargado en un servicio (`SERVICIO_SEPELIO_ARTICULOS.COD_SERVICIO_SEPELIO`) que haya
sido cubierto por un plan de previsión trae su `COD_CONFIGURACION` (parte de la FK compuesta
`COD_CLIENTE_SS, COD_CONFIGURACION, ORDEN_SS` -> `CONFIG_CUOTA_PER_CLIENTES(COD_CLIENTE,
COD_CONFIGURACION, ORDEN)`). El join correcto para listar los contratos de previsión de un
`COD_SERVICIO_SEPELIO` es:

```sql
SELECT DISTINCT CCP.COD_CONFIGURACION, CCP.DESCRIPCION, CCP.FECHA_INICIO, CCP.IMPORTE,
       CCP.COD_ESTADO_DEUDA, CCP.COD_VENDEDOR
FROM SERVICIO_SEPELIO_ARTICULOS SSA
JOIN CONFIG_CUOTA_PER_CLIENTES CCPC
  ON CCPC.COD_CLIENTE = SSA.COD_CLIENTE_SS
 AND CCPC.COD_CONFIGURACION = SSA.COD_CONFIGURACION
 AND CCPC.ORDEN = SSA.ORDEN_SS
JOIN CONFIG_CUOTAS_PERIODICAS CCP ON CCP.COD_CONFIGURACION = CCPC.COD_CONFIGURACION
WHERE SSA.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
  AND SSA.COD_CONFIGURACION IS NOT NULL
```

`DISTINCT` es necesario: un mismo servicio puede tener muchas filas de `SERVICIO_SEPELIO_ARTICULOS`
(una por artículo cubierto) apuntando al mismo `COD_CONFIGURACION` -- el ejemplo real de
`COD_SERVICIO_SEPELIO = 60644` tiene 15 artículos (`CARTELES`, `CARROZA FUNEBRE PROPIA`, `HABITO`,
`SALA DE VELACION`, `ACOMPAÑANTE 1-5`, etc., todos `MONTO = 0` por estar cubiertos por el plan)
bajo el mismo `COD_CONFIGURACION = 634671`.

El procedure huérfano `PROC_GET_CONTR_SS_X_SERV` (que un intento de corrección anterior proponía
usar como base) filtra justamente por el campo no confiable
(`CC.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO_IN`) -- **no usarlo como base**, construir el
procedure nuevo directamente desde `SERVICIO_SEPELIO_ARTICULOS` con el join de arriba. Sigue sin
tener consumidores (`JKMT_DONDE_SE_USA`/`get_dependencies` vacío), así que no hay riesgo en dejarlo
sin tocar y sin usar.

Para la acción "Ver detalle" (mostrar los artículos cubiertos por una fila de previsión), se evaluó
reusar `PROC_GET_SERV_SEP_ART_SC(COD_SERVICIO_SEPELIO)` -- ya devuelve `COD_CONFIGURACION`/
`COD_CLIENTE_SS`/`ORDEN_SS` por fila -- pero **no sirve**: filtra `WHERE S.COD_COBERTURA IS NULL`.
Verificado con datos reales de esta instancia (`COD_SERVICIO_SEPELIO = 60644`,
`COD_CONFIGURACION = 634671`): las 29 filas de `SERVICIO_SEPELIO_ARTICULOS` cubiertas por esa
previsión tienen `COD_COBERTURA = 1135` (no `NULL`) -- ese filtro las excluiría todas. Se crea en
cambio un procedure nuevo, `PROC_LIST_ART_X_CONTR_PREV(COD_SERVICIO_SEPELIO, COD_CONFIGURACION)`:

```sql
SELECT SSA.COD_ARTICULO, A.DESCRIPCION, SSA.CANTIDAD, SSA.MONTO
FROM SERVICIO_SEPELIO_ARTICULOS SSA
JOIN ARTICULOS A ON A.COD_ARTICULO = SSA.COD_ARTICULO
WHERE SSA.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
  AND SSA.COD_CONFIGURACION = :COD_CONFIGURACION
  AND SSA.ANULADO = 0
```

`CONTRATOS_SS` (otra tabla, "contrato de servicios sociales" a nivel de entidad/plan comercial, con
`COD_PLANTILLA_CUOTA_PERIODICA`, sector, nivel, etc.) es un nivel más arriba en la jerarquía
(`CONFIG_CUOTAS_PERIODICAS.COD_CONTRATO_SS` la referencia opcionalmente) -- no hace falta
involucrarla para listar los contratos de previsión de un servicio sepelio puntual, el join de
arriba ya alcanza.

`CONTRATOS` no tiene columna `ES_PREVISION` propia -- solo `ES_PRENECESIDAD` (y esa sigue aplicando
sin cambios al lado de prenecesidad).

## Goals / Non-Goals

**Goals:**
- Dar de alta un formulario nuevo para listar contratos de previsión, accesible desde el menú
  lateral de funeraria solo cuando el tipo de servicio lo habilita.
- No introducir riesgo de regresión sobre los 5 consumidores actuales de
  `PROC_GET_CONTRATOS_SERV_SEPELIO`.

**Non-Goals:**
- No se modifica el esquema de `SERVICIOS_SEPELIOS_CONTRATOS` ni de `CONTRATOS` -- la columna
  `ES_PRENECESIDAD` que se necesita ya existe.
- No se implementa en este change (tarea de análisis #6398: el resultado esperado es la propuesta,
  no el código). La implementación es una tarea de desarrollo posterior que parte de este change
  ya aprobado.
- No se decide todavía el alcance exacto en `consulta_serv_sepelio` más allá de dejar documentada
  la necesidad -- ver Open Questions.

## Decisions

### Separar en dos formularios, no un único formulario con filtro/toggle
El ecosistema ya asume "`funeraria_contratos` = prenecesidad" en IDs y nombres existentes
(`GRIDPRENECESIDAD`, variable `jsonPrenecesidad` en `eventos/100385092-FORM_SCRIPTS.js`, nombre del
propio webservice). Meter un filtro/toggle ahí arriesga una regresión sobre un formulario en uso,
para un caso de uso (previsión) con semántica de negocio distinta. El patrón de menú lateral ya
está pensado para sumar ítems condicionales nuevos sin tocar los existentes (ver Context) -- es el
camino de menor riesgo y el más consistente con el resto del módulo.

Alternativa descartada: agregar un filtro/combo en `funeraria_contratos` que alterne entre
prenecesidad/previsión. Se descarta porque obliga a retocar grilla, eventos y naming de un
formulario que funciona hoy, duplicando la complejidad que separar en dos formularios evita.

### Previsión: procedure nuevo sobre `SERVICIO_SEPELIO_ARTICULOS` → `CONFIG_CUOTA_PER_CLIENTES` → `CONFIG_CUOTAS_PERIODICAS`
Se crea `PROC_LIST_CONTR_PREV_X_SERV(COD_SERVICIO_SEPELIO)` (29 caracteres, dentro del límite) con
el `SELECT DISTINCT` verificado en "Context" (join desde `SERVICIO_SEPELIO_ARTICULOS`, no desde
`PROC_GET_CONTR_SS_X_SERV`), agregando nombre de vendedor (`VENDEDOR`) y descripción de estado de
deuda (`ESTADOS_DEUDAS`) para la grilla. Fuente de datos del formulario nuevo
`funeraria_contratos_prevision`.

### Formulario nuevo: reusar el patrón visual de `funeraria_contratos`, pero con un procedure propio para "Ver detalle" y sin "Eliminar"
El formulario nuevo (`funeraria_contratos_prevision`, código de proceso a asignar al crearlo)
clona la estructura visual de `100385092-funeraria_contratos` (`GRIDPRENECESIDAD` → análogo
`GRIDPREVISION`), pero **no puede reusar** las acciones "Ver detalle"/"Eliminar" de prenecesidad tal
cual: `getListDetContratos` (`LIST_DETALLE_CONTRATOS(@COD_CONTRATO)`) y `Eliminar_Cont_Sepelio`
(`PROC_DEL_SER_SEP_CONTRATO(@IN_COD_SER_SEPELIO, @IN_COD_CONTRATO)`) están parametrizados por
`COD_CONTRATO` (tabla `CONTRATOS`) -- una fila de previsión se identifica por
`COD_CONFIGURACION`/`COD_CLIENTE`/`ORDEN`, no por `COD_CONTRATO`.

Definición confirmada con el developer:

- **Ver detalle**: muestra los artículos del servicio cubiertos por esa configuración de previsión
  (`SERVICIO_SEPELIO_ARTICULOS` filtrado por `COD_SERVICIO_SEPELIO` y `COD_CONFIGURACION` de la fila
  seleccionada), mismo patrón visual que la prenecesidad -- un modal (`MODART` en
  `100385092-funeraria_contratos`) con una grilla adentro (`DETART`), llenado al hacer click en un
  link "Detalle" de la fila (`verDetCon` en
  `eventos/100385092-FORM_SCRIPTS.js`). Para previsión, el control análogo (p.ej. `MODARTPREV` +
  `DETARTPREV`) se llena con el procedure nuevo `PROC_LIST_ART_X_CONTR_PREV(COD_SERVICIO_SEPELIO,
  COD_CONFIGURACION)` (ver Context) en vez de `getListDetContratos`.
- **Eliminar**: no se implementa. No existe una operación equivalente segura a
  `Eliminar_Cont_Sepelio` para una fila de previsión sin más definición de negocio (desvincularía la
  cuota periódica del servicio), y el developer confirmó que no hace falta exponerla en este
  formulario.

### `consulta_serv_sepelio`: botón nuevo en el panel de acciones, mismo patrón que `TAB_CON`
`consulta_serv_sepelio` ya resuelve un panel de botones de acción por servicio vía el webservice
`Get_Botones_Cons_SS` → `PROC_GET_BOTONES_X_SSEP(COD_SERVICIO_SEPELIO)`, que expone un flag
`HAB_CONTRATOS` (`TIPO_SERVICIO.PERMITE_MODIF_CONTRATOS`) consumido en
`eventos/1000110352-FORM_SCRIPTS.js` para mostrar/ocultar el botón `TAB_CON` (ícono "Contratos",
`form.json` HTMLBOX `CONTROL_FORM_100381406`) y navegar a `/abm/funeraria_contratos` al hacer clic.
Se agrega un botón análogo para previsión siguiendo el mismo patrón:
- `PROC_GET_BOTONES_X_SSEP` se modifica para sumar `HAB_CONTRATOS_PREVISION SMALLINT`, sourced de
  `TIPO_SERVICIO.CONTRATOS_PREV_UTILI` (mismo flag que condiciona el ítem de menú lateral).
- Se agrega un `<div id="TAB_PREV">` análogo a `TAB_CON` en el HTMLBOX de `form.json`.
- En `eventos/1000110352-FORM_SCRIPTS.js`: mostrar/ocultar `TAB_PREV` según
  `resultados[0].HAB_CONTRATOS_PREVISION`, agregarlo a `ocultarTodos()`, y su `click` navega a
  `/abm/funeraria_contratos_prevision` (mismo patrón que `$("#TAB_CON").click(...)`).

Esto resuelve el alcance de `consulta_serv_sepelio`: no es una sección/grilla nueva ni un indicador
sobre la grilla existente, es un botón de acceso directo al formulario nuevo, igual que el resto del
panel de acciones.

## Risks / Trade-offs

Ninguno identificado actualmente -- el único riesgo abierto (definición de "ver detalle"/"eliminar")
quedó resuelto, ver Decisions.
