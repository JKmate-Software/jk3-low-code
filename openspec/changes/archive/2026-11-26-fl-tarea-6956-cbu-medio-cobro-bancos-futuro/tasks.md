# Tasks

## 1. Visibilidad del CBU en el frame

- [x] 1.1 Copiar `JK3-ADA/Forms/1002011678-frame_medios_cobros/eventos/1002011678-FORM_SCRIPTS.js`
  al scratchpad como respaldo y confirmar que el `if` vigente es
  `!existePrecompilador("PRJ_ARGENTINA") && !existePrecompilador("PRJ_ROVIEDO")` (si cambió,
  parar y revisar con el desarrollador).
- [x] 1.2 Editar ese `.js` (evento `FORM_SCRIPTS` existente, edición directa) agregando
  `&& !existePrecompilador("PRJ_FUTURO")` a la condición que oculta
  `$("#FRAME_MODCOBRO_BAN_CBU").parent()`, en varias líneas según design.md (≤ 120 caracteres).
  Verificar releyendo en frío y comparando con el respaldo: la única diferencia es ese `if`.
- [x] 1.3 `compilar_y_previsualizar` del frame (1002011678) y de `abm/cambio_medio_cobro`
  (111741427); esperar `exitoso: true` y buscar `existePrecompilador("PRJ_FUTURO")` en el
  `form.html` fresco del frame. (Hecho: `form.html` no incluye el JS de `FORM_SCRIPTS`; se verificó en
  `PROCESOS_SISTEMAS_EVENTOS`: nueva versión `COD_MODIFICACION` 13 del evento 1030 con `PRJ_FUTURO`.)

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): ambos formularios ya están en
  `playwright/formularios.json` (`cambio_medio_cobro` con spec puntual
  `frame_medios_cobros.spec.js`); correr `npm test -- -g "frame_medios_cobros"` y
  `npm test -- -g "cambio_medio_cobro"` y verificar que pasan (smoke, no aval funcional).
  (Hecho 2026-11-26, project PLENITEST: 3/3 pasados.)
- [x] 2.2 ~~Testing con Claude in Chrome en PLENITEST: abrir `abm/cambio_medio_cobro`, elegir un
  medio de cobro Bancos y verificar que el CBU se comporta según los precompiladores de esta
  instancia (visible si tiene `PRJ_ARGENTINA`/`PRJ_ROVIEDO`/`PRJ_FUTURO`, oculto si no), sin
  errores en consola.~~ (Descartada 2026-11-26: extensión de Chrome no conectada y PLENITEST no
  tiene ninguno de los tres precompiladores; el caso `PRJ_FUTURO` lo cubre 2.3.)
- [x] 2.3 Verificación manual en una base con `PRJ_FUTURO` (Futuro): con un medio de cobro Bancos,
  el CBU aparece, se guarda y se recupera al reabrir; y se puede guardar con el CBU vacío.
  Requiere confirmación del desarrollador (captura o descripción de lo visto).
  (Confirmado por el desarrollador el 2026-11-26: "Ya probé en Futuro, OK"; sin captura ni detalle.)
