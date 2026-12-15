## 1. Diagnóstico de causa raíz

- [x] 1.1 Reproducir en DESARROLLO (Claude in Chrome, `abm/articulos`) con el artículo `0001` (`Gravado`, 1 fila
  en `ARTICULOS_TIPOS_ALICUOTAS`): eliminar la alícuota de `GRILLA_ALICUOTAS`, pasar `condicion_impuesto_venta`
  a `Exento` y guardar. Antes de guardar, registrar por consola `FuncionesGrillas.data("GRILLA_ALICUOTAS").filas`
  y su `.length`. Verificación: queda anotado en este change si el rechazo ocurre en DESARROLLO, qué `BSAlert` o
  error aparece y si el array es ralo. Repetir el caso inverso (Exento → Gravado agregando alícuota), sin
  persistir cambios finales sobre el artículo de prueba (restaurar el estado original).
  **Resultado (2026-09-30):** el desarrollador probó en DESARROLLO y el guardado pasa correctamente. Nota: la prueba se hizo con el fix JS
  del grupo 2 ya aplicado, así que confirma el fix pero no reproduce el defecto original.
- [x] 1.2 Pedirle al desarrollador que corra en la base de Oasis Norte (no accesible desde `jk3-DESARROLLO`):
  `SELECT RDB$TRIGGER_NAME, RDB$RELATION_NAME, RDB$TRIGGER_INACTIVE FROM RDB$TRIGGERS WHERE RDB$SYSTEM_FLAG = 0
  AND TRIM(RDB$RELATION_NAME) IN ('ARTICULOS','ARTICULOS_TIPOS_ALICUOTAS')`. Si hay triggers, revisar también su
  fuente. Verificación: el desarrollador confirma el resultado y queda anotado si existe una validación de
  condición vs. alícuotas del lado de BD.
  **Resultado (2026-09-30):** en la base de Oasis Norte hay solo `TR_ARTICULOS_INS` y `TR_ARTICULOS_INS_HIST` sobre `ARTICULOS` y ninguno
  sobre `ARTICULOS_TIPOS_ALICUOTAS`. En DESARROLLO ambos son AFTER INSERT (stock inicial en `DET_ARTICULOS` e
  historial en `HIST_MOVIMIENTOS_ARTICULOS`), sin validación de condición vs. alícuotas. Se asume el mismo código
  fuente en Oasis Norte (del cliente se relevaron solo los nombres).
- [x] 1.3 Con 1.1 y 1.2, confirmar si alcanza con el fix JS (grupo 2) o si también se activa la rama
  condicional (grupo 3). Verificación: decisión anotada en `design.md` (Decisions 1/5).
  **Resultado (2026-09-30):** alcanza con el fix JS (grupo 2); la rama condicional de BD (grupo 3) no aplica.

## 2. Fix JS en eventos del formulario `articulos`

- [x] 2.1 En `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_SCRIPTS.js`, agregar
  `contarAlicuotasVigentes()` (descarta huecos/`undefined` del array ralo; no filtra por tipo de impuesto porque `verificarCampos()` corre antes de `guardarDatosGrilla()` y una fila recién agregada puede no tener aún `COD_TIPO_ALICUOTA` en `_data_`) y
  `validarCondicionImpuestoAlicuotas()` (reglas del spec, mismos textos de `BSAlert`, `let` y jQuery). Hacer
  que `verificarCampos()` las use en vez de las comprobaciones inline, dejando comentado el bloque anterior
  con fecha + "Tarea #6209". Verificación: la función existe en el archivo y la rama `PRJ_SANTA_ROSA` queda
  intacta.
- [x] 2.2 En `verificarCampos()`, resetear `camposValidos = false` al entrar y devolver `camposValidos` en todos
  los caminos. Verificación: no queda ningún `return` sin valor ni ningún camino que deje el flag en `true`
  tras un rechazo.
- [x] 2.3 En `eventos/1111111731-FORM_ONBEFOREUPDATERECORD.js` y `eventos/1111111731-FORM_ONBEFOREINSERTRECORD.js`,
  reemplazar la llamada suelta a `verificarCampos();` por `if (!verificarCampos()) return false;` (edición
  directa del `.js` existente). Verificación: los dos eventos cancelan el guardado cuando la validación falla.
- [x] 2.4 En `eventos/1111111731-13460-11349-GRILLA_ALICUOTAS_DESPUESAGREGARFILAFORM.js` (evento de columna; no en `ANTESAGREGARFILAFORM` como se relevó inicialmente), comentar el
  `alert("asdasda")` de depuración (fecha + "Tarea #6209"). Verificación: agregar una fila en `GRILLA_ALICUOTAS`
  no muestra ningún alert.
- [x] 2.5 Llamar `compilar_y_previsualizar` para el formulario `1111111731`, esperar `exitoso: true` y, con una
  lectura fresca confirmar los cambios. Nota: `form.html` no embebe el JS de eventos, así que la verificación se hace
  releyendo los `.js` proyectados por el VFS + `FECHA_HORA_MODIFICACION` actualizada en `eventos/eventos.json` y
  `node --check` de cada archivo.

## 3. Rama condicional de BD (solo si 1.3 lo determina)

- [x] 3.1 Si 1.2 encontró un trigger que valida condición vs. alícuotas por sentencia contra lo ya persistido,
  escribir el ajuste en `db-scripts/articulos/pendientes/<nombre>.sql` (siguiendo `db-scripts/README.md` y
  `convenciones-jkmate:firebird-conventions`), sin ejecutarlo. La ejecución queda sujeta a la confirmación
  explícita del desarrollador durante el apply. Si el objeto a modificar es un SP, correr antes
  `JKMT_DONDE_SE_USA` y sumar los consumidores a `Impact` de `proposal.md`. Verificación: el script existe en
  `pendientes/` y el desarrollador lo revisó. Si 1.3 descartó esta rama, marcar la tarea como no aplicable.
  **Resultado (2026-09-30):** NO APLICA: 1.2 descartó triggers de validación en la base de Oasis Norte. No se escribió ningún script.

## 4. Testing

- [x] 4.1 Testing con Claude in Chrome (DESARROLLO, `abm/articulos`), usando artículos reales que después se
  restauran: ejercitar todos los escenarios de `specs/articulos/condicion-impuesto-alicuotas/spec.md`
  (Gravado→Exento y Gravado→No gravado quitando todas las alícuotas; Exento→Gravado agregando alícuota;
  eliminación parcial manteniendo Gravado; rechazo de Exento con alícuotas; rechazo de Gravado sin alícuotas;
  guardado válido seguido de uno inválido sin recargar). Verificación: cada escenario queda con su resultado
  observado y el estado persistido se confirma con `query_database` sobre `ARTICULOS` /
  `ARTICULOS_TIPOS_ALICUOTAS`.
  **Resultado (2026-10-01):** validado por el desarrollador.
- [x] 4.2 Testing automatizado (Playwright): `articulos` ya está en `playwright/formularios.json`, así que lo
  cubre el smoke genérico `playwright/specs/_smoke.spec.js` sin spec nuevo. Correr `npm test -- -g "articulos"`
  y verificar que queda en verde (es smoke: el formulario abre y responde, no es aval funcional del fix).
  **Resultado (2026-10-01):** validado por el desarrollador. Corrida del agente (`npm test -- specs/_smoke.spec.js
  -g "1111111731-articulos" --project=DESARROLLO`): el formulario abre y sus controles responden; el único fallo es
  el aviso de consola de la plataforma "This CKEditor 4.16.0 version is not secure", ajeno al fix. Aparte,
  `specs/visualizacion_datos_contratos_ss2.spec.js:18` (`loadConfig is not a function`) rompe la carga de la suite
  sin filtro de archivo.
- [x] 4.3 Verificación manual: confirmación del desarrollador (o de soporte con Oasis Norte) de que el caso
  del cliente se guarda en un solo paso en su instalación, con captura o descripción explícita de lo visto.
  Es lo único que DESARROLLO no puede cubrir si la causa era propia de la base del cliente.
  **Resultado (2026-10-01):** el desarrollador confirmó que hizo la comprobación y que el caso se guarda en un solo paso.
