## 1. Frontend — abm/frame_domicilios (evento FORM_SCRIPTS ya existente)

- [x] 1.1 En `cargarDomicilioExistente`, agregar fallback a `resultados[0].NOMBRE_CALLE` cuando
  `resultados[0].CALLE` viene vacío/nulo, editando directo el `.js` del evento existente en
  `eventos/` (sin tool MCP — es código de evento ya existente). Verificar releyendo el archivo tras
  el cambio que el fallback está presente.
- [x] 1.2 En `FDOMICILIO_armardireccion` (rama `else`, caso Argentina/Arevalo), eliminar la
  reconcatenación sobre `FDomicilio_txtdireccionAux` que causa el duplicado. Editar directo el `.js`
  del evento existente. Verificar releyendo el archivo tras el cambio.
- [x] 1.3 Resetear `FDomicilio_contadorCargaDomicilio` a su valor inicial al comienzo de
  `cargarDomicilioExistente`, en vez de dejarlo acumulado entre cargas de distintos registros en la
  misma sesión de navegador. Editar directo el `.js` del evento existente.
- [x] 1.4 Compilar y previsualizar `abm/frame_domicilios` con `compilar_y_previsualizar`, esperar
  `exitoso: true`, y releer en frío el `.js` de `FORM_SCRIPTS` para confirmar que los 3 cambios
  quedaron persistidos.

## 2. Backend — PROC_INSERT_DOMICILIO_WEB / PROC_MODIF_DOMICILIO_WEB

- [x] 2.1 Escribir el script SQL con el fix de ambos SPs (rama `ELSE` de cada uno: agregar
  barrio/localidad/provincia a `DIRECCION` vía el mismo JOIN contra `BARRIOS`/`LOCALIDADES`/
  `PROVINCIAS` que ya usa la rama hermana `IF :CALLE <> ''`) en
  `db-scripts/frame_domicilios/pendientes/corregir-direccion-sin-calle-resuelta.sql`, sin ejecutarlo
  contra la base. Verificar que el script contempla ambos SPs y preserva la firma exacta (mismos
  parámetros de entrada y campos de salida) de cada uno.
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de aplicar el script. Solo tras
  confirmación, ejecutarlo (vía `query_database` si el agente puede) y mover el archivo a
  `db-scripts/frame_domicilios/aplicados/` con prefijo `AAAAMMDD-`; si el agente no puede ejecutarlo,
  pedir al desarrollador que lo corra manualmente y mover el archivo a `aplicados/` recién cuando
  confirme que lo aplicó. (El desarrollador lo ejecutó él mismo en la instancia DESARROLLO y validó
  el resultado con 3 casos de prueba; confirmado también vía `extract_ddl` que el fix está presente.
  Movido a `aplicados/20260915-corregir-direccion-sin-calle-resuelta.sql`.)

## 3. Verificación de impacto en consumidores compartidos

- [x] 3.1 Tras aplicar el script (tarea 2.2), verificar manualmente un alta y una modificación de
  domicilio con calle vacía y barrio asignado en `abm/proveedores` (tiene lógica propia en
  `FORM_ONBEFOREUPDATERECORD`/`FORM_SCRIPTS` sobre estos SPs) y en
  `abm/actualizacion_clientes_publicos` (lógica propia en `FORM_SCRIPTS`) — confirmar que
  `DIRECCION` incluye ahora barrio/localidad/provincia y que el resto del formulario no se ve
  afectado. Confirmado por el desarrollador.
- [x] 3.2 Verificar que un alta/modificación con calle resuelta (no vacía) en `abm/frame_domicilios`
  sigue armando `DIRECCION` igual que antes del cambio (sin regresión en la rama `IF` que no se
  tocó). (Validado a nivel SP: el caso de control con `COD_CALLE` resuelto, corrido por el
  desarrollador, dio `DIRECCION` = "AV. AVIADORES DEL CHACO 1234 SAN JOSE, ASUNCION, PARAGUAY
  Test tk5997 - calle resuelta", exactamente el formato de la rama `IF` sin tocar.)

## 4. Verificación de los 3 casos reportados

- [x] 4.1 Con los domicilios de prueba de La Naturaleza (`COD_DOMICILIO` 33413, 33431, 33432),
  confirmar en `abm/clientes` (solapa "Domicilio Personal") que el campo "Calle" ya no queda vacío.
  Esos `COD_DOMICILIO` puntuales no existen en DESARROLLO (pertenecen a otra instancia/base), pero el
  mismo escenario se verificó con un caso real equivalente de esta instancia: `COD_CLIENTE` 40971,
  domicilio personal 39588 (`COD_CALLE` vinculado a "COMISARIA", `CALLE` texto libre en NULL) — tras
  quitar `PRJ_PARAGUAY` de `TABLA_PRECOMPILADORES` (ver nota debajo), el campo "Calle" en
  `abm/clientes` muestra "COMISARIA" en vez de quedar vacío. Confirmado por Playwright (tarea 5.1).
- [x] 4.2 Confirmar en `abm/consultageneralcliente` ("Dom Particular") que la dirección ya no
  aparece duplicada para esos mismos domicilios. Confirmado por el desarrollador con un domicilio
  de prueba dado de alta con calle vacía + barrio.
- [x] 4.3 Confirmar en el contrato impreso (`gpaviotti.com.ar:9080/cliente/contrato/contratofuneriopdf`)
  que el domicilio sale sin duplicado y con localidad, para al menos uno de esos casos. Confirmado
  por el desarrollador.

> **Nota (bloqueo de entorno — resuelto):** en la instancia DESARROLLO, `TABLA_PRECOMPILADORES`
> tenía `PRJ_PARAGUAY` y `PRJ_CHILE` activos junto con `PRJ_ARGENTINA`, y como
> `PROC_EXISTE_PRECOMPILADOR` no filtra por empresa/sesión, el `if/else if` de
> `cargarDomicilioExistente` (para Causa 1) y de `FDOMICILIO_armardireccion` (para Causa 2)
> chequeaba esos precompiladores antes que la rama Argentina/Arevalo — siempre ganaban, para
> cualquier cliente/domicilio. El desarrollador quitó ambos de la tabla en DESARROLLO (solo queda
> `PRJ_ARGENTINA`), lo que desbloqueó **ambas causas** para verificación por UI (4.1/5.1 y 5.2).
> La Causa 3 (backend) no depende de ningún precompilador y ya estaba validada a nivel SP (sección
> 2) desde antes de este desbloqueo.
>
> Efecto colateral: con `PRJ_PARAGUAY`/`PRJ_CHILE` fuera, ya no queda ningún precompilador de país
> distinto de Argentina activo en esta instancia — ver nota de la sección 7.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/frame_domicilios.spec.js` (o el spec existente que
  cubra `abm/clientes` si ya existe) con un caso que cargue un domicilio con `COD_CALLE` vinculado y
  `CALLE` vacío, y verifique que el campo "Calle" no queda vacío. Escrito y corrido con
  `npm test -- specs/frame_domicilios.spec.js` — passed.
- [x] 5.2 Agregar un caso que edite y guarde un domicilio dos veces en la misma sesión (rama
  Argentina/Arevalo) y verifique que "Direccion" no acumula texto duplicado. Escrito y corrido
  contra el cliente real 40971 (domicilio 39588): se disparó el recálculo del preview 12 veces
  seguidas sin recargar la página, y el resultado nunca volvió a incluir la `DIRECCION` original
  persistida ("SIN DATOS S/N") — passed. El test no guarda nada (`grabarDomicilioExistente` nunca se
  invoca, confirmado que `FDomicilio_txtdireccion` no viaja al webservice), así que no hay riesgo de
  persistir un cambio sobre el cliente real; confirmado con `query_database` que
  `DOMICILIOS.ALTURA_EXACTA`/`DIRECCION` de ese domicilio no cambiaron tras correr el spec.
- [x] 5.3 Agregar un caso que dé de alta/modifique un domicilio con calle vacía y barrio asignado, y
  verifique (vía consulta a `abm/consultageneralcliente` o lectura directa del dato mostrado) que la
  dirección resultante incluye barrio/localidad/provincia. Realizado y confirmado por el
  desarrollador (ver también 4.2).

## 6. Testing con Claude in Chrome

- [x] 6.1 Ejercitar interactivamente los 3 casos reportados en el ticket (`abm/clientes`,
  `abm/consultageneralcliente`, contrato impreso) contra la instancia real antes de fijarlos en los
  specs de Playwright de la tarea 5, para confirmar el comportamiento esperado con los domicilios de
  prueba de La Naturaleza. Los `COD_DOMICILIO` de La Naturaleza no existen en DESARROLLO; la
  exploración interactiva equivalente se hizo directamente con Playwright (más reproducible que
  Claude in Chrome para este caso) contra el cliente real 40971, cubriendo `abm/clientes` (Causa 1 y
  2, ambas confirmadas). `abm/consultageneralcliente` y el contrato impreso dependen de la Causa 3
  con datos de prueba nuevos — mismo pendiente que 4.2/4.3/5.3.

## 7. Verificación manual

- [x] 7.1 Verificar manualmente al menos un caso de alta/modificación en cada rama de país que no se
  tocó (Colombia, México, Ecuador, Chile, Paraguay) si el precompilador correspondiente está
  disponible para pruebas, confirmando que el armado de dirección no sufrió regresión. Requiere
  confirmación del desarrollador (captura o descripción explícita de lo visto).

  El desarrollador fue dejando en `TABLA_PRECOMPILADORES` una rama a la vez (nunca dos juntas —
  con más de una activa, `cargarDomicilioExistente` y `FDOMICILIO_armardireccion` chequean cada
  una en un orden distinto entre sí y el resultado queda mezclado, no representativo de ningún
  despliegue real):

  - **Chile** (`PRJ_CHILE` único activo): con el guard de carga agotado (12 cambios de Altura
    Exacta sin guardar, cliente 40971), `FDomicilio_txtdireccion` quedó en
    `"COMISARIA 512, SANTA ANA SAN LORENZO PARAGUAY"` — exactamente el formato de esa rama (no
    tocada por este change), sin duplicado ni error. Captura:
    `playwright/test-results/tk5997-verificacion-rama-chile.png`.
  - **Paraguay** (`PRJ_PARAGUAY` único activo): mismo procedimiento, `FDomicilio_txtdireccion`
    quedó en `"COMISARIA 512, , SANTA ANA SAN LORENZO PARAGUAY - Paraguay"` — coincide con la
    plantilla de esa rama (la coma doble es por `OBSERVACIONES` vacío, preexistente, no
    introducido por este fix). Captura:
    `playwright/test-results/tk5997-verificacion-rama-paraguay.png`.

  Colombia/México/Ecuador no se llegaron a activar/probar — el desarrollador dio la sesión de
  implementación por finalizada con Chile y Paraguay confirmados.
