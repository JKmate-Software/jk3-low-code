# Validación de pedido — CAPS: iniciar consulta, motivo de consulta y bloqueo de salida (Teleconsulta / Turnos)

**Veredicto:** Pedido bien planteado (necesidad confirmada por Sebastián, 2026-10-19), con dos
puntos técnicos abiertos (fuente del motivo y base de CAPS)

Sin ticket. Origen: reunión de Sebastián con CAPS (relato del desarrollador, 2026-10-19). Falta el
historial y cualquier captura de la reunión. Revisión 2 (2026-10-19): con `abm/turnos` montado.
Revisión 3 (2026-10-19): respuestas de Sebastián.

## Necesidad confirmada

- **Problema real:** abrir la historia clínica de un paciente desde Turnos lo marca como atendido
  aunque todavía no se lo atienda (`linkIrAVista()` → `WS_PROC_MARCAR_ATENCION_MEDICO`). Hay médicos
  que abren la ficha para mirar y eso molesta. Impacta en **cobros y estadísticas**.
- **Solución acordada:**
  1. Quitar el marcado automático al abrir la ficha (solo CAPS) y agregar un botón explícito
     **"Iniciar atención"**: el paciente queda **Atendido** al comenzar (no hay estado "en atención").
  2. Los colores de la grilla tienen que corresponder al estado y coincidir con la **leyenda de arriba**
     (Pendientes / Atendidos / Finalizados).
  3. **Finalizar debe cerrar la consulta** (hoy, con `PRJ_CAPS`, solo guarda).
  4. Si el médico cambia de pantalla o sale del sistema con una atención iniciada, preguntarle si
     terminó de atender. Sebastián acepta ("supongo que sí") el alcance posible: pregunta al pasar a
     otro paciente o volver a Turnos (patrón AMSA `PROC_VALIDA_FIN_CONSULTA`) + aviso genérico del
     navegador al cerrar/recargar.
  5. **Motivo:** cambiar la fuente de la columna "Motivos de la Consulta" para que muestre el
     **detalle de la Visación** cargado en el turnero.

## Pedido literal
> 1. Se tiene que agregar un botón nuevo para iniciar una consulta y acto seguido pintar de color verde
>    que usa el estado que se llama "Paciente Atendido"
> 2. Averiguar cual es el campo de la columna motivos consulta correspondiente al formulario abm/turnos
> 3. Implementar que cuando el doctor esta visualizando los datos del paciente no le deje salir de la
>    pestaña o cerrar el navegador o cualquier otra accion que implique cambiar la pestaña actual y
>    preguntarle al doctor si desea marcarlo como atendido

## Descomposición

| Elemento | Punto 1 | Punto 2 | Punto 3 |
|---|---|---|---|
| **Pedido literal** | Botón "iniciar consulta" que deja el turno en verde ("Paciente Atendido") | Saber qué campo alimenta "Motivos de la Consulta" en Turnos | Impedir salir de la pestaña mientras se ve al paciente y preguntar si se marca atendido |
| **Solución implícita** | Sí: un botón y un color | No, es una consulta interna (para qué, no se dice) | Sí: un bloqueo del navegador |
| **Objetivo / necesidad** | Probable: ver en la agenda qué pacientes ya pasaron. Hoy eso ya pasa al abrir al paciente (ver verificación): puede ser un problema de colores/leyenda, no de falta de botón | No dicho. El médico ya ve el motivo en Teleconsulta | Probable: que no queden consultas abiertas sin cerrar |
| **Contexto y motivo** | No dicho | No dicho | No dicho |
| **Reglas citadas** | "Iniciar" ≠ "atendido" | — | Asume que salir de la pestaña = terminar la consulta |
| **Apertura** | No | — | No |

## Señales de alerta

- **Pide algo que ya existe, sin saberlo (señal nueva)**: al hacer clic en el nombre del paciente en
  Turnos, si el turno es de hoy, el sistema ya marca la atención (`WS_PROC_MARCAR_ATENCION_MEDICO`,
  "Marcar atención cuando se abre…") y el turno se pinta verde oscuro. El "botón iniciar consulta" ya
  ocurre implícitamente al abrir al paciente.
- **La leyenda no coincide con los colores que se pintan (señal nueva)**: para CAPS (no AMSA, no
  Odontos) se muestra la leyenda `div_referencias_1`: Pendientes amarillo, **Atendidos `#00FF00`**,
  Finalizados verde oscuro `#1f801cba`. Pero `pintargrilla()` para no-AMSA pinta: blanco (pendiente),
  `#36912f` verde oscuro (atención marcada, sin ingreso a sala), `lime` (atención con ingreso a sala) y
  gris `#B2B2B2` (`FINALIZADO = 1`). El verde "Pacientes Atendidos" de la leyenda es el de AMSA: el
  cliente puede estar pidiendo "que se pinte como dice la leyenda".
- **El nombre del estado no coincide con el momento del cambio**: "iniciar" pinta "atendido".
- **El precompilador de CAPS ya cambió el cierre de la consulta**: en Teleconsulta,
  `finalizarConsulta()` con `PRJ_CAPS` solo guarda (`guardarConsultaMed()` sin `botonFinalizar = 1`),
  así que **para CAPS la consulta nunca se finaliza** (`setFinalizarConsulta` no se llama) y nunca se
  ve el gris/verde de "finalizado". Alguien lo hizo a propósito: hay que saber por qué antes de agregar
  otro estado.
- **Pide un bloqueo que la plataforma no permite**: el navegador no deja impedir cambiar de pestaña ni
  personalizar el aviso al cerrar (solo el genérico "¿Salir del sitio?").
- **Ya existe una solución parecida para otro cliente**: AMSA, al abrir otro paciente desde Turnos,
  valida si quedó una consulta sin finalizar (`PROC_VALIDA_FIN_CONSULTA`) y pregunta "¿Desea
  finalizarla para continuar?". Cubre la necesidad probable del punto 3 sin bloquear el navegador.
- **La solución cambia el comportamiento para todos**: Turnos y Teleconsulta son compartidos (AMSA,
  Arévalo, Santa Rosa, Odontos). Todo lo nuevo va bajo `PRJ_CAPS`.

## Verificación en el sistema

Constatado (formularios `1000010140-turnos` y `1000010148-teleconsulta`):
- **Punto 2:** la columna "Motivos de la Consulta" de `GRILLA_TURNOS` es el campo **`MOTIVO`**, que
  devuelve el webservice `getTurnosFecha` → `PROC_GET_TURN_PROF_FEC_OCU(COD_PROVEEDOR, COD_SUCURSAL,
  PFECHA_TURNO, PFECHA_TURNO)` (Arévalo usa `getTurnosFechaArev`). No es una columna de `TURNOS`
  (`TURNOS` solo tiene `COMENTARIO`, que se muestra aparte como "Comentario ATC"). Al abrir al paciente,
  el motivo viaja por URL (`&motivo=`) a Teleconsulta, que lo muestra en `txtMotivo` (solo lectura) y
  lo recarga/amplía con `cargarMotivoTurno` → `PROC_CARGAR_MOTIVO_TURNO` y `ampliarMotivoTurno` →
  `PROC_AMPLIAR_MOTIVO_TURNO`.
- **Punto 1:** `linkIrAVista()` (no AMSA, turno de hoy) llama a `WS_PROC_MARCAR_ATENCION_MEDICO` →
  `PROC_MARCAR_ATENCION_MEDICO(COD_TURNO, COD_PROFESIONAL)`. Colores y leyenda: ver señales.
- **Punto 3:** ninguno de los dos formularios maneja `beforeunload`/`visibilitychange`. Teleconsulta
  vuelve a `/abm/turnos` con `location.href` al finalizar.

Sin verificar:
- **Ninguno de esos SP existe en la base DESARROLLO** (`PROC_GET_TURN_PROF_FEC_OCU`,
  `PROC_MARCAR_ATENCION_MEDICO`, `PROC_CARGAR_MOTIVO_TURNO`, `PROC_AMPLIAR_MOTIVO_TURNO`,
  `PROC_FINALIZAR_CONSULTA_MEDICA`, `PROC_VALIDA_FIN_CONSULTA`). No hay MCP `firebird-<base>` ni copia
  en `databases/` de la base de CAPS. Falta ver en la base de CAPS: de qué tabla/columna sale
  `MOTIVO`, qué campos graba `PROC_MARCAR_ATENCION_MEDICO` (probable `ASISTIO`/`FECHA_ATENDIO`) y si
  existe un estado "Paciente Atendido" con ese nombre en alguna tabla.
- Si CAPS tiene además `PRJ_AMSA` u otro precompilador (cambia qué colores y leyenda ve).

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| A | **Lo pedido tal cual**: botón "Iniciar consulta" que marca atendido + bloqueo total de la pestaña | El punto 3 no es implementable así; el punto 1 duplica lo que ya hace abrir al paciente | Atendido antes de atender; dos formas de marcar lo mismo |
| B | **Sin desarrollo / mínimo**: explicar que abrir al paciente ya marca la atención (verde oscuro) y corregir la leyenda de Turnos para que muestre los colores reales de CAPS | Si el problema era que "no se ve verde", lo resuelve con un cambio cosmético | No cubre el olvido de cerrar la consulta |
| C ⭐ | **Orientada a la necesidad** (bajo `PRJ_CAPS`): (1) leyenda alineada y estados claros: "En atención" al abrir (ya existe) y "Atendido" al finalizar; (2) que Finalizar de CAPS finalice de verdad (revisar por qué hoy no lo hace); (3) replicar el patrón AMSA: al abrir otro paciente o volver a Turnos con una consulta sin finalizar, preguntar "¿Marcar como atendido?"; más el aviso genérico del navegador al cerrar/recargar | Cubre las tres necesidades probables reutilizando lo que existe | Depende de por qué se desactivó Finalizar para CAPS; el aviso al cerrar no puede tener texto propio |
| D ✅ | Botón "Iniciar consulta" explícito en Teleconsulta que marca atención (en vez de marcarla al abrir) | Si el médico abre pacientes solo para mirar y eso hoy los marca por error | Cambia el flujo actual de marcado |

**Confirmada (Sebastián, 2026-10-19):** D + de C los puntos (1) leyenda/colores alineados, (2)
Finalizar que cierre y (3) pregunta al salir con el patrón AMSA + aviso del navegador. Sin estado
intermedio: "Atendido" al iniciar.

## Mensaje al cliente

No aplica: Sebastián confirmó la necesidad con CAPS. Se conserva el borrador original como
referencia (quedó desactualizado: CAPS eligió "Atendido" al iniciar, con botón explícito):

> Hola, revisamos lo conversado en la reunión. Entendemos que necesitan ver en la agenda qué pacientes
> ya fueron atendidos y evitar que queden consultas sin cerrar. Hoy, al abrir a un paciente desde la
> agenda, el turno ya queda marcado y se pinta de verde oscuro; vimos que la referencia de colores de
> la pantalla no coincide con esos colores, y lo vamos a corregir. Para no dejar consultas abiertas,
> proponemos que, si el médico pasa a otro paciente o vuelve a la agenda sin finalizar, el sistema le
> pregunte si quiere marcarlo como atendido. Los navegadores no permiten impedir que se cambie de
> pestaña; sí podemos mostrar un aviso al cerrar la ventana.

## Preguntas para Sebastián

Sobre la reunión (qué vio y qué dijo CAPS):
1. ¿Qué problema contaron? ¿Pacientes que quedan sin marcar como atendidos, que no se distinguen en la
   agenda, o médicos que abren la ficha y la dejan abierta?
2. ¿Saben que hoy, al hacer clic en el paciente en la agenda, el turno ya queda marcado y se pinta de
   verde oscuro? ¿Lo vieron en la reunión?
3. ¿El "verde de Paciente Atendido" que pidieron es el de la referencia de colores de arriba de la
   grilla? (Esa referencia es la de AMSA y no coincide con los colores que ve CAPS.)
4. ¿"Iniciar consulta" y "Paciente Atendido" son el mismo momento para ellos, o quieren "en atención"
   al empezar y "atendido" al terminar?
5. ¿Hay médicos que abren al paciente solo para mirar (antes de que entre)? Si es así, el marcado
   automático actual les molesta y el botón explícito tendría sentido (alternativa D).

Sobre el motivo de consulta:
6. ¿Para qué querían saber qué campo es "Motivos de la Consulta"? ¿Quieren verlo en otra pantalla, en
   un reporte, editarlo desde la consulta, o les aparece vacío?
7. ¿El motivo lo carga la recepción al dar el turno? ¿Dónde?

Sobre salir de la pestaña:
8. ¿Qué pasa hoy cuando el médico se va de la ficha sin terminar? ¿Qué consecuencia tiene (pacientes
   que figuran sin atender, cobros, estadísticas)?
9. ¿Les alcanza con que el sistema pregunte "¿Marcar como atendido?" al pasar a otro paciente o volver
   a la agenda, más el aviso genérico del navegador al cerrar? (No se puede bloquear el cambio de
   pestaña.)

Internas (para resolver nosotros):
10. ¿Por qué en Teleconsulta, para CAPS, el botón Finalizar solo guarda y no finaliza la consulta?
    ¿Quién lo pidió y sigue vigente?
11. ¿Tenemos acceso de lectura a la base de CAPS (MCP `firebird-<base>` o copia) para ver de dónde
    sale `MOTIVO` en `PROC_GET_TURN_PROF_FEC_OCU` y qué graba `PROC_MARCAR_ATENCION_MEDICO`?
12. ¿CAPS tiene algún otro precompilador además de `PRJ_CAPS` (por ejemplo `PRJ_AMSA`)?

## Análisis en la base de CAPS (`firebird-testing-caps`, `PUBLICACION3.FDB`, 2026-10-19)

Base de testing con datos reales de CAPS. Precompiladores activos (`TABLA_PRECOMPILADORES`):
**`PRJ_CAPS`, `PRJ_PARAGUAY`** (no `PRJ_AMSA`, no `PRJ_ODONTOS`, no `PRJ_AREVALO`). Muestra: turnos
de los últimos 180 días = 10.506.

### Ciclo de vida del turno hoy (quién escribe qué)

| Momento | Quién | Campos de `TURNOS` |
|---|---|---|
| Recepción marca que el paciente llegó | `PROC_MARCAR_DESM_ASISTENCIA(MARCAR_SINO=1)` (turnero) | `ASISTIO = 1`, `FECHA_ATENDIO`, `FECHA_INGRESO_SALA_CLIENTE`, `COD_USUARIO_ASISTIO` |
| Médico abre la HC desde Turnos (turno de hoy) | `linkIrAVista()` → `PROC_MARCAR_ATENCION_MEDICO` | `FECHA_HORA_ASISTIO`, `FECHA_INGRESO_SALA_CLIENTE` (**solo si ya tiene `FECHA_ATENDIO`**) |
| Médico guarda la consulta por primera vez | `setInsConsultaMedica` → `PROC_INS_CONSULTAS_MEDICAS` | `FECHA_HORA_ASISTIO = FECHA_CONSULTA` (solo fecha → 00:00), `COD_CONSULTA_MEDICA` |
| Médico actualiza la consulta | `PROC_ACTUALIZAR_CONSULTAS_MED` | `FECHA_HORA_ASISTIO = CURRENT_TIMESTAMP` |
| Médico finaliza | `setFinalizarConsulta` → `PROC_FINALIZAR_CONSULTA_MEDICA` | `CONSULTAS_MEDICAS.FECHA_FINALIZAR_ORIENTACION` (no toca `TURNOS`) |

- **`FECHA_HORA_ASISTIO` es el "atendido por el médico"** y hoy lo escriben **tres caminos**: abrir la
  HC, guardar la consulta y actualizarla. Quitar solo el marcado al abrir no alcanza si se quiere que
  el botón sea la única forma de marcar atendido (ver pregunta A).
- `TURNOS.CONSULTA_INICIADA` existe pero **no la usa ningún SP ni trigger** y está vacía en el 100%
  de los turnos. Es candidata natural para registrar "Iniciar atención" sin agregar columnas.
- Datos que muestran el desorden actual: turnos con `FECHA_HORA_ASISTIO` **anterior** a
  `FECHA_ATENDIO` (el médico "atendió" antes de que recepción marcara la llegada, p. ej. 451648),
  turnos con `ASISTIO = 0` y `FECHA_HORA_ASISTIO` cargada (449645, 449648, 451787: consulta guardada
  sin llegada marcada) y `FECHA_HORA_ASISTIO` a las 00:00 (vino de `PROC_INS_CONSULTAS_MEDICAS`).
- **Finalizar:** de 65 consultas médicas vinculadas a turnos del último año, **solo 4 están
  finalizadas**. Confirma que con `PRJ_CAPS` el botón Finalizar no cierra. El bloqueo de edición a
  las 4 h de finalizada solo corre en la rama AMSA (`llenarCamposGetConsultaMedicaAmsa`), así que
  activar el cierre para CAPS no bloquea la edición de la HC.
- **Posible bug en `PROC_MARCAR_ATENCION_MEDICO`:** la validación "El turno ya está marcado como
  atendido" consulta `T.COD_PROFESIONAL = 1` (constante) en vez de mirar `FECHA_HORA_ASISTIO`. Hoy
  solo bloquea turnos del profesional 1; nunca detecta un turno ya atendido.

### Colores de la grilla de Turnos para CAPS (rama no AMSA de `pintargrilla()`)

| Estado real | Condición | Color pintado | Qué dice la leyenda que ve CAPS (`div_referencias_1`, la de AMSA) |
|---|---|---|---|
| Sin llegada | `ASISTIO = 0`, sin `FECHA_HORA_ASISTIO` | blanco | — (la leyenda dice "Pendientes" = amarillo, que CAPS nunca ve) |
| Llegó, espera al médico | `ASISTIO = 1`, `FECHA_ATENDIO`, sin `FECHA_HORA_ASISTIO` | verde oscuro `#36912f` | parecido a **"Pacientes Finalizados"** (`#1f801cba`) |
| Atendido por el médico | `ASISTIO = 1`, `FECHA_ATENDIO`, con `FECHA_HORA_ASISTIO` | `lime` | parecido a "Pacientes Atendidos" (`#00FF00`) |
| Consulta finalizada | `FINALIZADO = 1` (`FECHA_FINALIZAR_ORIENTACION`) | gris `#B2B2B2` | — (no figura) |
| Consulta sin llegada marcada | `ASISTIO = 0` con `FECHA_HORA_ASISTIO` | sin color (`"#white"` inválido) | — |

La leyenda que hoy ve CAPS no corresponde a sus colores: un paciente que solo llegó se ve como
"Finalizado". La leyenda `div_referencias_2` (Odontos) sí coincide con la rama no AMSA (verde oscuro
/ lima), aunque la etiqueta "Pendientes" para el verde oscuro es engañosa.

### Motivo de consulta

- La columna "Motivos de la Consulta" (`MOTIVO`) = `SUBSTRING(TURNOS.COMENTARIO FROM 1 FOR 150)` sin
  saltos de línea. `PROC_GET_TURN_PROF_FEC_OCU` lee `T.MOTIVO` pero lo **pisa** con `COMENTARIO`.
  Es el mismo dato que la columna "Comentario ATC".
- `TURNOS.COMENTARIO` tiene texto en 4.497 de 10.506 turnos, y es una nota de recepción, no un motivo
  clínico: "CONFIRMO", "PEDIRLE EL PEDIDO ORIGINAL", "2900 CADA CODIGO", "tiene q firmar- recupera".
- `TURNOS.MOTIVO` existe y está **vacío en el 100%** de los turnos.
- **Visación:** turno y visación se vinculan 1 a 1 por `COD_TALONARIO + NRO_COMPROBANTE` (5.208 de
  5.208 turnos visados; ~50% de los turnos tiene visación). La visación la genera
  `PROC_SET_TURNO_FACTURAR(PROCESO='VISACIONES')` y su `OBSERVACIONES`/`SERVICIO` es siempre el texto
  automático "VISACION DE TURNO: n" (100%; `OBS_INTERNA` vacía). **No hay texto libre en la visación.**
- El "detalle" de la visación son las **prestaciones del turno** (`TURNOS_SERVICIOS` → `ARTICULOS`,
  copiadas al comprobante): p. ej. "CONSULTA", "FISIOTERAPIA CONSULTA/SESION", "PSICOLOGIA CONSULTA /
  SESION (T)". El SP **ya lo devuelve** como `SERVICIO` y la grilla tiene la columna "Servicio",
  oculta para no-Odontos en `ocultarColumnasPRJ()`.
- Conclusión: si "detalle de la Visación" = prestaciones, el cambio es solo de formulario (usar
  `SERVICIO` como motivo en CAPS, en la grilla y en lo que se pasa a Teleconsulta por `&motivo=`).
  Sin SQL nuevo. Falta confirmarlo (pregunta B).

### Otros hallazgos (fuera del pedido)

- En la base de CAPS **no existen** los webservices `llamarTurnoPaciente`, `cargarMotivoTurno` ni
  `ampliarMotivoTurno`. El botón "Llamar paciente" de Teleconsulta/Turnos fallaría si se usa en CAPS.
- `PROC_GET_TURN_PROF_FEC_OCU` filtra por `COD_PROVEEDOR` y fechas, pero ignora `COD_SUCURSAL`.

### Preguntas que quedan para Sebastián

- **A.** Si el médico guarda la consulta sin haber tocado "Iniciar atención", ¿el paciente queda
  atendido igual (como hoy) o no se debe poder guardar sin iniciar?
**Respuestas (Sebastián, 2026-10-19):**

| # | Respuesta | Consecuencia |
|---|---|---|
| A | Sí: guardar sin iniciar = como si hubiera iniciado y después guardado | `PROC_INS_CONSULTAS_MEDICAS`/`PROC_ACTUALIZAR_CONSULTAS_MED` siguen marcando atendido; solo se saca el marcado al **abrir** la HC (CAPS) |
| B | Sí, son las prestaciones | Motivo en CAPS = `SERVICIO` (grilla y `&motivo=` a Teleconsulta). Sin SQL |
| C | No hace falta que recepción la haya marcado: "Iniciar atención" debe marcar la asistencia | El botón marca llegada si falta (`ASISTIO = 1`, `FECHA_ATENDIO`, `COD_USUARIO_ASISTIO`) y atención (`FECHA_HORA_ASISTIO`); hoy `PROC_MARCAR_ATENCION_MEDICO` no hace lo primero → SP nuevo o ajustado vía `db-scripts/`. Por A, guardar sin iniciar debería dejar el turno igual que el botón (revisar que también marque asistencia) |
| D | En Teleconsulta, en la barra de botones de "Receta médica", "Adjuntar documento", "Solicitud de examen", etc. | Control nuevo en ese contenedor, visible solo con `PRJ_CAPS` |
| E | Beige = pendiente en espera; verde lima = siendo atendido; verde oscuro = finalizado | Reasignar colores en `pintargrilla()`/`validarAsistencia()` para CAPS y leyenda propia (ver abajo) |

Colores CAPS confirmados (rama `PRJ_CAPS`):

| Estado | Condición | Color |
|---|---|---|
| Sin llegada | `ASISTIO = 0`, sin `FECHA_HORA_ASISTIO` | blanco (no lo mencionó; se mantiene, a confirmar) |
| Pendiente en espera | `ASISTIO = 1`, sin `FECHA_HORA_ASISTIO` | **beige** |
| Siendo atendido | `FECHA_HORA_ASISTIO` y consulta sin finalizar | **verde lima** |
| Finalizado | `FECHA_FINALIZAR_ORIENTACION` | **verde oscuro** |

- **B.** El "detalle de la Visación", ¿son las prestaciones (p. ej. "FISIOTERAPIA CONSULTA/SESION")?
  En la visación no hay otro texto. Si es otra cosa, ¿en qué pantalla del turnero se carga?
- **C.** ¿"Iniciar atención" se exige que recepción haya marcado la llegada antes (hoy el marcado al
  abrir solo funciona si la llegada está marcada)?
- **D.** ¿El botón va en Turnos (en la fila) o en Teleconsulta (dentro de la HC)? Con lo pedido, en
  Teleconsulta: abrir la HC solo mira, el botón inicia.
- **E.** Al finalizar, ¿qué color esperan (gris actual) y qué texto en la leyenda? Propuesta de
  leyenda CAPS: Sin llegada (blanco) / En espera (verde oscuro) / Atendido (lima) / Finalizado (gris).

## Respuestas de Sebastián (2026-10-19)

| # | Respuesta |
|---|---|
| 1 | Abrir la HC de un paciente aún no atendido lo marca como atendido; no debe ser así. Botón para indicar que comenzó la atención; al cambiar de pantalla o salir, preguntar si terminó; colores según estado |
| 2 | Cambiarlo por un botón explícito |
| 3 | Sí, se refiere a los colores de la leyenda de arriba |
| 4 | Atendido al comenzar, con botón "Iniciar atención" |
| 5 | Sí hay médicos que abren para mirar, y molesta |
| 6 | Para cambiar la fuente de datos del campo motivo |
| 7 | Se carga en el turnero: es el detalle de la Visación |
| 8 | Impacta en cobros y estadísticas |
| 9 | "Supongo que sí" |
| 10 | Finalizar debería cerrar la consulta |
| 11 | No sabe (acceso a la base de CAPS) |
| 12 | `PRJ_CAPS`; puede que use otro precompilador |

## Pendiente

- ~~Fuente del motivo~~ → resuelto en "Análisis en la base de CAPS": hoy es `TURNOS.COMENTARIO`; el
  detalle de la visación son las prestaciones (`SERVICIO`). Falta confirmar con Sebastián (pregunta B).
- ~~Acceso a la base de CAPS~~ → `firebird-testing-caps` (solo lectura).
- ~~Precompiladores~~ → `PRJ_CAPS`, `PRJ_PARAGUAY`.
- ~~Por qué `PRJ_CAPS` desactivó Finalizar~~ → no se encontró motivo técnico; activarlo no bloquea la
  edición (el bloqueo de 4 h es solo AMSA). Sebastián confirmó que debe cerrar.
- ~~Preguntas A–E~~ → respondidas (sección del análisis).
- Confirmar el color de "Sin llegada" (blanco) y si el gris actual de finalizado desaparece.
- Teleconsulta abierta desde fuera de Turnos (p. ej. historial) sin turno: el botón no debe aparecer
  o debe quedar deshabilitado.
- **Turnos de días anteriores:** hoy el marcado solo ocurre si el turno es de hoy. Definir si "Iniciar
  atención" se permite en turnos de otros días.
- Decidir si se corrige el bug de `PROC_MARCAR_ATENCION_MEDICO` (`COD_PROFESIONAL = 1`) dentro de este
  change: es un SP compartido, va por `db-scripts/` con análisis de impacto.
