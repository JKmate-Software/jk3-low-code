## 1. Base de datos: modificar el procedure existente

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATOS_VENDEDOR_CRM` (agrega los
  parámetros `FECHA_DESDE DATE`, `FECHA_HASTA DATE`, ambos nullable, y agrega al `WHERE` del bloque
  `FOR` activo — el de `CONFIG_CUOTAS_PERIODICAS`, no el comentado — la condición `AND (:FECHA_DESDE
  IS NULL OR CCP.FECHA_INICIO >= :FECHA_DESDE) AND (:FECHA_HASTA IS NULL OR CCP.FECHA_INICIO <=
  :FECHA_HASTA)`) en `db-scripts/crm_ventas/pendientes/agregar-filtro-fechas-contratos-vendedor.sql`,
  con el encabezado de comentario obligatorio (`Nombre`/`Descripción`/`Última modificación`, ver
  `firebird-conventions`). **No ejecutar** — queda pendiente de confirmación explícita del
  desarrollador (protocolo de `db-scripts/README.md`). Verificar completado: el archivo existe con el
  script completo.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita para ese script
  puntual. Si confirma y hay forma de ejecutarlo (`query_database`), aplicarlo y mover el archivo a
  `db-scripts/crm_ventas/aplicados/AAAAMMDD-agregar-filtro-fechas-contratos-vendedor.sql`; si no se
  puede ejecutar desde acá, pedirle al desarrollador que lo corra manualmente y mover el archivo recién
  cuando confirme que lo aplicó. **Resultado real:** el desarrollador ya lo había ejecutado él mismo
  antes de confirmar acá. Verificado contra la base (`extract_ddl` sobre `PROC_GET_CONTRATOS_
  VENDEDOR_CRM`): el procedure en Firebird ya tiene los 5 parámetros y la condición de fecha,
  idéntico al script escrito en `pendientes/`. Movido a
  `db-scripts/crm_ventas/aplicados/20260907-agregar-filtro-fechas-contratos-vendedor.sql`.

## 2. Webservice: exponer los parámetros nuevos

- [x] 2.1 Con el script anterior ya aplicado, actualizar el SSQL del webservice
  `PROC_GET_CONTRATOS_VENDEDOR_CRM` (`COD_METODO_WEBSERVICE 111741620`) con `modificar_webservice`
  para que pase a ser `select * from PROC_GET_CONTRATOS_VENDEDOR_CRM(@COD_VENDEDOR, @ESTADO,
  @FILTRO, @FECHA_DESDE, @FECHA_HASTA)`. Verificar completado: `consultar_webservice_por_nombre`
  muestra el `SSQL` actualizado. **Resultado real:** se logró vía `crear_webservice_desde_procedure`
  (idempotente, `reutilizado: true`), que detectó los 2 parámetros nuevos del procedure y actualizó
  el SSQL automáticamente. Verificado con `consultar_webservice_por_nombre`.
- [x] 2.2 Agregar los parámetros `FECHA_DESDE` (`TIPO: Date`) y `FECHA_HASTA` (`TIPO: Date`) al mismo
  webservice con `agregar_parametro_webservice`, sin prefijo `P_` (mismo criterio que los 3
  parámetros existentes). Verificar completado: `consultar_parametros_webservice` sobre
  `COD_METODO_WEBSERVICE 111741620` lista 5 parámetros en total.
  **Resultado real:** la tool `agregar_parametro_webservice` rechazó la operación en 6 intentos
  consecutivos con "El webservice no está tomado por el desarrollador actual", pese a que el
  checkout en `METODOS_WEBSERVICES` era correcto (mismo desarrollador que el formulario, tomado
  segundos antes) — quedó como bloqueo de la tool/entorno, sin causa identificada desde acá. El
  desarrollador lo registró manualmente desde el IDE. Verificado: `consultar_parametros_webservice`
  lista los 5 parámetros (`COD_VENDEDOR`, `ESTADO`, `FILTRO`, `FECHA_DESDE`, `FECHA_HASTA`, estos
  dos últimos `Date`/longitud 0) y `consultar_webservice_por_nombre` confirma el `SSQL` con los 5
  `@parámetros`.

## 3. Formulario: controles de fecha

- [x] 3.1 `crear_control` sobre el formulario `111741613` (formulario `abm/crm_ventas`): control de
  fecha, `COD_TIPO_CONTROL 18` (`INPUT DATE`), `RESPONSIVE: "col-6 col-md-2"`, ubicado después de
  `ESTADOVENTA` en el mismo `CONTROL_CONTAINER`. Verificar completado: la respuesta de
  `crear_control` confirma éxito y una relectura en frío de `form.json` muestra el `ID` pedido (no
  alcanza con el `exitoso: true` de la tool, ver nota).
  **Recorrido real (varios intentos descartados antes del final):**
  1. `tipoControl` acepta el keyword `"FECHA"` (no `"INPUT DATE"`/`"DATE"`/`"INPUTDATE"`,
     rechazados como inválidos primero — `listar_tipos_control` devolvió `{}` vacío en esta sesión,
     no sirvió para confirmarlo de antemano).
  2. Primer intento con `ID: "FECHA_DESDE"`/`"FECHA_HASTA"` (`controlId` 1117412233/1117412234):
     se creó bien, pero al implementar el evento (grupo 4 original) se descubrió que
     `COD_TIPO_CONTROL 18` no tiene ningún evento soportado en `TIPOS_CONTROLES_EVENTOS` — ver
     detalle en el grupo 4. Se evaluó cambiar a `COD_TIPO_CONTROL 27` ("INPUT DATE2", que sí tiene
     `change` registrado) modificando el tipo de estos mismos controles con `modificar_control`, pero
     eso resetea el `ID` al autogenerado `CONTROL_FORM_<código>` sin importar el orden de las
     propiedades en la llamada (confirmado 2 veces). Tampoco se encontró el `tipoControl` correcto
     para crear un `INPUT DATE2` directo (`"INPUT DATE2"`, `"DATE2"`, `"FECHA2"`, `"FECHA_2"`, todos
     rechazados). Además, `INPUT DATE2` renderiza como `<input type="text" class="datepicker">` sin
     ningún widget JS real inicializado en esta instancia (`$.fn.datepicker` no existe), o sea sin
     ninguna garantía de formato en lo que tipee el usuario — un problema aparte del ID.
  3. Se descartaron esos controles (`eliminar_control` sobre 1117412233/1117412234, y también sobre
     un intento intermedio con `COD_TIPO_CONTROL 27` que tampoco prosperó) y se volvió a
     `COD_TIPO_CONTROL 18` con el binding de evento manual (ver grupo 4).
  4. Un segundo intento de recrear con `ID: "FECHA_DESDE"` (`controlId` 1117412238) mostró que el
     `ID` **no se aplicó** (quedó en `CONTROL_FORM_1117412238`) — se confirmó que reusar un `ID` ya
     usado por un control borrado del mismo formulario queda "reservado" y el compilador lo ignora
     en silencio, sin ningún error. Se resolvió usando IDs nunca usados antes:
     **`FILTRO_FECHA_DESDE`**/**`FILTRO_FECHA_HASTA`** (distintos del nombre de los parámetros del
     webservice, que sigue siendo `FECHA_DESDE`/`FECHA_HASTA` — ver grupo 4, task 4.2).
  Control final creado: `controlId 1117412240` (`FILTRO_FECHA_DESDE`).
- [x] 3.2 `crear_control` ídem para `FILTRO_FECHA_HASTA`, mismo `RESPONSIVE`, a continuación de
  `FILTRO_FECHA_DESDE`. Verificar completado: la respuesta de `crear_control` confirma éxito y la
  relectura en frío muestra el `ID` correcto. Control final creado: `controlId 1117412241`.
- [x] 3.3 `compilar_y_previsualizar` y esperar `exitoso: true`; releer en frío `form.json`/`form.html`
  buscando los `ID` de `FILTRO_FECHA_DESDE` y `FILTRO_FECHA_HASTA` y confirmar que aparecen como
  `INPUT DATE` (`type="DATE"` nativo del navegador) en la posición esperada. Confirmado: `exitoso:
  true`, y `form.html` los renderiza con esos IDs, después de `ESTADOVENTA` y antes del `HTMLBOX`.

## 4. Eventos: disparar la recarga al cambiar una fecha

- [x] 4.1 ~~`crear_evento_control` sobre `FECHA_DESDE` con el evento `change`~~ **Reemplazado por
  binding manual** (ver 4.3): se confirmó contra `TIPOS_CONTROLES_EVENTOS` que `COD_TIPO_CONTROL 18`
  no tiene registrado ningún evento soportado en esta instancia — `crear_evento_control` deja crear
  el evento en la base igual (`exitoso: true`), pero el runtime cliente nunca adjunta el listener al
  DOM (confirmado con tracing de `addEventListener` en un navegador real vía Playwright: ningún
  listener llega a bindearse en el control, a diferencia de `BUSCARVENTA`, que sí lo tiene). Es un
  gap preexistente de la plataforma (afecta a cualquier `INPUT DATE` de cualquier formulario en esta
  instancia, no solo a este control), no algo introducido por este change — ver `design.md` (Risks).
  Los eventos creados así sobre los controles ya borrados (`FECHA_DESDE_CHANGE`/`FECHA_HASTA_CHANGE`)
  quedaron como archivos huérfanos en `eventos/` al eliminarse sus controles; son inertes (no
  referenciados por ningún control activo) y se dejaron tal cual — no hay tool para borrar un
  archivo de evento suelto.
- [x] 4.2 ~~`crear_evento_control` ídem sobre `FECHA_HASTA`~~ Mismo reemplazo que 4.1.
- [x] 4.3 Editar `eventos/111741613-FORM_SCRIPTS.js` (evento ya existente, edición directa del
  archivo): bindear el `change` a mano, fuera del mecanismo de eventos de JK3:
  `$("#FILTRO_FECHA_DESDE, #FILTRO_FECHA_HASTA").on("change", cargarVentas);` al principio del
  script (mismo lugar donde ya corre `$("#selVendedores").parent().hide();`). Dentro de
  `cargarVentas()`, leer `$("#FILTRO_FECHA_DESDE").val()`/`$("#FILTRO_FECHA_HASTA").val()` y
  agregarlos al objeto de parámetros de `WebserviceJKMT.Ejecutar("PROC_GET_CONTRATOS_VENDEDOR_CRM",
  ...)` **con las claves `FECHA_DESDE`/`FECHA_HASTA`** (el nombre real de los parámetros del
  webservice, distinto del `ID` de los controles) solo cuando tengan valor (omitir la clave si el
  control está vacío, no mandar `null`/`""` explícito). Verificar completado: el diff del archivo
  muestra el cambio, con los nombres de parámetro y de control bien distinguidos.
- [x] 4.4 `compilar_y_previsualizar` y esperar `exitoso: true`; verificar en un navegador real
  (Playwright) que el `change` en ambos controles efectivamente dispara una nueva llamada a
  `PROC_GET_CONTRATOS_VENDEDOR_CRM` con `FECHA_DESDE`/`FECHA_HASTA` en el `postData` — no alcanza
  con mirar `form.json`/`eventos/` en frío, dado que el bug de 4.1 es específicamente que la
  compilación "exitosa" no garantiza que el evento funcione en el navegador. Confirmado: 3 llamadas
  observadas en secuencia (sin filtro → con `FECHA_DESDE` → con ambos), ver task 5.1.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/crm_ventas.spec.js`: agregar un test que completa
  `FILTRO_FECHA_DESDE`/`FILTRO_FECHA_HASTA`, dispara `change`, y verifica que la llamada a
  `PROC_GET_CONTRATOS_VENDEDOR_CRM` (`waitForResponse` sobre el `postData`) incluye
  `FECHA_DESDE=`/`FECHA_HASTA=` con los valores completados. Verificado: `npm test -- specs/
  crm_ventas.spec.js` corre en verde (4/4 tests).
- [x] 5.2 En el mismo spec, agregar un test que deja `FILTRO_FECHA_DESDE`/`FILTRO_FECHA_HASTA`
  vacíos y confirma que `#contenedor-ventas` sigue mostrando los mismos resultados que sin el
  filtro, y que el `postData` no incluye `FECHA_DESDE=`/`FECHA_HASTA=` (no rompe el comportamiento
  preexistente). Verificado: el spec corre en verde (mismo comando, 4 passed).

## 6. Ajuste post-implementación: aplicar el filtro con un botón, no con `change` automático

A pedido del desarrollador después de probar el resultado del grupo 4: el filtro de fechas no debe
aplicarse solo al completar las fechas — necesita un botón explícito ("Aplicar filtro") para que el
usuario dispare la recarga cuando esté listo. Revisa `design.md`/`spec.md` (ya actualizados) y
reemplaza el mecanismo de disparo del grupo 4, sin tocar el resto (BD, webservice, ni los controles
de fecha en sí).

- [x] 6.1 `crear_control` sobre el formulario `111741613`: botón `APLICARFILTROFECHA`
  (`COD_TIPO_CONTROL 25`/BOTON, `tipoControl: "BOTON"` — `"BUTTON"` fue rechazado como inválido pese
  a ser uno de los ejemplos de la propia descripción de la tool), `RESPONSIVE: "col-6 col-md-2"`, a
  continuación de `FILTRO_FECHA_HASTA`, texto visible "Aplicar filtro". Verificado: confirmado
  `click` como evento soportado contra `TIPOS_CONTROLES_EVENTOS` antes de crear el evento (a
  diferencia de `INPUT DATE`, `BOTON` sí lo tiene registrado). Control creado: `controlId
  1117412242`.
- [x] 6.2 `crear_evento_control` sobre `APLICARFILTROFECHA` con el evento `click` →
  `cargarVentas()` (mecanismo estándar de JK3, sin workaround — a diferencia del grupo 4, acá sí
  funciona porque `BOTON` tiene el evento registrado). Verificado: la respuesta confirma éxito.
- [x] 6.3 Editar `eventos/111741613-FORM_SCRIPTS.js`: sacar el binding manual
  `$("#FILTRO_FECHA_DESDE, #FILTRO_FECHA_HASTA").on("change", cargarVentas);` (ya no hace falta —
  ahora el disparo es 100% vía el evento `click` del botón, mecanismo estándar de JK3). El resto de
  `cargarVentas()` (lectura de los 2 controles de fecha, armado de `FECHA_DESDE`/`FECHA_HASTA` en el
  objeto de parámetros) queda sin cambios.
- [x] 6.4 `compilar_y_previsualizar` y esperar `exitoso: true`; verificar en un navegador real
  (Playwright) que (a) completar ambas fechas sin clickear el botón NO dispara ninguna llamada a
  `PROC_GET_CONTRATOS_VENDEDOR_CRM`, y (b) el click en `APLICARFILTROFECHA` sí la dispara con
  `FECHA_DESDE`/`FECHA_HASTA` en el `postData`. Confirmado con un spec de diagnóstico descartable
  (no versionado): 1 llamada tras completar las fechas (la inicial de carga), 2 llamadas tras el
  click (la nueva, con ambos parámetros).
- [x] 6.5 Actualizar `playwright/specs/crm_ventas.spec.js`: reemplazar el test que disparaba por
  `change` por dos tests — uno que confirma que completar las fechas solo no dispara ninguna
  llamada nueva, y otro que confirma que el click en `APLICARFILTROFECHA` sí envía
  `FECHA_DESDE=`/`FECHA_HASTA=`. Verificado: `npm test -- specs/crm_ventas.spec.js` corre en verde
  (5/5 tests).
