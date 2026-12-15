## 1. Respaldo previo del procedure (antes de tocar nada)

- [x] 1.1 Extraer la definición actual de `PROC_PROCESAR_PAGOS_YF` byte-exacta a
  `db-scripts/imputyfacturacion/rollback/procesar-pagos-yf-propuesta-rollback.sql`, con
  `isql -ch <charset de la base> -x`, **antes** de escribir el script del cambio. La base es
  `ISO8859_1`, así que el archivo se guarda en latin-1 para no corromper los literales acentuados
  que el procedure compara contra datos. Verificar que el archivo extraído tenga los 36.803
  caracteres del `RDB$PROCEDURE_SOURCE` actual y que abra y cierre el bloque completo.

## 2. Resolución de la propuesta en `PROC_PROCESAR_PAGOS_YF`

- [x] 2.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF` en
  `db-scripts/imputyfacturacion/pendientes/procesar-pagos-yf-propuesta.sql`. **No ejecutarlo contra
  la base**: se le muestra al desarrollador y se espera su confirmación explícita.
- [x] 2.2 Dentro del script, derivar la propuesta antes de la invocación a
  `PROC_CREAR_FACT_DE_TALON_TRANS`: contar los `COD_PROPUESTA` distintos de
  `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` y `COD_TRANSACCION = :COD_TRANSACCION`; si hay
  exactamente uno, usarlo; si hay más de uno, usar NULL. Resolverlo con sentencias set-based
  (`COUNT(DISTINCT ...)` / `SELECT DISTINCT ... INTO`), no con un cursor.
- [x] 2.3 Pasar el valor derivado a `PROC_CREAR_FACT_DE_TALON_TRANS` en lugar del parámetro de
  entrada `@COD_PROPUESTA`, que se conserva en la firma pero deja de decidir el valor grabado
  (design.md — Decisión 3). Confirmar que la firma queda idéntica: mismos 24 parámetros de entrada y
  mismos campos de resultado.
- [x] 2.4 Actualizar la fecha de `Última modificación` en el encabezado de comentario del procedure,
  conservando `Nombre` y `Descripción`.
- [x] 2.5 Con la confirmación explícita del desarrollador, aplicar el script (o pedirle que lo corra
  él) y recién entonces moverlo a `db-scripts/imputyfacturacion/aplicados/` con prefijo
  `AAAAMMDD-`.

## 3. Grabado de la observación en el formulario

- [x] 3.1 En `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`,
  función `continuarMovimientoFondoGuardado()`, pasar el 5º parámetro `asincrono` de la invocación
  de `PROC_UPD_OBSERVACIONES_COMPROB` (línea 2838) de `true` a `false`, conservando los callbacks de
  éxito y de error. Es un evento **ya existente**, así que se edita el `.js` directamente en
  `eventos/`; no corresponde `crear_evento_formulario` ni ninguna otra tool de creación de eventos.
- [x] 3.2 Verificar que el callback de error siga informando con `BSAlert(dsObs[0].MENSAJE_ERROR)` y
  que no aborte ni revierta la facturación ya realizada, y que el flujo posterior
  (`ContinuarConReport()`, `limpiarGrillaCuotas()`, `limpiarPagoCuenta()`, el `BSAlert` de éxito y su
  `location.reload(true)`) quede sin cambios.
- [x] 3.3 No se crea, modifica, mueve ni elimina ningún control ni columna de grilla, así que no
  interviene ninguna tool MCP de estructura (`crear_control`, `modificar_control`, `mover_control`,
  `eliminar_control`, `agregar_columna_grilla`, `modificar_columna_grilla`,
  `eliminar_columna_grilla`).
- [x] 3.4 Cerrar la tanda con `compilar_y_previsualizar` y esperar `exitoso: true` antes de
  continuar. Luego verificar en frío releyendo `form.json` y `form.html` desde disco (buscar el ID
  `OBSERVACION_COMPROBANTE`), sin reutilizar ninguna lectura previa.

## 4. Verificación manual

**Nota de alcance:** este change no lleva testing automatizado con Playwright ni exploración con
Claude in Chrome — el entorno no los soporta. Es una desviación deliberada de la convención de
testing del repo (que pide cerrar con "Testing automatizado (Playwright)" y reservar la verificación
manual solo para lo que no se puede automatizar), no un olvido. Toda la cobertura de los escenarios
de las specs pasa a verificación manual, y cada ítem exige confirmación explícita del desarrollador
—preferentemente con captura; si no, con descripción explícita de lo observado—.

- [ ] 4.1 Cargar una observación desde `btnObservacionComprobante`, generar una factura y aceptar el
  `BSAlert` de "El proceso fue realizado con éxito" apenas aparece. Confirmar en la base que
  `COMPROBANTES.OBSERVACIONES` del comprobante emitido tiene el texto completo, sin truncar a 100
  caracteres. Cubre el escenario "El operador cierra el aviso de éxito de inmediato" y es la
  reproducción del defecto tal como lo reportó el usuario.
- [ ] 4.2 Forzar un error en la actualización de la observación (por ejemplo, con un
  `COD_TALONARIO`/`NRO_COMPROBANTE` que `PROC_UPD_OBSERVACIONES_COMPROB` no encuentre) después de
  emitida la factura, y confirmar que el `BSAlert` con el `MENSAJE_ERROR` alcanza a leerse antes de
  que el formulario recargue, y que la facturación ya realizada no se revierte ni se aborta. Cubre
  "Falla el guardado de la observación".
- [ ] 4.3 Ejecutar una corrida que no emita factura (solo NC/ND, o imputación pura) con observación
  cargada, y confirmar que termina normalmente, que no se graba la observación en ningún comprobante
  y que no aparece ningún mensaje de error. Cubre "No se genera factura en la corrida".
- [x] 4.4 Buscar el cliente con el browser `consComerPropuestaParcela`, imputar cuotas de esa misma
  propuesta y facturar. Confirmar que `COMPROBANTES.COD_PROPUESTA` del comprobante generado quedó con
  ese valor. Cubre "Todas las cuotas imputadas son de una misma propuesta" y "El operador llegó al
  cliente buscando por propuesta".
- [x] 4.5 Repetir el caso anterior llegando al cliente por otro criterio de búsqueda (sin pasar por
  el browser de propuesta), imputando cuotas que sí tienen propuesta asociada. Confirmar que el
  comprobante queda igualmente con el `COD_PROPUESTA` de esas cuotas. Cubre "El operador llegó al
  cliente sin buscar por propuesta".
- [ ] 4.6 Seleccionar cuotas de dos propuestas distintas del mismo cliente en una misma corrida y
  facturar. Confirmar que `COMPROBANTES.COD_PROPUESTA` queda en NULL, que la facturación y la
  imputación se completan igual, y que no aparece ningún mensaje de error ni advertencia. Cubre
  "Cuotas de dos propuestas distintas en la misma corrida". Verificar primero que la combinación sea
  alcanzable desde la UI con datos reales de la instancia: el histórico no registra ninguna corrida
  así.
- [ ] 4.7 Imputar cuotas sin propuesta asociada y confirmar que el comprobante queda con
  `COMPROBANTES.COD_PROPUESTA` en NULL y el proceso se completa normalmente, igual que antes del
  change. Cubre "Cuotas sin propuesta asociada".
- [ ] 4.8 Confirmar que la firma de `PROC_PROCESAR_PAGOS_YF` quedó intacta: el webservice
  `setProcesarPagosYF` resuelve sin error con el mismo conjunto de parámetros que envía hoy y
  devuelve los mismos campos de resultado (`NRO_COMPROBANTE_FAC`, `NRO_COMPROBANTE_NC`,
  `NRO_COMPROBANTE_ND`, `COD_TALONARIO_FACTURACION`, `NRO_COMPROBANTE_FACTURACION`, `ERROR`).
  Confirmar además que un valor cualquiera enviado en el parámetro de entrada `COD_PROPUESTA` se
  ignora y no altera lo que se graba. Cubre los dos escenarios del requirement de compatibilidad.
- [ ] 4.9 Confirmar con el desarrollador que la llamada bloqueante no introduce una demora
  perceptible al confirmar la facturación. Es percepción de tiempo de respuesta en la UI. Si la
  demora resultara perceptible, evaluar la alternativa de design.md — Decisión 1 (mover
  `ContinuarConReport()` y el `BSAlert` final al callback de éxito) antes de dar el change por
  terminado.

## 5. Propuesta en el movimiento de fondo

**Nota de secuencia:** la sección 2 ya se aplicó (script `20260922-procesar-pagos-yf-propuesta.sql`)
y queda como está, de historial. Esta sección es un **segundo** `CREATE OR ALTER` sobre el mismo
procedure, que se apoya en el estado que dejó aquel: mueve la derivación fuera de
`IF (:FACTURAR = 1)` y agrega el `UPDATE` del movimiento de fondo (design.md — Decisión 4).

- [x] 5.1 Extraer la definición **actual** de `PROC_PROCESAR_PAGOS_YF` —la que dejó el primer
  script, 38.689 caracteres— byte-exacta a
  `db-scripts/imputyfacturacion/rollback/movimiento-fondo-propuesta-rollback.sql`, con
  `isql -ch ISO8859_1 -x`, **antes** de escribir el script del cambio. Guardarlo en latin-1 y dejar
  la advertencia de encoding en el encabezado: el cuerpo tiene 3 caracteres acentuados y dos de
  ellos están en literales comparados contra datos (`WHERE TIPO_SALIDA_CARGO='Imputación'`).
  Verificar el largo del cuerpo contra `RDB$PROCEDURE_SOURCE` antes de darlo por bueno. No
  reemplaza al respaldo del primer script: `20260922-procesar-pagos-yf-propuesta-rollback.sql` es el
  único que devuelve el procedure a su estado original y se conserva.
- [x] 5.2 Escribir el script `CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF` en
  `db-scripts/imputyfacturacion/pendientes/movimiento-fondo-propuesta.sql`. **No ejecutarlo contra
  la base**: se le muestra al desarrollador y se espera su confirmación explícita.
- [x] 5.3 Dentro del script, mover el bloque de derivación (el `COUNT(DISTINCT ...)` más el
  `SELECT DISTINCT ... INTO :COD_PROPUESTA_CUOTAS`) desde adentro de `IF (:FACTURAR = 1)` hasta el
  bloque `-- Guardo el movimiento de fondos al inicio`, de modo que quede resuelto antes de la
  generación de NC/ND y de la factura. La invocación a `PROC_CREAR_FACT_DE_TALON_TRANS` sigue
  recibiendo `:COD_PROPUESTA_CUOTAS`, con el mismo valor que recibe hoy.
- [x] 5.4 Agregar, inmediatamente después de ese bloque, el
  `UPDATE MOVIMIENTOS_FONDOS SET COD_PROPUESTA = :COD_PROPUESTA_CUOTAS WHERE COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO`,
  guardado por `:COD_MOVIMIENTO_FONDO IS NOT NULL`. **No** usar `COALESCE` con
  `:COD_MOVIMIENTO_FONDO_SALDO`: el caso de saldo a favor queda deliberadamente fuera
  (design.md — Decisión 4, proposal.md — Fuera de alcance).
- [ ] 5.5 Actualizar la fecha de `Última modificación` en el encabezado de comentario del procedure
  y sumar una línea que describa este segundo cambio, conservando `Nombre` y `Descripción`.
  **Queda pendiente:** el script de `pendientes/` sí traía esa línea, pero la versión que el
  desarrollador aplicó el 2026-09-22 no la incluye — el encabezado del procedure en base sigue
  describiendo solo el primer cambio. Ya está escrito el tercer script que lo empareja,
  `db-scripts/imputyfacturacion/pendientes/encabezado-procesar-pagos-yf.sql` (solo comentario,
  ni una línea de lógica), con su respaldo en
  `rollback/encabezado-procesar-pagos-yf-rollback.sql` (39.659 caracteres verificados).
  **Espera confirmación del desarrollador para ejecutarse.** Alternativa igualmente válida, si no
  se quiere recompilar el procedure central por un comentario: descartar el script y marcar esta
  task como no aplicable dejando la razón escrita acá.
- [x] 5.6 Confirmar que la firma sigue idéntica: mismos 24 parámetros de entrada y mismos campos de
  resultado. Verificar además con un `diff` contra el respaldo de 5.1 que no haya más cambios que
  los previstos.
- [x] 5.7 Con la confirmación explícita del desarrollador, aplicar el script (o pedirle que lo corra
  él) y recién entonces moverlo a `db-scripts/imputyfacturacion/aplicados/` con prefijo `AAAAMMDD-`,
  renombrando su respaldo con el mismo prefijo y nombre base pero dejándolo en `rollback/`.
  Aplicado manualmente por el desarrollador el 2026-09-22. El archivo en
  `aplicados/20260922-movimiento-fondo-propuesta.sql` es el cuerpo **real** que quedó en la base
  (re-extraído con `isql -ch ISO8859_1 -x` después de aplicarse, 39.659 caracteres verificados
  contra `RDB$PROCEDURE_SOURCE`), no el que estuvo en `pendientes/`: incluye el ajuste del
  desarrollador descrito abajo. Respaldo en
  `rollback/20260922-movimiento-fondo-propuesta-rollback.sql`.

### Ajuste del desarrollador al aplicar (destino no previsto en las specs)

Al aplicar el script, el desarrollador agregó un **tercer** destino para el mismo valor derivado:
dentro de la guarda `IF (:COD_MOVIMIENTO_FONDO IS NOT NULL)` y guardado además por
`IF (:COD_TAL_IMPUTACION IS NOT NULL)`, un
`UPDATE COMPROBANTES SET COD_PROPUESTA = :COD_PROPUESTA_CUOTAS WHERE COD_TALONARIO = :COD_TAL_IMPUTACION AND NRO_COMPROBANTE = :NRO_COMPROBANTE_IMPU`.
Es el **comprobante de imputación asociado al movimiento de fondo** (el que el procedure ya resolvía
unas líneas antes leyendo `MOVIMIENTOS_FONDOS`), distinto de la factura emitida por
`PROC_CREAR_FACT_DE_TALON_TRANS` que ya cubría la sección 2.

La capability `imputyfacturacion/propuesta-comprobante-generado` hoy solo declara dos destinos
(la factura emitida y el movimiento de fondo), así que este tercero **no está especificado**.
Antes de archivar el change hay que correr `/jkmate-update` para sumarlo al delta spec, al
`proposal.md` y al `design.md`, y agregar su escenario de verificación. Queda registrado acá para
que no se archive un change cuyas specs describen menos de lo que el procedure hace.

### Verificación manual de esta sección

Mismo criterio que la sección 4: cada ítem exige confirmación explícita del desarrollador, con
captura o descripción de lo observado. No se marcan por inferencia.

- [ ] 5.8 Imputar y facturar cuotas de una sola propuesta, y confirmar que **tanto**
  `COMPROBANTES.COD_PROPUESTA` del comprobante **como** `MOVIMIENTOS_FONDOS.COD_PROPUESTA` del
  movimiento de fondo de esa corrida quedaron con ese valor. Cubre "La corrida emite factura".
- [ ] 5.9 Ejecutar una corrida que **no** emita factura (imputación pura, o solo NC/ND) con cuotas
  de una sola propuesta, y confirmar que el movimiento de fondo igual quedó con la propuesta. Es el
  caso que motivó sacar la derivación de la rama de facturación. Cubre "La corrida no emite factura".
- [ ] 5.10 Seleccionar cuotas de dos propuestas distintas del mismo cliente en una misma corrida y
  confirmar que el comprobante y el movimiento de fondo quedan **los dos** en NULL, sin error ni
  advertencia. Se puede usar el cliente `1000011836`, que tiene cuotas de las propuestas `1101592` y
  `1110552` en `SEMI_PAGOS_MOSTRADOR`. Se cubre junto con la task 4.6.
- [ ] 5.11 Ejecutar una corrida cancelada con saldo a favor (sin `COD_MOVIMIENTO_FONDO`) y confirmar
  que el proceso termina normalmente, sin error, y que no se actualiza ningún movimiento. Cubre "La
  corrida se paga con saldo a favor".
