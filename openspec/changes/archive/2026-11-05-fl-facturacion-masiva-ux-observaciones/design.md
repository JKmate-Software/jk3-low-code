## Context

El circuito de `BTNGENERAR_CLICK.js` en `1002011664-facturacion_masiva` encadena, todo en modo
síncrono (`asincrono: false` en cada `WebserviceJKMT.Ejecutar`): `seleccionarSemiFac` (por fila),
`generarFacturaSemiXEnt` (`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`), `getRepFacturacion`,
`getCodFormatoImpWEB3Xtalonario`, `getFormatoImpresion` y finalmente
`ReporteJKMT.stimulsoft(...)` para imprimir. Hoy:
- No hay ningún indicador de que el proceso está corriendo.
- Los `WebserviceJKMT.Ejecutar` que fallan a nivel red/SP sí muestran `BSAlert(error)` en su callback
  de error, pero `getRepFacturacion` sin resultados no dispara ese callback de error (devuelve
  `resultados.length == 0` sin ser un error de ejecución) y el código sigue adelante armando el JSON
  del reporte con variables `undefined`.
- No existe ninguna confirmación de éxito.
- `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` hardcodea la leyenda de IVA cuando `NRO_COMPROBANTE STARTING
  WITH 'B'`, y dedica `TALONARIOS.OBSERVACIONES` (disponible en la tabla) sin usarlo.
- No existe ningún campo en el formulario para que el usuario cargue una observación puntual al
  momento de facturar — la única fuente posible de texto es la configuración fija del talonario.
- `ReporteJKMT.stimulsoft` no tiene callback de éxito/error (ver
  `skills/api/api-reportes.md`): una falla de renderizado del lado del servidor de reportes no es
  detectable desde este evento.

Ver `proposal.md` - Why/What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Dar feedback visual de procesamiento y mensajes de éxito/error usando los mecanismos nativos ya
  documentados (`BSNotify`, `BSAlert`) sin introducir controles nuevos para ese fin.
- Cortar el circuito ante cualquier condición de "no hay dato para seguir" en vez de continuar con
  variables vacías/`undefined`.
- Mover la fuente del texto de `COMPROBANTES.OBSERVACIONES` a la combinación de
  `TALONARIOS.OBSERVACIONES` y una observación opcional cargada por el usuario en el formulario,
  dentro de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`.

**Non-Goals:**
- No se cubre feedback de error del renderizado interno de Stimulsoft (la API `ReporteJKMT.stimulsoft`
  no expone callback — queda fuera de alcance porque no hay forma de instrumentarlo desde este
  evento).
- No se linkean las dependencias faltantes en `dependencias/dependencias.json` (señalado en el
  proposal, pendiente de confirmación explícita del desarrollador, fuera de este change).
- No se rediseña el resto del formulario ni otros botones (`BTNFILTRAR`).
- No se persiste ni reutiliza la observación cargada por el usuario más allá del comprobante que
  genera: es un campo de carga puntual, no una configuración.

## Decisions

- **Spinner vía `showLoading()`/`hideLoading()`** en vez de `BSNotify(mensaje, "wait")` o un
  control/overlay nuevo. Se descartó `BSNotify("wait")` (primera elección) al revisar su
  implementación real en `site.js`: es un toast con `setTimeout` fijo de 2.5s que se autodescarta
  pase lo que pase, sin ningún método para cerrarlo antes — no sirve para un circuito síncrono de
  varios `WebserviceJKMT.Ejecutar` + impresión que puede durar más que eso. `showLoading()`/
  `hideLoading()` sí es explícito (sin auto-cierre) y ya es parte del framework: lo usa `cABMForm.js`
  para el mismo propósito en otro flujo. También evita crear un `PANEL`/control de overlay y el
  riesgo conocido de `crear_control` rechazando tipos de control por el bug de enum
  (`skills/add_control.md`). Se llama `showLoading()` al inicio de `BTNGENERAR_CLICK` (tras pasar las
  validaciones de campos existentes) y `hideLoading()` explícitamente en cada punto de salida (éxito
  y cada `return`/corte por error).
- **Mensajes de error vía `BSAlert(mensaje, "error")`**, tomando el texto tal cual de `MENSAJE_ERROR`
  o del mensaje de error de red/SP — sin texto propio del frontend, según lo pedido ("el frontend es
  tonto, solo muestra").
- **Cortar el flujo cuando `getRepFacturacion` no devuelve filas**: se agrega una validación explícita
  de `resultados.length > 0` en su callback de éxito (hoy falta), mostrando error y evitando que el
  flujo llegue a `ReporteJKMT.stimulsoft` con datos incompletos.
- **Campo nuevo "Observaciones"**: control de texto libre (tipo a confirmar en diseño de detalle —
  candidato `TEXTAREA` por si se carga un texto largo), opcional, ubicado junto a los demás filtros del
  formulario. Se crea con `crear_control` (cambio estructural). Su valor se lee en
  `BTNGENERAR_CLICK.js` (en blanco si no se cargó nada) y se agrega como parámetro nuevo (ej.
  `OBSERVACION_USUARIO`) al llamado a `generarFacturaSemiXEnt`, sumado con
  `agregar_parametro_webservice` al webservice y al procedure.
- **`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`**: se reemplaza el bloque `IF NRO_COMPROBANTE STARTING WITH 'B'`
  por una lectura directa de `TALONARIOS.OBSERVACIONES WHERE COD_TALONARIO = :COD_TALONARIO`,
  concatenada con el nuevo parámetro `:OBSERVACION_USUARIO` separados por un **doble** salto de línea
  (`ascii_char(13) || ascii_char(10)` dos veces — una línea en blanco entre ambos), asignada a `OBS`
  sin condición de letra. Si alguno de los dos lados es nulo/vacío se usa solo el otro, sin salto de
  línea colgando (ver escenarios del spec). Se elimina la variable `IVA` y el cálculo asociado, que ya
  no se usan. El separador pasó de un solo salto de línea a doble tras probarlo manualmente: con uno
  solo el texto del talonario y el del usuario se veían "pegados".
- **`PROC_INSERT_DETALLE_COMPRO_OBS`**: bug preexistente encontrado al testear este change — su
  último parámetro (`OBS_DETALLE`) estaba declarado `VARCHAR(100)` pese a concatenarse e insertarse
  directo en `DET_COMPROBANTES.DETALLE`, que es `BLOB SUB_TYPE 1`. La llamada desde
  `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (rama `EN_UNA_SOLA_LINEA = 0`, detalle por extinto) ya pasaba un
  `OBS` de hasta 9999 caracteres antes de este change — nunca se había ejercitado con un texto de más
  de 100 caracteres. Se amplía `OBS_DETALLE` a `BLOB SUB_TYPE 1` para que coincida con el tipo real de
  la columna destino, en vez de dejarlo en un `VARCHAR` arbitrario. Único caller confirmado
  (`get_dependencies`): `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` — ensanchar el tipo es compatible hacia
  atrás.
- **Alcance de la leyenda de IVA**: por decisión explícita del desarrollador, se elimina por completo
  del procedure (no se mantiene ni se concatena automáticamente) — el cliente que la necesite la carga
  en `TALONARIOS.OBSERVACIONES` de su propio talonario, o el usuario la carga puntualmente en el campo
  "Observaciones" al facturar.

## Risks / Trade-offs

- [Una falla de renderizado de Stimulsoft server-side sigue sin feedback al usuario, porque la API
  cliente no expone ese resultado] → Fuera de alcance (ver Non-Goals); si se vuelve un problema
  recurrente, requeriría un change aparte sobre `ReporteJKMT`/el visor de reportes, no sobre este
  formulario.
- [**BREAKING** para clientes que hoy dependen del texto legal fijo de IVA en comprobantes tipo B sin
  saber que viene hardcodeado] → Antes de aplicar en producción de cualquier cliente que facture tipo
  B, verificar si necesitan la leyenda y cargarla en `TALONARIOS.OBSERVACIONES` de sus talonarios
  correspondientes (incluye validar el caso de VALLES UNIDOS).
- [Cambiar `COMPROBANTES.OBSERVACIONES` para que tome `TALONARIOS.OBSERVACIONES` en comprobantes que
  antes quedaban con `OBSERVACIONES = ''` (no tipo B) puede sorprender si algún talonario ya tiene
  cargado ahí texto pensado para otro uso] → Revisar con el desarrollador/cliente qué talonarios de
  VALLES UNIDOS tienen `OBSERVACIONES` cargado antes de aplicar en esa base.
- [El campo "Observaciones" es de carga manual por factura: si el usuario que factura masivamente
  selecciona varios registros en la grilla, el mismo texto cargado se aplica a todos los comprobantes
  generados en esa tanda, no uno distinto por fila] → Comportamiento aceptado: coincide con que
  `generarFacturaSemiXEnt` ya recibe un único juego de parámetros por ejecución del botón, no por fila.

## Migration Plan

- Script SQL de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` en `db-scripts/facturacion_masiva/pendientes/`,
  con el `CREATE OR ALTER` del procedure actual guardado en
  `db-scripts/facturacion_masiva/rollback/` antes de aplicar (flujo estándar de "Seguridad de datos"
  de `CLAUDE.md`).
- Sin migración de datos: no se reescriben `COMPROBANTES.OBSERVACIONES` ya existentes, el cambio solo
  afecta comprobantes generados a partir de la nueva versión del procedure.
- Rollback: restaurar el procedure desde `db-scripts/facturacion_masiva/rollback/` revierte el
  comportamiento de `OBSERVACIONES`; revertir el `.js` de `BTNGENERAR_CLICK` (control de versiones)
  revierte el spinner/mensajes y la lectura del campo nuevo; eliminar el control "Observaciones" queda
  fuera del rollback automático (no existe tool de borrado simétrica documentada para este caso —
  evaluar manualmente si hace falta).
