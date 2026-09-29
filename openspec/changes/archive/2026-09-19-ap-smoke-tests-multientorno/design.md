## Context

Ver `proposal.md` — Why para la motivación. Restricciones técnicas que condicionan el diseño:

- **`playwright.config.js` hoy es `{ testDir: './specs' }`**: no hay projects, `globalSetup`, `storageState` ni reporter. Todo lo que este diseño necesita se agrega sobre una base vacía, sin desarmar configuración previa.
- **`playwright/local/*.json` está gitignorado** y es lo único que varía por máquina. Es el punto natural donde apoyar la resolución de entorno: ya existe, ya lo mantiene cada dev, y ya nadie espera que esté versionado.
- **`playwright/run-tests.js` es código propio del repo** que invoca el CLI de Playwright y propaga su exit code. Es el único lugar donde se puede remapear un exit code sin pelear con Playwright.
- **`npm install` no se puede correr a través de `Z:\`** (WinFsp corrompe los paquetes, documentado en `playwright/README.md`). Toda dependencia nueva paga ese costo operativo, así que el diseño evita agregar dependencias.
- **El VFS de formularios (`JK3-ADA/Forms/`) tiene checkout parcial por desarrollador**: solo aparecen las carpetas tomadas en esa instancia. No sirve como fuente de verdad para nada que deba ser igual en todas las máquinas.
- **Catálogo de procesos** (confirmado durante el diseño vía el MCP de conocimiento JKmate): el procedure `PROC_GET_PROCESOS_SISTEMAS_WEB` devuelve, sin parámetros de entrada, los procesos con `ES_PROCESO_WEB = 1` de la tabla `PROCESOS_SISTEMAS`, con las columnas `COD_PROCESO_SISTEMA`, `COD_CAT_PROCESO`, `PROCESO`, `VARIANTE`, `NOMBRE`, `SUB_CATEGORIA`, `DESCRIPCION`, los flags `MODULO_*` (central, compras, contabilidad, fondos, legajos, parque, personal, stock, ventas, visitas, funeraria, servicios_sociales, estadistica) y `ES_WEB`.

## Goals / Non-Goals

**Goals:**

- Que el entorno sea un eje de ejecución (project), no un dato del código de un test.
- Que agregar un entorno sea agregar un archivo, y nada más.
- Que el resultado de una corrida separe tres causas hoy indistinguibles: regresión del formulario, formulario no disponible en esa base, entorno inalcanzable.
- Que la matriz (cientos de formularios × N entornos) sea ejecutable en tiempo razonable.

**Non-Goals:**

- No se diseña una estrategia de datos de prueba: el ritual smoke no necesita datos y los fixtures por consulta quedan fuera (ver `proposal.md` — What Changes).
- No se diseña paralelismo fino ni sharding entre máquinas. Si la corrida completa resulta larga aun con sesión reutilizada, se resuelve después con los `workers` de Playwright, sin tocar este diseño.
- No se diseña integración con CI. El esquema de projects la habilita (los entornos de testing son tres JSON más), pero armarla no es parte de este change.

## Decisions

### D1. Un project de Playwright por archivo `playwright/local/<Entorno>.json`

`playwright.config.js` lee el directorio `local/` en tiempo de carga de la configuración y emite un project por cada archivo encontrado, con `name` igual al nombre del archivo sin extensión, `use.baseURL` tomado de su `baseUrl`, y el resto de la config del entorno (credenciales) colgada de `metadata` del project.

*Por qué:* la configuración por máquina ya vive ahí y ya es gitignorada. Cualquier otro mecanismo (variable de entorno con el entorno activo, matriz versionada en `playwright.config.js`, flag propio en `run-tests.js`) obliga a mantener dos fuentes de verdad — el archivo con las credenciales y la declaración de que ese entorno existe — que se desincronizan.

*Alternativas descartadas:* (a) variable de entorno `INSTANCIA=HONDURAS` — solo permite un entorno por corrida y no da el reporte por entorno; (b) lista de entornos versionada en el repo — obliga a cada dev a no commitear su lista local, exactamente el problema que `local/` ya resolvió.

### D2. El helper resuelve el entorno desde el project activo

`abrirFormulario({ page, formulario })` obtiene `baseURL` y credenciales del `testInfo.project` en curso. `loadConfig(instancia)` deja de ser la puerta de entrada de los specs; la lectura de los JSON queda encapsulada en la config (D1) y el helper consume lo ya resuelto.

*Por qué:* es lo que hace que la portabilidad sea estructural y no una convención que alguien puede romper. Si el spec no tiene forma de nombrar un entorno, no puede quedar atado a uno.

*Nota sobre `credenciales.porEscenario`:* el override por escenario existe hoy para specs de negocio que necesitan comparar un usuario con permiso contra uno sin permiso. El ritual smoke no lo usa. Se conserva el mecanismo para los specs puntuales (D5) en vez de removerlo, porque removerlo no aporta nada y cerraría una puerta que ya está abierta.

### D3. El ritual smoke descubre los controles desde el DOM renderizado

El helper de smoke recorre la página ya abierta y ejercita lo que encuentra: cada combo, cada check, cada campo de fecha, cada grilla. No consulta `form.json` ni ninguna definición previa del formulario.

*Por qué:* `form.json` vive en el VFS con checkout parcial (ver Context), así que no está garantizado en la máquina que corre los tests. Además, el DOM renderizado es justamente lo que el smoke quiere validar: si un control está declarado pero no se renderiza, eso es un hallazgo, no un dato faltante.

*Trade-off aceptado:* el ritual depende de los selectores que genera JK3 para cada tipo de control. Si esa generación cambia, el ritual deja de encontrar controles y los tests pasan en verde sin haber ejercitado nada. Mitigación en Risks (R2).

*Alternativas descartadas:* leer `form.json` del formulario (checkout parcial); declarar los controles a ejercitar en el manifiesto (mantenimiento manual de cientos de formularios, se desactualiza el primer día).

### D4. El manifiesto se genera con `PROC_GET_PROCESOS_SISTEMAS_WEB` vía el MCP `jk3-*`, no con un driver de base

La regeneración del manifiesto es un procedimiento documentado: ejecutar `SELECT * FROM PROC_GET_PROCESOS_SISTEMAS_WEB` con la tool `query_database` del MCP `jk3-<Instancia>` y volcar el resultado normalizado al manifiesto versionado. El manifiesto guarda, por formulario, su `COD_PROCESO_SISTEMA`, su `NOMBRE`, el identificador con que se arma la URL `/abm/<...>` y los flags `MODULO_*`.

*Por qué:* mantiene en pie el Non-Goal de no agregar dependencias. Un generador con driver Firebird propio obligaría a cada dev a tener credenciales de base de sus N entornos en un archivo local, que es exactamente lo que el change dejó fuera de alcance para los tests — no tiene sentido admitirlo por la puerta de atrás para el generador.

*Consecuencia asumida:* el manifiesto refleja el catálogo de **una** base (la que se usó al regenerarlo, típicamente DESARROLLO), no la unión de todas. Formularios que existen solo en otra base quedan afuera hasta que alguien regenere desde ahí, y formularios del manifiesto que no existen en otra base se resuelven por D6 (omitidos con motivo). Es el compromiso correcto: el manifiesto es una lista de candidatos, y la disponibilidad real se determina en tiempo de corrida contra cada entorno.

*Alternativas descartadas:* (a) script Node con `node-firebird` — dependencia nueva más credenciales de base por entorno; (b) manifiesto escrito a mano — inviable a esta escala; (c) derivar de `JK3-ADA/Forms/` — checkout parcial.

### D5. Dos carriles de specs sobre la misma infraestructura

El spec genérico itera el manifiesto y emite un test por formulario. Un formulario puede además tener un spec puntual propio, que usa los mismos helpers y corre bajo los mismos projects. El criterio para escribir uno puntual: cuando el formulario necesita un paso previo que el ritual genérico no puede inferir (elegir algo antes de que la grilla se pueble, atravesar un modal propio, un control que el descubrimiento del DOM no sabe ejercitar). Un formulario con spec puntual se marca en el manifiesto para excluirlo del genérico, o se deja en ambos si el genérico sigue aportando piso.

*Por qué:* sin escape hatch, el primer formulario que no encaje en el ritual genérico rompe el esquema o fuerza a ensuciar el ritual con casos especiales. Con dos mecanismos de configuración separados, en cambio, el escape hatch se convierte en un segundo sistema paralelo. Un solo mecanismo, dos formas de escribir el test.

### D6. La disponibilidad de un formulario se determina en tiempo de corrida — mecanismo a fijar tras un spike

Un formulario del manifiesto que no está disponible en un entorno queda omitido con motivo. **El mecanismo exacto depende de un spike**: nadie verificó todavía qué devuelve JK3 al navegar a `/abm/<formulario-inexistente>` ni a un formulario sobre el que el usuario no tiene permiso (¿404? ¿redirect al home? ¿página con mensaje? ¿son distinguibles entre sí y de un error real?).

La forma del diseño según lo que arroje el spike:

- **Si la señal es inequívoca** (un status HTTP o un marcador de página estable): detección en runtime, sin configuración. Es lo preferible: cero mantenimiento y correcto por construcción en cualquier base.
- **Si la señal es ambigua**: detección declarativa a partir de los flags `MODULO_*` del manifiesto cruzados con los módulos activos del entorno, declarados en su `playwright/local/<Entorno>.json`. Cuesta configuración por entorno, pero no adivina.

En ambos casos vale la regla dura: ante una señal que no se reconoce con certeza como "no disponible", el test **falla**. Un falso fallo es ruido; un falso omitido es una regresión que nadie ve.

### D7. Una sesión por (entorno, usuario), no solo por entorno

`globalSetup` autentica una vez por entorno con su usuario `default` y guarda el `storageState` resultante. Los tests parten de esa sesión. Un spec puntual que pida otro usuario (vía `porFormulario`/`porEscenario`) obtiene su propia sesión, cacheada por la dupla entorno+usuario.

*Por qué la aclaración:* "un login por entorno" a secas rompe con los overrides de credenciales que ya existen. Cachear por entorno+usuario conserva el ahorro (el ritual genérico usa siempre el `default`, así que en la práctica es un login por entorno) sin romper los casos con usuario propio.

*Manejo de sesión vencida:* el helper detecta que la navegación terminó en `/account/login` y, en ese caso, rehace el login en vez de fallar. Es la misma señal que `abrirFormulario` ya observa hoy con su `waitForURL`.

### D8. Preflight en `globalSetup`, omisión en el test, exit code en `run-tests.js`

Tres piezas para una sola cosa:

1. `globalSetup` hace una petición liviana al `baseUrl` de cada project con timeout corto (unos pocos segundos) y registra el resultado en un archivo de estado de la corrida.
2. Los tests de un entorno marcado inalcanzable se omiten con el motivo "entorno inalcanzable" en vez de intentar navegar y esperar el timeout completo.
3. `run-tests.js` lee el reporte JSON al terminar y, si hubo entornos inalcanzables sin fallas de aserción, sale con un código propio distinto del éxito y del fallo de tests.

*Por qué repartido así:* Playwright no ofrece deshabilitar un project desde `globalSetup` ni exit codes propios. Cada pieza va donde el framework lo permite: el chequeo temprano (barato) en el setup, la omisión donde Playwright sí sabe omitir (el test), y la traducción a exit code en el wrapper que ya es nuestro.

### D9. Capability-path fuera del esquema por formulario

El delta spec de este change vive en `specs/testing/smoke-multientorno/`, no bajo `<formulario_snake_case>/`.

*Por qué:* el `openspec/config.yaml` establece el anidado bajo formulario porque hasta hoy toda capability describía el comportamiento de un formulario de negocio. Esta es la primera capability transversal de tooling: no pertenece a ningún formulario y forzarla dentro de uno la volvería inencontrable. El prefijo `testing/` deja lugar a futuras capabilities de herramientas sin colisionar con los formularios.

### D10. Migración de los 35 specs existentes

Los specs actuales se reducen al ritual smoke. Los que queden cubiertos íntegramente por el genérico desaparecen como archivo (su formulario ya está en el manifiesto); los que conserven algo que el genérico no hace quedan como spec puntual (D5). Las aserciones de negocio que se pierden no se reescriben en otro lado: pasan a verificación manual, que es la decisión tomada en `proposal.md`.

## Risks / Trade-offs

- **[Falso verde: el smoke pasa y el formulario está roto funcionalmente]** → Es el trade-off central y aceptado del change: se cambia profundidad por amplitud y portabilidad. Mitigación: dejar explícito en `playwright/README.md` que la suite automatizada responde "¿abre y responden los controles?", nunca "¿el circuito de negocio funciona?", para que nadie lea un verde como aval funcional.
- **[R2: el ritual deja de encontrar controles si cambian los selectores de JK3 y todo pasa en verde sin ejercitar nada]** → El ritual registra cuántos controles de cada tipo ejercitó y falla el test si no encontró ningún control de ningún tipo en un formulario que abrió correctamente. Un formulario legítimamente sin controles es raro y, si aparece, se lo marca en el manifiesto.
- **[La detección de "no disponible" enmascara un error real]** → D6 fija la regla: ante señal ambigua, falla. El spike resuelve si la señal es confiable antes de elegir el mecanismo.
- **[Tiempo de corrida de la matriz completa]** → D7 elimina el login por test, que es el costo dominante. Si aun así la corrida completa resulta larga, la unidad de trabajo diaria sigue siendo el filtro por formulario (spec de "La ejecución se puede acotar a un formulario") y la corrida completa queda para los entornos de testing.
- **[El manifiesto se desactualiza respecto del catálogo]** → Se regenera con un comando documentado y el diff es revisable. No hay validación automática de frescura: un formulario nuevo no se prueba hasta que alguien regenere. Es aceptable mientras el manifiesto se regenere al agregar formularios.
- **[El manifiesto refleja una sola base]** → Asumido en D4. Se compensa con la omisión por disponibilidad (D6) y con regenerarlo desde cualquier entorno cuando haga falta sumar formularios de otro cliente.

## Migration Plan

1. Infraestructura primero (config con projects, helper sin `instancia`, `globalSetup` con preflight y sesión) manteniendo los specs actuales corriendo contra un solo entorno, para verificar que el cambio de resolución de entorno no rompió nada.
2. Ritual smoke y spec genérico con un manifiesto reducido (un puñado de formularios) para validar el ritual antes de escalarlo.
3. Spike de disponibilidad (D6) y elección del mecanismo.
4. Manifiesto completo y migración de los 35 specs (D10).
5. Documentación.

*Rollback:* el change no toca formularios, base de datos ni nada en producción. Revertir es revertir commits del directorio `playwright/` y los docs; los `playwright/local/*.json` de cada dev siguen siendo válidos porque el schema solo se extiende, nunca se rompe.

## Open Questions

- Qué columna de `PROC_GET_PROCESOS_SISTEMAS_WEB` corresponde al identificador que arma la URL `/abm/<...>` — `PROCESO`, `NOMBRE` o una combinación. Se resuelve mirando el resultado real al generar el manifiesto por primera vez; no cambia el diseño ni las tasks.
- Si el ritual smoke debe ejercitar también botones. Quedó fuera de la hipótesis confirmada porque un botón puede disparar una acción con efecto real (guardar, anular). Si más adelante se quiere incluirlos, requiere un criterio para distinguir los inocuos, y eso es una decisión propia, no un detalle de este diseño.

## Resultados de implementación (actualiza D6 y el ritual)

### Spike de disponibilidad (task 5.1) — resuelto

Medido contra DESARROLLO navegando directo a `/abm/<formulario>`:

- **Formulario inexistente en la base**: HTTP **200** (no 404), página de error con el
  texto literal `No existe el ABM solicitado` y sin el input oculto `#abm-proceso` que
  renderiza todo formulario real. Señal **inequívoca** → se implementó la rama de
  detección en runtime de D6, sin configuración por entorno. El cruce declarativo por
  flags `MODULO_*` quedó sin usar (los flags siguen en el manifiesto por si hiciera falta).
- **Usuario sin permiso**: **no existe la señal**. Con un usuario no administrador
  (`ES_ADMIN = 0`) y sin `ACCESO` según `PERMISOS_EFECTIVOS_PROCESO_W`, los formularios
  abrieron normalmente. En JK3 el permiso gobierna el **menú**, no la ruta `/abm/`. Se
  quitó del spec el escenario de omisión por permiso: no hay nada que detectar.

### Open Question del manifiesto — resuelta

La columna que arma la URL es **`PROCESO`**, con el formato `abm/<identificador>`. El
identificador es exactamente lo que va después de `/abm/`, y `COD_PROCESO_SISTEMA` es
el prefijo numérico que ya usaban los specs: `<COD_PROCESO_SISTEMA>-<identificador>`.
Las filas que no empiezan con `abm/` son WebForms legacy (`WForm*.aspx`) y quedan fuera.
El catálogo de DESARROLLO da 1925 filas `abm/`, de las que 4 tienen
`COD_PROCESO_SISTEMA` negativo (fragmentos, no navegables) y se descartan informándolo:
**1921 formularios en el manifiesto**.

### Qué cuenta como error de consola

Implementar literalmente "la consola no registra errores" dejaba la suite entera en
rojo de forma permanente: cada formulario dispara los mismos tres `console.error` por
assets de la plataforma que el servidor no tiene
(`/fullcalendar/timegrid/main.min.js`, `.css`, `images/footer_bg.gif`). Decisión del
desarrollador: cuenta como falla el **error de JavaScript** (`pageerror` y
`console.error` del formulario), no el mensaje de descarga de recurso fallida. El
error del servidor se sigue detectando por las respuestas HTTP 5xx.

### Controles encontrados vs. accionados

Un ABM abre en **modo consulta con todos sus controles `disabled`**, así que accionar
cero controles es el comportamiento correcto y no puede ser el corte del guard de R2.
El ritual lleva los dos números por tipo de control y falla solo si no **encontró**
ninguno. Se sumó un quinto tipo, **campo de texto**, porque existen ABM reales cuyo
único control es un `input[type=text]` (p. ej. `1111111613-motivos_rechazos`): sin
contarlo, el guard producía falsos fallos.

### Timeout de la suite

El ritual ejercita todos los controles de un formulario uno por uno: los 30 s por
defecto de Playwright no alcanzan. `playwright.config.js` fija `timeout: 120000`.
