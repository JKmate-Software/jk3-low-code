## Context

Ver `proposal.md` - Why. El formulario `abm/crm_ventas` ya filtra la grilla de contratos del
vendedor (`#contenedor-ventas`, poblada por `cargarVentas()` en el evento `FORM_SCRIPTS`) por texto
(`BUSCARVENTA`) y por vendedor (`selVendedores`); el control `ESTADOVENTA` existe en el HTML pero su
valor hoy no se envía al webservice (no hay ningún filtro de estado real aplicado — bug preexistente,
fuera de alcance de este change, ver Non-Goals).

`cargarVentas()` arma el `WHERE` de la grilla llamando al webservice `PROC_GET_CONTRATOS_VENDEDOR_CRM`
(`COD_METODO_WEBSERVICE 111741620`), que ejecuta el procedure homónimo con 3 parámetros hoy
(`COD_VENDEDOR`, `ESTADO`, `FILTRO`). El procedure tiene dos bloques `FOR` casi idénticos: el primero
(sobre `CONTRATOS`/`CREDITOS`) está completamente comentado (`/* ... */`, código muerto); el único que
se ejecuta hoy es el segundo, sobre `CONFIG_CUOTAS_PERIODICAS` (alias `CCP`), donde
`CCP.FECHA_INICIO` es lo que se devuelve como `FECHA_EMISION` en el resultado.

Confirmado con el desarrollador: el rango de fechas debe filtrar por `FECHA_EMISION`
(`CCP.FECHA_INICIO`), no por `PROXIMO_VENCIMIENTO`.

## Goals / Non-Goals

**Goals:**
- Agregar un filtro de rango de fechas (desde/hasta) sobre `FECHA_EMISION` para la grilla de
  contratos del vendedor, sin filtro por defecto (rango vacío = sin acotar, comportamiento actual).
- Mantener el resto de los filtros existentes (`BUSCARVENTA`, `selVendedores`) funcionando igual.

**Non-Goals:**
- No se corrige el bug preexistente de `ESTADOVENTA` (su valor nunca se envía al webservice) ni se
  activa el bloque de código muerto comentado (`CONTRATOS`/`CREDITOS`) del procedure — ninguno de los
  dos está relacionado con el pedido de filtro de fechas.
- No se agrega filtro de fecha sobre `PROXIMO_VENCIMIENTO` (confirmado con el desarrollador, ver
  Context).
- No se valida en el frontend que `FECHA_DESDE <= FECHA_HASTA` — se deja para una iteración futura si
  se detecta necesario; con un rango invertido el SP simplemente no devuelve filas (comportamiento
  aceptable, no un error).

## Decisions

- **Tipo de control**: `INPUT DATE` (`COD_TIPO_CONTROL 18`, confirmado contra la tabla
  `TIPOS_CONTROLES` de esta instancia) para `FECHA_DESDE` y `FECHA_HASTA` — es el tipo de control
  nativo de JK3 para fecha sin hora, coherente con `firebird-conventions` (`DATE` para "fecha sin
  hora") y con la convención de tipado de parámetros de `jk3-javascript-conventions` (`TIPO='Date'`,
  formato `'AAAA-MM-DD'`).
- **Naming de los controles**: `FILTRO_FECHA_DESDE`/`FILTRO_FECHA_HASTA` en mayúsculas, siguiendo el
  patrón ya usado por los otros filtros de este mismo formulario (`BUSCARVENTA`, `ESTADOVENTA`), no
  camelCase. **No** se llaman `FECHA_DESDE`/`FECHA_HASTA` a secas (el nombre originalmente elegido):
  durante la implementación, un intento descartado (tipo de control `INPUT DATE2`, ver más abajo)
  usó y luego borró un control con esos IDs, y el compilador de este formulario deja esos IDs
  "reservados" — un `crear_control` posterior con el mismo `ID` se crea igual pero el campo `ID`
  queda silenciosamente en su valor autogenerado (`CONTROL_FORM_<código>`) en vez del solicitado, sin
  ningún error. Se optó por el prefijo `FILTRO_` en vez de perseguir ese problema más a fondo.
  Importante: esto es el **ID del control** (el `id` del `<input>` en el DOM); el **nombre de los
  parámetros que se le mandan al webservice** sigue siendo `FECHA_DESDE`/`FECHA_HASTA` sin prefijo
  (ver más abajo) — son dos espacios de nombres distintos, no hay que igualarlos.
- **Parámetros del procedure y del webservice**: `FECHA_DESDE DATE`, `FECHA_HASTA DATE`, ambos
  nullable, sin prefijo `P_` — el procedure ya nombra sus parámetros existentes sin ese prefijo
  (`COD_VENDEDOR`, `ESTADO`, `FILTRO`) y el webservice los registra con el mismo nombre exacto
  (confirmado con `consultar_parametros_webservice` sobre `COD_METODO_WEBSERVICE 111741620`) — se
  mantiene esa misma convención en vez de introducir `P_FECHA_DESDE`.
- **Filtro nulo = sin acotar**: `AND (:FECHA_DESDE IS NULL OR CCP.FECHA_INICIO >= :FECHA_DESDE) AND
  (:FECHA_HASTA IS NULL OR CCP.FECHA_INICIO <= :FECHA_HASTA)`, agregado solo al `WHERE` del bloque
  `FOR` activo (`CONFIG_CUOTAS_PERIODICAS`). Como `CCP.FECHA_INICIO` es `DATE` (no `TIMESTAMP`), no
  aplica el ajuste de `23:59:59` en el límite superior que sí haría falta comparando contra una
  columna `TIMESTAMP`.
- **JS: omitir el parámetro si el control está vacío** (`jk3-javascript-conventions`: "nulos como
  `undefined`/campo omitido, no `null` explícito") — `cargarVentas()` arma el objeto de parámetros
  agregando `FECHA_DESDE`/`FECHA_HASTA` solo si el control tiene valor, en vez de mandar siempre la
  clave con `""`.
- **Evento de disparo: botón "Aplicar filtro" (`APLICARFILTROFECHA`, `COD_TIPO_CONTROL 25`/BOTON),
  no `change` automático de los controles de fecha** — decisión final a pedido del desarrollador:
  completar `FILTRO_FECHA_DESDE`/`FILTRO_FECHA_HASTA` no dispara nada por sí solo; recién se aplica
  el filtro al hacer click en el botón (evento `click` → `cargarVentas()`, vía `crear_evento_control`
  normal — `COD_TIPO_CONTROL 25` sí tiene `click` registrado en `TIPOS_CONTROLES_EVENTOS`, confirmado
  antes de asumirlo). El botón se ubica a continuación de `FILTRO_FECHA_HASTA`, mismo `RESPONSIVE`
  (`col-6 col-md-2`).
  - **Diseño descartado (primera iteración de este mismo change)**: `change` sobre cada control de
    fecha, bindeado a mano en `FORM_SCRIPTS.js`
    (`$("#FILTRO_FECHA_DESDE, #FILTRO_FECHA_HASTA").on("change", cargarVentas)`) en vez de vía
    `crear_evento_control`, porque se confirmó contra `TIPOS_CONTROLES_EVENTOS` que
    `COD_TIPO_CONTROL 18` (INPUT DATE) no tiene registrado NINGÚN evento soportado en esta instancia
    (a diferencia de `SELECT`/`SELECT AJAX`/`INPUT SEARCH`, que sí listan `change`/`keyup`/etc.) —
    `crear_evento_control` deja crear el evento en la base igual pero el runtime cliente nunca
    adjunta el listener al DOM (confirmado con tracing de `addEventListener` en un navegador real).
    Esa limitación de plataforma sigue vigente y sigue siendo la razón por la que el botón usa
    `crear_evento_control` normal en vez de que los inputs de fecha lo hagan directo — pero al pasar
    a un botón, el binding manual ya no hace falta: se sacó de `FORM_SCRIPTS.js` y el botón se crea
    con el mecanismo estándar de JK3 sin ningún workaround.
  - **Alternativa descartada (también de la primera iteración)**: `COD_TIPO_CONTROL 27` (INPUT
    DATE2) sí tiene `change` registrado en `TIPOS_CONTROLES_EVENTOS`, pero (a) renderiza como
    `<input type="text" class="datepicker">` sin ningún widget JS real inicializado en esta
    instancia (`$.fn.datepicker` no existe — el botón de calendario solo hace foco, no abre nada),
    es decir sin ninguna garantía de formato en lo que tipee el usuario; y (b) cambiar el
    `COD_TIPO_CONTROL` de un control ya creado (en vez de crearlo directo con ese tipo) resetea su
    `ID` al autogenerado, y no se encontró el `tipoControl` correcto para crearlo directo como INPUT
    DATE2 vía `crear_control` (los intentos `"INPUT DATE2"`, `"DATE2"`, `"FECHA2"`, `"FECHA_2"`
    fueron todos rechazados). Quedó descartada de todos modos al pasar al botón: `INPUT DATE`
    (nativo del navegador, `.val()` siempre `AAAA-MM-DD`) sigue siendo el control de fecha en sí,
    solo cambió qué dispara la recarga.
  - **`tipoControl` de `crear_control` para el botón**: el keyword es `"BOTON"` (no `"BUTTON"`,
    rechazado como inválido pese a ser uno de los ejemplos que da la propia descripción de la tool —
    mismo patrón ya visto con `"FECHA"` para `INPUT DATE`: el enum real que acepta esta tool no
    siempre coincide con los ejemplos en inglés de su descripción ni con el nombre en
    `TIPOS_CONTROLES`).
- **Ubicación/layout**: los 2 controles nuevos se agregan después de `ESTADOVENTA` en el mismo `DIV
  CLASS="row CONTROL_CONTAINER"`, con `RESPONSIVE` Bootstrap (no estilos en línea, no anchos fijos)
  — cada uno `col-6 col-md-2`, dejando que el grid de Bootstrap los envuelva a la línea siguiente
  igual que ya ocurre con los controles existentes (la fila ya suma más de 12 columnas en `md`).

## Risks / Trade-offs

- **[Riesgo] Modificar la firma de un procedure/webservice existente** → Mitigado: `JKMT_DONDE_SE_USA`
  confirmó que `PROC_GET_CONTRATOS_VENDEDOR_CRM` solo lo consume este mismo formulario (ver
  `proposal.md` - Impact); los 2 parámetros nuevos son nullable y opcionales (`OR :PARAM IS NULL`),
  así que una llamada que no los envíe (comportamiento actual) sigue funcionando igual.
- **[Riesgo] El bloque `FOR` comentado (`CONTRATOS`/`CREDITOS`) queda con una firma de parámetros
  desactualizada si algún día se reactiva** → Mitigado explícitamente como Non-Goal: no se toca ese
  bloque; si se reactiva en el futuro, esa tarea deberá agregar el mismo filtro de fecha en su
  momento.
- **[Trade-off] No hay validación de rango invertido en el frontend** → Aceptado (ver Non-Goals): el
  costo de agregarla ahora no se justifica frente al riesgo de que el SP ya maneja ese caso
  devolviendo cero filas, sin error.
- **[Riesgo] `TIPOS_CONTROLES_EVENTOS` sin fila para `COD_TIPO_CONTROL 18`** → Es un gap de la
  plataforma (no de este formulario) que probablemente afecta a cualquier otro `INPUT DATE` de
  cualquier formulario de esta instancia, no solo a este change. Mitigado acá con el binding manual;
  no se corrige la causa raíz (quedaría fuera de alcance, requeriría tocar una tabla de
  configuración global). Vale la pena reportarlo aparte como bug de plataforma.
- **[Riesgo] Reutilizar un `ID` de control ya usado y borrado en el mismo formulario falla en
  silencio** → Confirmado con evidencia (ver Decisions): `crear_control`/`modificar_control`
  devuelven `exitoso: true` igual, sin ningún aviso de que el `ID` pedido no se aplicó. Mitigado en
  este change usando IDs nunca usados antes (`FILTRO_FECHA_DESDE`/`FILTRO_FECHA_HASTA`); a futuro,
  conviene verificar siempre el `ID` resultante releyendo `form.json` en frío después de crear un
  control, no confiar en que la respuesta de la tool sea evidencia suficiente.
