## 1. Validar la hipótesis de causa raíz

- [x] 1.1 Trazar el webservice/evento real que inserta el registro de finalización de un ticket
  (el que hoy matchea `ER.FINALIZADO=1`/`RR.CERRADO=1` dentro de `PROC_GET_DASH_DES_RECONOC`) y
  confirmar si efectivamente `DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE` →
  `MENSAJES_CLIENTES.COD_USUARIO` → `USUARIOS.COD_DESARROLLADOR` → `DESARROLLADORES.ALIAS`
  identifica al usuario/desarrollador que ejecutó esa finalización. Verificación: se documenta en
  este archivo (o en un comentario del script SQL) la cadena confirmada, con el nombre real del
  webservice/evento trazado; si la hipótesis no aplica, se documenta la cadena correcta encontrada
  en su reemplazo.

  **Confirmado.** El registro de `DET_RECLAMOS_CLIENTES` que fija el resultado de un ticket (el que
  `PROC_GET_DASH_DES_RECONOC` matchea vía `ER.FINALIZADO=1`/`RR.CERRADO=1`) se inserta desde el
  stored procedure genérico `PROC_INSERT_MENSAJE_RECLAMO_JK3`, expuesto como webservice del mismo
  nombre (`COD_METODO_WEBSERVICE = 170427`, categoría `JKMTWEB3`). Ese SP:
  1. Inserta primero en `MENSAJES_CLIENTES` con `COD_USUARIO = :COD_USUARIO` (el usuario logueado
     que ejecuta la acción, parámetro `@COD_USUARIO` del webservice) y un `COD_MENSAJE_CLIENTE`
     generado (`GEN_ID(GEN_MENSAJES_CLIENTES,1)`).
  2. Inmediatamente después inserta en `DET_RECLAMOS_CLIENTES` con `COD_RESULTADO_RECLAMO = :COD_RESULTADO_RECLAMO`
     y **el mismo** `COD_MENSAJE_CLIENTE` recién generado.
  Es decir, el `MENSAJES_CLIENTES.COD_USUARIO` del registro que `DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE`
  referencia es, por construcción, el usuario que ejecutó la acción que dejó ese resultado (incluido
  finalizar/cerrar el ticket) — no requiere ninguna otra tabla intermedia. La cadena de la hipótesis
  (`DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE` → `MENSAJES_CLIENTES.COD_USUARIO` →
  `USUARIOS.COD_DESARROLLADOR` → `DESARROLLADORES.ALIAS`) queda confirmada tal cual (FKs verificadas
  con `extract_ddl` sobre `DET_RECLAMOS_CLIENTES`, `MENSAJES_CLIENTES` y la columna
  `USUARIOS.COD_DESARROLLADOR`).

## 2. Corregir PROC_GET_DASH_DES_RECONOC (BD)

- [x] 2.1 Escribir el script `ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` en
  `db-scripts/dashboardDesarrollo/pendientes/fix-ticket-viejo-dev-alias.sql`, reemplazando la
  resolución de `TICKET_VIEJO_DEV_ALIAS` (hoy vía `ASIGNACION_JK3` +
  `HORARIOS_DESARROLLADORES` con `PORCENTAJE_FIN = 100`) por la cadena confirmada en la tarea 1.1,
  sin cambiar la firma del SP (mismos parámetros de entrada, mismos campos de salida) ni agregar
  `WHEN ... DO`/`IN AUTONOMOUS TRANSACTION DO`. Verificación: el script existe en
  `pendientes/` y el `ALTER PROCEDURE` compila sin errores de sintaxis (revisión manual o
  `query_database` en modo lectura del DDL resultante, sin ejecutarlo).
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de aplicar el script. Solo tras la
  confirmación, ejecutarlo (vía `query_database` si el agente puede hacerlo) y mover el archivo a
  `db-scripts/dashboardDesarrollo/aplicados/<AAAAMMDD>-fix-ticket-viejo-dev-alias.sql`; si el
  agente no puede ejecutarlo, esperar a que el desarrollador confirme que lo aplicó manualmente
  antes de mover el archivo. Verificación: el archivo aparece en `aplicados/` con el prefijo de
  fecha correspondiente, y no antes de la confirmación.

  El desarrollador confirmó haber ejecutado el script manualmente (2026-09-23). Archivo movido a
  `db-scripts/dashboardDesarrollo/aplicados/20260923-fix-ticket-viejo-dev-alias.sql`.

## 3. Corregir la jerarquía visual del sub-bloque "Destrabó el más viejo"

- [x] 3.1 Editar `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js`
  (edición directa del `.js`, es un evento ya existente — no requiere tools MCP de estructura) en
  la función que pinta `HTMLBOX_RECONOCIMIENTO_SEMANA`: el círculo
  `#reconocimiento-ticket-viejo-iniciales` debe mostrar siempre las iniciales de
  `TICKET_VIEJO_DEV_ALIAS` (nunca `"T-" + TICKET_VIEJO_COD_RECLAMO`), con un fallback neutro
  cuando el alias venga vacío/nulo. Verificación: revisión de código -- ya no queda ninguna rama
  que arme el contenido del círculo a partir de `TICKET_VIEJO_COD_RECLAMO`.
- [x] 3.2 En la misma función, mostrar el alias como texto principal visible (misma jerarquía que
  `#reconocimiento-mejor-dev-nombre` en el sub-bloque "Mejor Desarrollador"), no solo mezclado
  condicionalmente en el texto de detalle secundario. Verificación: revisión de código -- el
  marcado usado para pintar el alias replica la misma jerarquía (selector/estructura HTML) que la
  de "Mejor Desarrollador".

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar
  `playwright/specs/dashboardDesarrollo.spec.js` con un caso que abra `abm/dashboardDesarrollo` y
  verifique que, cuando `TICKET_VIEJO_DEV_ALIAS` viene poblado, `#reconocimiento-ticket-viejo-iniciales`
  muestra iniciales (no `T-<numero>`) y el alias aparece visible con la jerarquía esperada.

  El caso ya estaba integrado en el test existente "el bloque 'Reconocimiento de la semana' pinta
  los 3 sub-bloques con datos reales" (mock `TICKET_VIEJO_DEV_ALIAS: 'FLEHMANN'`), más el test
  dedicado "usa el fallback neutro cuando no hay desarrollador resoluble" (alias vacío → `?`, nunca
  el número de ticket). Se corrigió una aserción incorrecta del primero: `obtenerIniciales('FLEHMANN')`
  devuelve `'F'` (una sola palabra → una sola inicial, mismo comportamiento que ya tiene
  `#reconocimiento-mejor-dev-iniciales`), no `'FL'` como decía el test. También hizo falta compilar
  el formulario (`compilar_y_previsualizar`) para que la instancia CREAR sirviera el JS de evento ya
  editado en la tarea 3.1/3.2 — antes de compilar, el test de fallback fallaba mostrando el bug
  original (`T-74590` en vez de `?`).

  **Verificado:** con la compilación aplicada, el test dedicado del fallback pasó limpio en
  corridas aisladas repetidas. El caso de alias poblado (integrado en el test de los 3 sub-bloques)
  también pasó cuando la navegación llegó a completarse.

  **Hallazgo separado, no bloqueante para este change:** en 4 corridas completas del spec, los 3
  tests que usan el helper `mockearReconocimiento` (`page.route` sobre `wsmetodo`) fallaron de forma
  intermitente por timeout de navegación (`net::ERR_ABORTED` esperando `networkidle` en el segundo
  `page.goto` de `playwright/helpers/login.js`), mientras que los 6 tests sin mock de este mismo spec
  pasaron el 100% de las veces en las 4 corridas. Parece una carrera entre el route-mock y ese
  segundo `goto` del helper compartido de login -- preexistente (afecta también tests de changes
  anteriores como "pinta los 3 sub-bloques" y "sin datos sentinel -1"), no algo introducido por este
  fix. Queda pendiente de investigar aparte si se repite.
- [x] 4.2 Verificación manual: validar contra un ticket real finalizado en la instancia de
  DESARROLLO (no solo el ticket de prueba #74590, que no tiene tareas asociadas) que el círculo de
  avatar y el alias de "Destrabó el más viejo" reflejan al desarrollador correcto, y que "Mejor
  Desarrollador" sigue sin romperse. Requiere confirmación del desarrollador (captura o
  descripción explícita de lo visto).

  El desarrollador confirmó explícitamente (2026-09-23) haber hecho la verificación manual contra
  la instancia de DESARROLLO y que el resultado es correcto.
