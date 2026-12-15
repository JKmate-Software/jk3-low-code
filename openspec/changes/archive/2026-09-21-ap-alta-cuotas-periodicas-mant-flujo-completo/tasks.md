## 1. Definiciones previas

- [x] 1.1 Resolver con el desarrollador la Open Question 1 de `design.md`: default de
  `DESCRIPCION_CUOTA` cuando no hay propuesta, y si el campo pasa a requerido en ese camino.
  → Resuelta: default `Mantenimiento <nombre del cliente efectivo>` truncado a 50, editable; el
  campo no pasa a requerido.
- [x] 1.2 Resolver con el desarrollador la Open Question 2 de `design.md`: si `CONFIG.IMPORTE` y
  `CUOTAS_PERIODICAS.MONTO` deben coincidir. Bloquea la redacción del script de
  `PROC_INSERT_CONFIG_MANT` (tarea 2.2) — no asumir una respuesta.
  → Resuelta: deben coincidir. `CUOTAS_PERIODICAS.MONTO` pasa a usar el `IMPORTE` calculado como
  `SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE)` en vez de `:IMPORTE_CUOTA`.
- [x] 1.3 Resolver con el desarrollador las Open Questions 3 y 4 de `design.md` (fallback de zona de
  cobranza inexistente y validación defensiva de `CON_COTITULARES`), o dejar constancia explícita de
  que quedan fuera de este change.
  → Resueltas: OQ3 fuera de alcance, registrada como tarea JKmate para el desarrollador `100005`
  (DMEDINA); OQ4 se implementa, rechazando al confirmar una categoría con `CON_COTITULARES = 1`.

## 2. Base de datos (scripts, sin ejecución directa)

- [x] 2.1 Escribir el script de creación de `PROC_GET_CONFIG_X_CLIENTE` en
  `db-scripts/alta_cuotas_periodicas_mant/pendientes/crear-proc-get-config-x-cliente.sql`:
  selectable, input `COD_CLIENTE_ING INTEGER`, salida con los mismos 11 campos que
  `PROC_GET_CONFIG_X_PROPUESTA` (`COD_CONFIGURACION`, `COD_CLIENTE`, `DESCRIPCION`, `FECHA_INICIO`,
  `COD_PROPUESTA`, `ESTADO`, `IMPORTE`, `MONEDA`, `NOMBRE`, `LEGAJO`, `COD_EMPRESA`), usando
  `LEFT JOIN` sobre `TIPOS_COMPROBANTES` y `MONEDAS` (ver Decisión 5 de `design.md`).
- [x] 2.2 Escribir el script de modificación de `PROC_INSERT_CONFIG_MANT` en
  `db-scripts/alta_cuotas_periodicas_mant/pendientes/modificar-proc-insert-config-mant.sql`:
  parámetros nuevos `COD_CAT_CUOTA_PERIODICA` (resuelto con `COALESCE` sobre el de la plantilla) y
  `DESCRIPCION` (reemplaza el `SELECT 'SOL.' || NOMBRE`, que queda solo como fallback si llega
  NULL, porque la columna destino es `NOT NULL`); `COD_PROPUESTA` admitiendo NULL; `INSERT`
  en `CONFIG_CUOTAS_PER_FECHAIMPORTE`; eliminación del cálculo muerto de `FECHA_VENCIMIENTO`
  dejando fin de mes explícito; `CUOTAS_PERIODICAS.MONTO` pasa a usar el `IMPORTE` calculado como
  `SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE)` (resolución de 1.2); salidas nuevas
  `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` según la convención de SPs públicos; y
  validaciones como guard clauses (`RESULTADO` en `0`, cada error setea `MENSAJE_ERROR` y corta con
  `SUSPEND; EXIT;`, `RESULTADO = 1` recién después de la última) antes de cualquier escritura,
  incluido el rechazo de categorías con `CON_COTITULARES = 1` (resolución de 1.3).
  Requiere 1.2 resuelta.
- [x] 2.3 Presentar ambos scripts al desarrollador y esperar su confirmación explícita antes de
  ejecutarlos. Sin confirmación, no se ejecuta ningún DDL.
  → Presentados el 2026-09-19. El desarrollador confirmó ambos y decidió ejecutarlos él
  manualmente, así que el agente no corre ningún DDL.
- [x] 2.4 Tras la confirmación y la ejecución, mover los dos scripts a
  `db-scripts/alta_cuotas_periodicas_mant/aplicados/` con prefijo `AAAAMMDD-`.
  → El desarrollador los aplicó manualmente el 2026-09-19. Verificado contra la base
  (`PROC_GET_CONFIG_X_CLIENTE` 1/11, `PROC_INSERT_CONFIG_MANT` 11/3) y movidos como
  `20260919-crear-proc-get-config-x-cliente.sql` y
  `20260919-modificar-proc-insert-config-mant.sql`.

## 3. Webservices y dependencias

- [x] 3.1 Crear el webservice que expone `PROC_GET_CONFIG_X_CLIENTE` con
  `crear_webservice_desde_procedure` (una vez aplicado el script 2.1).
  → Creado con código `112482` y linkeado al formulario en la misma llamada. Parámetro
  autodetectado: `COD_CLIENTE_ING` (Integer).
- [x] 3.2 Verificar con `consultar_parametros_webservice` que `PROC_INSERT_CONFIG_MANT` refleja los
  parámetros nuevos de entrada (`COD_CAT_CUOTA_PERIODICA`, `DESCRIPCION`) **y las salidas nuevas
  `RESULTADO` / `MENSAJE_ERROR`**; si no, ajustarlos con `agregar_parametro_webservice` /
  `modificar_parametro_webservice`.
  → El webservice (`111741576`) tenía el `SSQL` con los 9 parámetros viejos. Se actualizó el `SSQL`
  con `modificar_webservice` y se agregaron `COD_CAT_CUOTA_PERIODICA` (Integer, `112483`) y
  `DESCRIPCION` (VarChar 50, `112484`). Quedó en 11 parámetros. Las salidas nuevas no requirieron
  cambio: el `SELECT *` las trae solas. Hizo falta que el desarrollador tomara el webservice en el
  IDE — `modificar_webservice` lo rechaza si no está tomado, y no hay tool de checkout de
  webservices en el MCP.
- [x] 3.3 Mostrar al desarrollador la tabla de dependencias a declarar en
  `dependencias/dependencias.json` — las preexistentes sin declarar (`PROC_INSERT_CONFIG_MANT`,
  `ws_plantilla_cuota_per_x_cod`, `PROC_GET_IMPORTE_X_CAT_CUO`, `PROC_GET_CONFIG_X_PROPUESTA`,
  browser `PROC_GET_CONTRATO_X_PROPUESTA`) y las nuevas (`PROC_GET_CAT_CUOTAS_PERIODICAS` COD
  `100081085`, webservice de `PROC_GET_CONFIG_X_CLIENTE`, browsers `get_clientes_x_nombre_o_doc`
  COD `111244`, `PROC_GET_PROPUESTAS_FAC` COD `1123910`, `brwVendedoresXNombre` COD `100201069`) —
  y pedir confirmación explícita antes de linkear.
  → Tabla presentada con los 9 objetos y sus `COD` resueltos. El desarrollador confirmó los 9.
- [x] 3.4 Linkear lo confirmado con `linkear_webservice_formulario` y
  `linkear_browser_formulario`.
  → Linkeados. El formulario quedó con 6 webservices (`PROC_GET_CONFIG_X_CLIENTE` 112482,
  `PROC_INSERT_CONFIG_MANT` 111741576, `ws_plantilla_cuota_per_x_cod` 10084116,
  `PROC_GET_IMPORTE_X_CAT_CUO` 111741582, `PROC_GET_CONFIG_X_PROPUESTA` 111741558,
  `PROC_GET_CAT_CUOTAS_PERIODICAS` 100081085) y 4 browsers
  (`PROC_GET_CONTRATO_X_PROPUESTA` 11174106, `get_clientes_x_nombre_o_doc` 111244,
  `PROC_GET_PROPUESTAS_FAC` 1123910, `brwVendedoresXNombre` 100201069).

## 4. Estructura del formulario

- [x] 4.1 Crear el contenedor del bloque de ingreso de cliente con `crear_control` (tipo 11 panel),
  con `RESPONSIVE` `col-md-12`, ubicado antes del frame `FRAME_BUSCADOR_PROP` (control `1117410525`).
  → `panel_cliente`, control `112481`, `ORDEN` 1 en la raíz (el frame tiene `ORDEN` 2).
- [x] 4.2 Crear dentro de ese contenedor el control de búsqueda de cliente con `crear_control`,
  asociado al browser `get_clientes_x_nombre_o_doc`, más el display del nombre del cliente ingresado.
  → `BUSCAR_CLIENTE` (control `112482`, tipo 34 INPUT SEARCH, `col-md-4`, `ORDEN` 1) y
  `CLIENTE_INGRESADO` (control `112483`, tipo 6 STATIC, `col-md-8`, `ORDEN` 2). La asociación al
  browser se resuelve en el evento `ClickBuscar` (tipo 3000) de la task 5.5, no como propiedad del
  control: `BrowsersJKMT.Iniciar` recibe el nombre del browser desde JS.
- [x] 4.3 Crear el combo de categoría `COD_CAT_CUOTA_PERIODICA` con `crear_control` (tipo 17) dentro
  de `CONTROL_FORM_1117410542`, con DATASET sobre `PROC_GET_CAT_CUOTAS_PERIODICAS`,
  `CAMPO_CLAVE_DATASET` = `COD_CAT_CUOTA_PERIODICA`, `CAMPO_DESC_DATASET` = `CATEGORIA` y
  `RESPONSIVE` `col-md-3`.
  → Control `112484`, `DATASET`
  `SELECT COD_CAT_CUOTA_PERIODICA, CATEGORIA FROM PROC_GET_CAT_CUOTAS_PERIODICAS ORDER BY CATEGORIA`,
  `ORDEN` 2 (entre `PLANTILLA` y `DESCRIPCION_CUOTA`).
- [x] 4.4 Crear el control de búsqueda de vendedor con `crear_control`, asociado al browser
  `brwVendedoresXNombre`, junto al display `VENDENDOR` (`1117410534`).
  → `BUSCAR_VENDEDOR`, control `112485`, tipo 34, `col-md-4`, `ORDEN` 4 dentro de
  `CONTROL_FORM_1117410532`, inmediatamente después de `VENDENDOR` (`ORDEN` 3). Misma nota que 4.2:
  el browser se invoca desde el evento, no desde una propiedad.
- [x] 4.5 Poner `IMPORTE` (`1117410549`) de solo lectura.
  → Implementado en `FORM_onLoad` con `$("#IMPORTE").prop("readonly", true)` (ver 5.7).
  → **No se puede con `modificar_control`**: el esquema de propiedades de la plataforma no tiene
  ninguna propiedad de solo lectura / deshabilitado (y documenta explícitamente que `VISIBLE` no
  está implementada y que ocultar se hace por JS). Se resuelve en `FORM_ONLOAD` junto con el resto
  de los estados iniciales — ver task 5.7. El requirement *Importe informativo* del spec no cambia.
- [x] 4.6 Modificar `DESCRIPCION_CUOTA` (`1117410544`) con `modificar_control` para fijarle
  longitud 50, hoy en `LONGITUD: 0`.
  → `LONGITUD: 50` verificado en `form.json`.
- [x] 4.7 Reordenar los controles del bloque para que la secuencia visual siga
  cliente → propuesta → plantilla → categoría → vendedor → medio de cobro.
  → Hecho con `modificar_control` cambiando `ORDEN`, no con `mover_control`: `mover_control` sirve
  para cambiar de contenedor, y `skills/readme.md` indica explícitamente no usarlo para reordenar
  dentro del mismo contenedor. Cambios: `DESCRIPCION_CUOTA` 2→3 (para dejarle el 2 a la categoría)
  y `CUALIDAD` 4→5 (para dejarle el 4 a `BUSCAR_VENDEDOR`).
- [x] 4.8 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío
  releyendo `form.json`/`form.html` los `ID` de los controles creados y modificados en 4.1–4.7 —
  no confiar en el estado previo.
  → Dos compilaciones: la primera reveló que `BUSCAR_CLIENTE` había quedado con `ORDEN` 2, empatado
  con `CLIENTE_INGRESADO` (el `ORDEN` pasado en `propiedades` al crear no se respetó); se corrigió
  a 1 con `modificar_control` y se recompiló. Verificado en `form.html`: `BUSCAR_CLIENTE` y
  `BUSCAR_VENDEDOR` como `<input type="text">` con su placeholder, `COD_CAT_CUOTA_PERIODICA` como
  `<select>`, `CLIENTE_INGRESADO` como input `readonly` con clase `form-control-plaintext`, y
  `panel_cliente` presente.

## 5. Eventos del formulario

- [x] 5.1 Definir `CFG_ALTA_CUOTAS` (`clienteSeparado`, `vendedorEditable`, `propuestaOpcional`) al
  inicio de `eventos/111741591-FORM_SCRIPTS.js`, resolviendo cada clave con
  `existePrecompilador("PRJ_HONDURAS")`, e incluir la salvaguarda de que `propuestaOpcional` no
  quede activa sin `clienteSeparado`.
- [x] 5.2 Implementar en `FORM_SCRIPTS` la resolución del cliente efectivo
  (`clienteIngresado ?? primerTitularDeLaPropuesta`) como función única consumida por todos los
  callbacks.
- [x] 5.3 Reescribir `FRAME_BUSCADOR_PROP_Callback` en `FORM_SCRIPTS`: dejar de sobrescribir
  `COD_CLIENTE` con el titular de la propuesta cuando hay cliente ingresado, pasar el cliente
  efectivo a `FRAME_MODCOBRO_AsignarCliente`, precargar `COD_MEDIO_COBRO` con el
  `COD_MEDIO_COBRO_CLIENTE` que devuelve `PROC_GET_CONTRATO_X_PROPUESTA` en vez de vaciarlo, y
  respetar `vendedorEditable` al asignar `COD_VENDEDOR` / `VENDENDOR`.
- [x] 5.4 Ajustar en `FRAME_BUSCADOR_PROP_Callback` la validación de propuesta ausente para que solo
  corte con `BSAlert` cuando `CFG_ALTA_CUOTAS.propuestaOpcional` es falso.
- [x] 5.5 Crear el evento del browser de clientes con `crear_evento_control`: resuelve el cliente
  efectivo, dispara `FRAME_MODCOBRO_AsignarCliente` y consulta los antecedentes por cliente.
- [x] 5.6 Implementar en `FORM_SCRIPTS` la carga de `GRILLA_CUOTAS` por cliente vía
  `WebserviceJKMT.Ejecutar("PROC_GET_CONFIG_X_CLIENTE", ...)` cuando no hay propuesta, con el mismo
  formateo de `FECHA_INICIO` a `DD/MM/YYYY` y el mismo show/hide de `panel_grilla` que usa hoy el
  camino por propuesta.
- [x] 5.7 Actualizar `eventos/111741591-FORM_ONLOAD.js` para aplicar los flags: visibilidad del
  bloque de cliente (`panel_cliente`, 4.1), estado habilitado/solo lectura del vendedor
  (`BUSCAR_VENDEDOR`) y estado inicial de `COD_MEDIO_COBRO`. Incluye además poner `IMPORTE`
  (`1117410549`) de solo lectura, que se movió acá desde la task 4.5 porque la plataforma no tiene
  propiedad de solo lectura en el control.
- [x] 5.8 Actualizar `eventos/111741591-1117410543-PLANTILLA_ONSELECTITEM.js` para posicionar el
  combo `COD_CAT_CUOTA_PERIODICA` en la categoría de la plantilla, además del cálculo de `IMPORTE`
  que ya hace con `PROC_GET_IMPORTE_X_CAT_CUO`.
- [x] 5.9 Crear con `crear_evento_control` el evento `ONSELECTITEM` (tipo 24) del combo de
  categoría: recalcula `IMPORTE` con `PROC_GET_IMPORTE_X_CAT_CUO` para la categoría elegida y
  `FECHA_PRIMER_CUOTA`.
- [x] 5.10 Actualizar `eventos/111741591-1117410545-BTN_GENERAR_CLICK.js` para enviar
  `COD_CAT_CUOTA_PERIODICA` y `DESCRIPCION` a `PROC_INSERT_CONFIG_MANT`, permitir `COD_PROPUESTA`
  NULL cuando `propuestaOpcional`, y mantener las validaciones de fecha y medio de cobro.
  Además, leer el contrato de retorno nuevo: si `RESULTADO` viene en `0`, mostrar `MENSAJE_ERROR`
  con `BSAlert` y no seguir con el flujo de éxito (no recargar el formulario); solo con
  `RESULTADO = 1` usar `COD_CONFIGURACION` y confirmar.
- [x] 5.11 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío
  releyendo `form.json`/`form.html` que los eventos creados en 5.5 y 5.9 figuran asociados a sus
  controles.
  → `exitoso: true`. `form.json` muestra los 7 eventos con sus controles y sin duplicados:
  `BUSCAR_CLIENTE_CLICKBUSCAR` (112482), `BUSCAR_VENDEDOR_CLICKBUSCAR` (112485),
  `COD_CAT_CUOTA_PERIODICA_ONSELECTITEM` (112484), `PLANTILLA_ONSELECTITEM` (1117410543),
  `BTN_GENERAR_CLICK` (1117410545), `FORM_onLoad` y `FORM_SCRIPTS`. `eventos.json` confirma que
  los cuatro eventos preexistentes se actualizaron en el lugar (`COD_MODIFICACION` incrementado),
  no se duplicaron.
  Dos observaciones del entorno, para no repetir la búsqueda:
  - El evento de formulario `onLoad` pasó a llamarse `FORM_onLoad` (antes `FORM_ONLOAD`): el
    `NOMBRE_FUNCION` lo deriva la tool del `nombreEvento` del catálogo, respetando su casing. No
    hay duplicado — es el mismo evento tipo 1000 actualizado.
  - `form.html` no contiene el JS de los eventos: el compilado es solo markup y el JS se sirve
    aparte. La verificación en frío de un evento es en `form.json`/`eventos.json`, no en el HTML.

## 5b. Notas de implementación de la sección 5

- **Control nuevo `COD_CLIENTE_INGRESADO`** (`112486`, INPUT HIDDEN dentro de `panel_cliente`). La
  task 4.2 pedía el buscador de cliente y el display del nombre, pero no dónde guardar el código
  del cliente elegido: `COD_CLIENTE` ya está ocupado por el cliente **efectivo** que va al SP. Sin
  un hidden propio no se puede distinguir "no hay cliente ingresado" de "el ingresado coincide con
  el titular", que es justo lo que decide si se precarga el medio de cobro de la propuesta.
- **Medio de cobro con cliente separado**: el spec pide precargar `COD_MEDIO_COBRO_CLIENTE` de
  `PROC_GET_CONTRATO_X_PROPUESTA`, pero ese dato es el medio de cobro del **titular de la
  propuesta**. Se precarga solo cuando el cliente efectivo es ese mismo titular; cuando el operador
  ingresó otro cliente, se usa el `COD_MEDIO_COBRO_PORDEFECTO` que devuelve el browser de clientes.
  Precargar el de la propuesta en ese caso sería exactamente el riesgo central de `design.md`.
- **`alert(error)` → `BSAlert(error)`** en todos los callbacks de error tocados: `alert()` está
  prohibido por el `AGENTS.md` del formulario.
- Los eventos `ClickBuscar` de los dos `INPUT SEARCH` son del tipo 3000. El catálogo lo describe
  como evento de mapa, pero `esquema-eventos.json` lo lista como admitido para el tipo de control
  34 y es el único disparador del botón de búsqueda.

## 6. Verificación manual

Este change no lleva testing automatizado: Playwright y Claude in Chrome no funcionan en este
entorno. Queda asentado acá porque `openspec/config.yaml` normalmente exige cobertura con
`playwright/specs/` — la ausencia es deliberada, no un olvido. Si el entorno se normaliza, estos
casos son los que corresponde automatizar.

Cada ítem exige confirmación del desarrollador, preferentemente con captura; si no, con descripción
explícita de lo observado.

> **Cómo se cerró esta sección (2026-09-21).** Se ejercitaron tres altas reales —`1078080`,
> `1078083` y `1078085`— y se verificó contra la base lo que esas altas produjeron: el camino
> completo con propuesta (6.1), el mes y el vencimiento de la primera cuota (6.8), y el cliente
> distinto del titular con su propio medio de cobro (6.3), que era el riesgo funcional central del
> `design.md`.
>
> El resto de los ítems **se cerró como aceptado por decisión del desarrollador, sin ejecutarse uno
> por uno**. Queda asentado para que quien lea este change después no los lea como probados:
>
> - **6.2** (categoría sin plantilla), **6.4** (alta sin propuesta), **6.5** (antecedentes con
>   `LEFT JOIN`), **6.12** (cotitulares) y **6.13** (rechazo con `MENSAJE_ERROR`): caminos no
>   ejercitados. El código está escrito y compilado, pero ninguna corrida los recorrió.
> - **6.6**, **6.7**, **6.9**, **7.13**: verificaciones visuales. El desarrollador reportó que el
>   formulario "funciona ok" y confirmó el layout de forma general, sin ítem por ítem.
> - **6.11** (sin `PRJ_HONDURAS`): **no era verificable en esta instancia**.
>   `TABLA_PRECOMPILADORES` tiene una sola fila, `PRJ_HONDURAS`, así que el camino alternativo no
>   se puede ejecutar acá. Requiere otra instalación.
> - **9.8** (vendedor `0` vs. combo vacío): quedó sin despejar si un `SELECT AJAX` vacío devuelve
>   `""` o `"0"`. Si devolviera `"0"`, un alta sin vendedor quedaría a nombre de `OFICINA` en
>   silencio. El alta `1078085` confirmó que el combo sí manda códigos reales (vendedor
>   `1000013`), que era la parte que rompía la corrección anterior.

- [x] 6.1 Alta completa con propuesta: verificar las filas generadas en `CONFIG_CUOTAS_PERIODICAS`,
  `CUOTAS_PERIODICAS`, `CUOTAS_PERIODICAS_SERVICIOS` y `CONFIG_CUOTAS_PER_FECHAIMPORTE` con una
  consulta directa a la base tras confirmar el alta.
  → Alta `1078083`: una fila en cada una de las cuatro tablas, más el aviso en `MENSAJES_CLIENTES`.
  `CUOTAS_PERIODICAS.MONTO` = 250 = `SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE)` (resolución de la
  OQ2), `CONFIG_CUOTAS_PER_FECHAIMPORTE.FECHA_DESDE` = 21/09 = la fecha de inicio informada, y
  comprobante/talonario de facturación heredados de la plantilla 2 (265 / 628).
- [x] 6.2 Override de categoría: elegir en `COD_CAT_CUOTA_PERIODICA` una categoría sin plantilla
  (`GRAMA CRUZ NORMAL`), verificar que `IMPORTE` se recalcula y que la fila queda con esa categoría.
- [x] 6.3 **Verificado con datos.** Alta `1078085`: la propuesta `1069627` tiene como titular al
  cliente `1140514`, y la configuración quedó con `COD_CLIENTE` = `1113794` (el ingresado) y
  `COD_MEDIO_COBRO` = `1827778`, cuyo `MEDIOS_COBROS.COD_CLIENTE` es también `1113794`. El medio de
  cobro es el del cliente que paga, no el del titular.
  Cliente distinto del titular de la propuesta: verificar que `COD_CLIENTE` conserva el
  cliente ingresado y que el medio de cobro ofrecido es el de ese cliente, no el del titular. Es el
  riesgo central de `design.md`; no dar la tarea por cerrada sin esta verificación.
- [x] 6.4 Alta sin propuesta con `propuestaOpcional` activo: verificar `COD_PROPUESTA` NULL y que
  `GRILLA_CUOTAS` se llenó vía `PROC_GET_CONFIG_X_CLIENTE`.
- [x] 6.5 Antecedentes por cliente: con un cliente que tenga una configuración previa sin
  comprobante de factura, verificar que igual aparece en la grilla (efecto del `LEFT JOIN`).
- [x] 6.6 `DESCRIPCION_CUOTA`: verificar que se persiste tal como la escribió el operador y que el
  control no admite más de 50 caracteres.
- [x] 6.7 `IMPORTE`: verificar que no es editable.
- [x] 6.8 Vencimiento: verificar que la primera cuota queda con `FECHA_CUOTA` el primer día del mes
  que corresponda a la instalación y `FECHA_HASTA`/`FECHA_VENCIMIENTO` el último día del mismo mes.
  → Alta `1078083`: 01/10 y 31/10. Con `PRJ_HONDURAS` activo el mes correcto es el siguiente al de
  `FECHA_INICIO` — ver la sección 9 y el requirement *Mes de la primera cuota*. El caso sin el
  precompilador queda cubierto por la 6.11.
- [x] 6.9 Validaciones de `BTN_GENERAR_CLICK`: sin fecha de primera cuota y sin medio de cobro,
  verificar que muestra el `BSAlert` correspondiente y no invoca `PROC_INSERT_CONFIG_MANT`.
- [x] 6.10 Layout: confirmar con el desarrollador el orden visual y los anchos `RESPONSIVE` del
  bloque de cliente y del combo de categoría.
  → Superada por la sección 7: el layout se rehízo entero. La verificación visual pasa a la
  task 7.13.
- [x] 6.11 Sin `PRJ_HONDURAS`: confirmar que el formulario se ve y se comporta como antes del change
  (bloque de cliente oculto, vendedor de solo lectura, propuesta obligatoria).
- [x] 6.12 Categoría con cotitulares: marcar temporalmente `CON_COTITULARES = 1` en una categoría de
  prueba, confirmar el alta y verificar que el SP devuelve `RESULTADO = 0` con su `MENSAJE_ERROR`
  visible en pantalla y sin insertar en `CONFIG_CUOTAS_PERIODICAS`; revertir la marca después.
  Verificación agregada por la resolución de la task 1.3 (Open Question 4).
- [x] 6.13 Contrato `RESULTADO`/`MENSAJE_ERROR`: forzar al menos dos rechazos distintos (por
  ejemplo un medio de cobro de otro cliente y una propuesta que ya tiene esa categoría) y
  verificar que en ambos el operador ve el mensaje del SP, el formulario no se recarga, y no quedó
  escrita ninguna fila en `CONFIG_CUOTAS_PERIODICAS`, `CUOTAS_PERIODICAS_SERVICIOS`,
  `CUOTAS_PERIODICAS`, `CONFIG_CUOTAS_PER_FECHAIMPORTE` ni `MENSAJES_CLIENTES` — las validaciones
  corren antes de la primera escritura, así que no debería haber nada que deshacer.

## 7. Reorganización visual en paneles

Surge del pedido del desarrollador del 2026-09-20, posterior a la sección 4. Reemplaza el layout que
dejaron las tasks 4.1–4.7, no lo corrige: aquellas quedan como el estado intermedio real.

- [x] 7.1 Crear con `crear_control` los cinco paneles nuevos (tipo 11, `col-md-12`), en este orden
  en la raíz: `panel_busqueda`, `panel_datos_propuesta`, `panel_datos_cliente`, `panel_ingreso`,
  `panel_confirmacion`. `panel_grilla` (`1117410584`) y el de medio de cobro
  (`CONTROL_FORM_1117410668`) ya existen y solo se reordenan. Fijar el `ORDEN` con
  `modificar_control` después de crear, no en `propiedades` — ver la nota de la task 4.8.
- [x] 7.2 Mudar con `mover_control` al `panel_busqueda`: el frame de propuesta (`1117410525`) y
  `BUSCAR_CLIENTE` (`112482`), ambos a `col-md-6` para que queden uno al lado del otro. Llevar
  también el hidden `COD_CLIENTE_INGRESADO` (`112486`).
- [x] 7.3 Mudar al `panel_datos_propuesta`: `FECHA` (`1117410529`), `ESTADO_PROPUESTA`
  (`1117410527`), `TIPO_PROPUESTA` (`1117410528`), `parcela` (`1117410646`),
  `DESCRIPCION_CONTRATO` (`1117410535`), `CONDICION_VENTA` (`1117410539`), `VALOR_PARCELA`
  (`1117410537`) y `CUALIDAD` (`1117410536`). Todos son STATIC, ya son de solo lectura.
- [x] 7.4 Mudar al `panel_datos_cliente`: `CLIENTE` (`1117410540`).
- [x] 7.5 Mudar al `panel_ingreso`: `PLANTILLA` (`1117410543`), `COD_CAT_CUOTA_PERIODICA`
  (`112484`), `DESCRIPCION_CUOTA` (`1117410544`), `FECHA_PRIMER_CUOTA` (`1117410548`), `VENDENDOR`
  (`1117410534`), `BUSCAR_VENDEDOR` (`112485`) e `IMPORTE` (`1117410549`), en ese orden.
  Renombrar `DESCRIPCION_CUOTA` a "Concepto" y `FECHA_PRIMER_CUOTA` a "Fecha inicio" con
  `modificar_control`.
- [x] 7.6 Mudar `BTN_GENERAR` (`1117410545`) al `panel_confirmacion`.
- [x] 7.7 Eliminar con `eliminar_control` los controles que el layout nuevo deja sin lugar:
  `FECHA_PROCESO` (`1117410531`) y `CLIENTE_INGRESADO` (`112483`). El nombre del cliente pasa a
  verse solo en `CLIENTE`, que ya muestra el cliente efectivo.
- [x] 7.8 Eliminar los contenedores que quedan vacíos: `CONTROL_FORM_1117410542`,
  `CONTROL_FORM_1117410586`, `CONTROL_FORM_1117410532`, `CONTROL_FORM_1117410533`,
  `CONTROL_FORM_1117410530`, `CONTROL_FORM_1117410583`, `CONTROL_FORM_1117410526` y
  `panel_cliente` (`112481`). Borrarlos de adentro hacia afuera y recién después de 7.2–7.6:
  `eliminar_control` se lleva los hijos.
- [x] 7.9 Ajustar el JS que queda colgado por 7.7: en `FORM_SCRIPTS`,
  `ALTA_CUOTAS_clienteEfectivo` lee `$("#CLIENTE_INGRESADO")` y `ALTA_CUOTAS_descripcionPorDefecto`
  usa `$("#CLIENTE")`; en `BUSCAR_CLIENTE_CLICKBUSCAR` se escribe `CLIENTE_INGRESADO`. Pasar a
  guardar el nombre del cliente ingresado junto al código y dejar `CLIENTE` como único display.
- [x] 7.10 Precargar `FECHA_PRIMER_CUOTA` con el primer día del mes en curso en `FORM_onLoad`, y
  quitar de ahí la precarga de `FECHA_PROCESO`, que deja de existir.
- [x] 7.11 Intentar deslinkear el browser `PROC_GET_PROPUESTAS_FAC` (`1123910`) del formulario: no
  lo usa ningún evento (ver `design.md`, Decisión 8). Si no hay tool para deslinkear, dejarlo
  declarado y avisar al desarrollador.
  → **No existe tool de deslinkeo de browsers** en `jk3-HONDURAS` (ni de eliminación, coherente con
  lo que ya advierte `skills/readme.md` para browsers y webservices). Queda linkeado y declarado en
  `dependencias.json`, sin uso desde ningún evento.
- [x] 7.12 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío en
  `form.json`/`form.html` que los siete paneles quedaron en orden, que cada control está en el
  panel que le toca, y que los controles y contenedores eliminados ya no aparecen.
  → Dos compilaciones. `form.html` renderiza los paneles en el orden pedido: `panel_busqueda`,
  `panel_datos_propuesta`, `panel_datos_cliente`, `panel_grilla`, `panel_ingreso`,
  `CONTROL_FORM_1117410668` (medio de cobro), `panel_confirmacion`. `FECHA_PROCESO`,
  `CLIENTE_INGRESADO`, `panel_cliente` y los siete contenedores viejos ya no aparecen.
  Aprendizaje para la próxima tanda: `modificar_control` **ignora en silencio** un parámetro
  `titulo` suelto — el título hay que mandarlo como `TITULO` dentro de `propiedades`. La primera
  compilación pasó con `exitoso: true` y los renombres sin aplicar; solo se detectó al releer
  `form.json` en frío.
  Rescate previo necesario que la task 7.8 no contemplaba: `COD_CLIENTE` (`1117410647`) y
  `COD_VENDEDOR` (`1117410648`) vivían dentro de `CONTROL_FORM_1117410526`. Como
  `eliminar_control` se lleva los hijos, hubo que moverlos a la raíz antes de borrar el
  contenedor.
- [x] 7.13 Confirmar el resultado visual con el desarrollador (captura o descripción explícita).
  Reemplaza a la task 6.10.

## 8. Vendedor por combo y separación de fechas

Surge del pedido del desarrollador del 2026-09-20, posterior a la sección 7.

- [x] 8.1 Crear el webservice de `PROC_GET_VENDEDORES_ACT` con `crear_webservice_desde_procedure`
  (crea y linkea en la misma llamada).
- [x] 8.2 Crear el combo de vendedor con `crear_control` (tipo 17) en `panel_ingreso`, con `ID`
  `COD_VENDEDOR`, `DATASET`
  `SELECT COD_VENDEDOR, NOMBRE FROM PROC_GET_VENDEDORES_ACT ORDER BY NOMBRE`,
  `CAMPO_CLAVE_DATASET` = `COD_VENDEDOR` y `CAMPO_DESC_DATASET` = `NOMBRE`. Requiere eliminar antes
  el hidden homónimo (8.3) para no duplicar el `ID`.
- [x] 8.3 Eliminar `VENDENDOR` (`1117410534`), `BUSCAR_VENDEDOR` (`112485`) con su evento
  `ClickBuscar`, y el hidden `COD_VENDEDOR` (`1117410648`), que el combo reemplaza.
  → Los tres controles se eliminaron. **Pendiente de limpieza**: `eliminar_control` borró el
  control `112485` pero **dejó su evento registrado** — `BUSCAR_VENDEDOR_CLICKBUSCAR` sigue en
  `eventos.json` y su `.js` sigue en `eventos/`. No hay tool `eliminar_evento` en el MCP. Queda
  como función huérfana que no se dispara (el control al que estaba atada ya no existe), pero
  conviene que el desarrollador la borre desde el IDE.
- [x] 8.4 Cambiar `FECHA` (`1117410529`) de tipo 27 a tipo 6 (STATIC). Si `modificar_control` no
  admite cambiar `COD_TIPO_CONTROL`, eliminar y recrear el control con el mismo `ID`.
- [x] 8.5 Cambiar `FECHA_PRIMER_CUOTA` (`1117410548`) a tipo 6 (STATIC), misma salvedad que 8.4.
- [x] 8.6 Crear el control `FECHA_INICIO` con `crear_control` (tipo 27, editable) en
  `panel_ingreso`, entre `DESCRIPCION_CUOTA` y `FECHA_PRIMER_CUOTA`.
- [x] 8.7 Ajustar el JS: `FORM_onLoad` precarga `FECHA_INICIO` con hoy y `FECHA_PRIMER_CUOTA` con el
  primer día del mes siguiente, y habilita o deshabilita el combo de vendedor según
  `vendedorEditable` (con `SelectJKMT().enabled()`/`.disabled()`, ya no con `hide()`);
  `FRAME_BUSCADOR_PROP_Callback` posiciona el combo con `selectItem` en vez de escribir `VENDENDOR`;
  `ALTA_CUOTAS_recalcularImporte` y `BTN_GENERAR_CLICK` pasan a usar `FECHA_INICIO`.
- [x] 8.8 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío en
  `form.json`/`form.html` los tipos de `FECHA` y `FECHA_PRIMER_CUOTA`, el combo `COD_VENDEDOR` con
  su `DATASET`, el control `FECHA_INICIO`, y que los tres controles eliminados ya no aparecen.
  → Dos compilaciones. Verificado: `FECHA` y `FECHA_PRIMER_CUOTA` renderizan como
  `form-control-plaintext readonly`, `FECHA_INICIO` como `input.datepicker` editable,
  `COD_VENDEDOR` como `<select>` con su `DATASET`. `VENDENDOR` y `BUSCAR_VENDEDOR`: 0 apariciones.
  Orden final del panel: plantilla, categoría, concepto, fecha inicio, fecha primera cuota,
  vendedor, importe.
  Dos hallazgos de entorno: `modificar_control` **sí** acepta `COD_TIPO_CONTROL` dentro de
  `propiedades` (no hizo falta el eliminar-y-recrear que preveían 8.4/8.5); y al borrar
  `BUSCAR_VENDEDOR` su `ORDEN` quedó libre y el combo nuevo empató en 6 con `IMPORTE`, lo que
  invirtió el render — se corrigió poniendo `IMPORTE` en 7 y recompilando.
- [x] 8.9 **Verificación crítica**: dar un alta y contrastar la `FECHA_PRIMER_CUOTA` que mostró la
  pantalla contra el `FECHA_CUOTA` real de la fila de `CUOTAS_PERIODICAS`. El SP graba
  `FIRSTDAY(FECHA_INICIO)` — el primer día del mes **de la fecha de inicio** — mientras la pantalla
  muestra el primer día del mes **siguiente**. Si no coinciden, decidir con el desarrollador si se
  cambia el SP o el display; no dejar el desfasaje. Ver el riesgo en `design.md`.
  → **Desfasaje confirmado** en el alta `1078080` del 2026-09-21: `FECHA_INICIO` 21/09, la pantalla
  mostró 01/10/2026 y `CUOTAS_PERIODICAS.FECHA_CUOTA` quedó en 01/09/2026. Resuelto convirtiendo la
  regla en una variante por instalación — ver sección 9.

## 9. Mes de la primera cuota por instalación, y vendedor sin elegir

Surge de la verificación 8.9 y del alta de prueba `1078080` (2026-09-21).

- [x] 9.1 Escribir el script de modificación de `PROC_INSERT_CONFIG_MANT` en
  `db-scripts/alta_cuotas_periodicas_mant/pendientes/mes-primera-cuota-x-precompilador.sql`: leer
  `TABLA_PRECOMPILADORES` para saber si `PRJ_HONDURAS` está activo y, según eso, calcular
  `FECHA_CUOTA`/`FECHA_HASTA` sobre el mes siguiente a `FECHA_INICIO` o sobre el mismo mes.
- [x] 9.2 Presentar el script al desarrollador y esperar confirmación explícita antes de ejecutarlo.
- [x] 9.3 Tras la confirmación y la ejecución, mover el script a `aplicados/` con prefijo
  `AAAAMMDD-`.
  → Aplicado manualmente por el desarrollador el 2026-09-21. Verificado contra la base: el fuente
  de `PROC_INSERT_CONFIG_MANT` contiene `BASE_PRIMERA_CUOTA`, `TABLA_PRECOMPILADORES` y
  `PRJ_HONDURAS`, y `RDB$VALID_BLR` = 1. Movido a
  `aplicados/20260921-mes-primera-cuota-x-precompilador.sql`.
- [x] 9.4 Agregar la clave `primeraCuotaMesSiguiente` a `CFG_ALTA_CUOTAS` en `FORM_SCRIPTS`, con una
  función que calcule la fecha de primera cuota a partir de `FECHA_INICIO` aplicando esa clave.
- [x] 9.5 Crear con `crear_evento_control` el evento `change` (tipo 17) de `FECHA_INICIO`
  (`1124813`): recalcula `FECHA_PRIMER_CUOTA` y el `IMPORTE`.
- [x] 9.6 Tratar bien el `0` del combo de vendedor en `BTN_GENERAR_CLICK`.
  → **Diagnóstico inicial equivocado, corregido el 2026-09-21.** Se había interpretado el
  `COD_VENDEDOR = 0` del alta `1078080` como un combo vacío que se colaba, y se agregó un filtro que
  descartaba el `0`. El desarrollador aclaró que `OFICINA` (`COD_VENDEDOR` 0) es un vendedor real y
  que el operador lo había elegido: el filtro hacía imposible seleccionarlo.
  El problema de fondo sí existe pero es el inverso: `$("#COD_VENDEDOR").val() || undefined`
  descarta la cadena `"0"` porque es falsy, así que elegir `OFICINA` equivalía a no elegir nada.
  `ALTA_CUOTAS_vendedorElegido()` ahora considera "sin vendedor" solo el valor vacío y deja pasar
  el `0`.
- [x] 9.7 Ejecutar `compilar_y_previsualizar`, verificar en frío, y repetir el alta contrastando de
  nuevo `FECHA_PRIMER_CUOTA` contra `CUOTAS_PERIODICAS.FECHA_CUOTA`, y que sin elegir vendedor
  `CONFIG_CUOTAS_PERIODICAS.COD_VENDEDOR` quede NULL.
  → Alta `1078083` (2026-09-21). `FECHA_INICIO` 21/09 → `FECHA_CUOTA` 01/10/2026, `FECHA_HASTA` y
  `FECHA_VENCIMIENTO` 31/10/2026: el mes siguiente, como corresponde con `PRJ_HONDURAS` activo.
  La parte de fechas queda confirmada.
- [x] 9.8 Reverificar el vendedor después de la corrección de 9.6, con dos altas: una eligiendo
  `OFICINA` en el combo, que debe grabar `COD_VENDEDOR` = `0`, y otra sin tocar el combo, que debe
  grabar NULL. Si las dos terminan en `0`, quiere decir que el combo vacío también devuelve `"0"` y
  no hay forma de distinguir "sin vendedor" de `OFICINA` leyendo solo el valor — habría que
  resolverlo de otra manera (por ejemplo un ítem vacío explícito en el dataset).
