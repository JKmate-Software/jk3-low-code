# Tasks

## 1. Base de datos: rango sin parcelas al guardar

- [x] 1.1 Respaldar el cuerpo actual de `PROC_INS_COSTOS_PARCELAS` con `extract_ddl` (`jk3-*`) en `db-scripts/costos_parcelas/rollback/proc-ins-costos-parcelas-rango-vacio-rollback.sql`. Verificar que el archivo tenga el `CREATE OR ALTER` completo, sin el bloque `NOT EXISTS` nuevo
- [x] 1.2 Respaldar el cuerpo actual de `PROC_INS_COSTOS_FIJOS_PARCELAS` con `extract_ddl` en `db-scripts/costos_parcelas/rollback/proc-ins-costos-fijos-parcelas-rango-vacio-rollback.sql`, y verificar lo mismo
- [x] 1.3 Aplicar `db-scripts/costos_parcelas/pendientes/proc-ins-costos-parcelas-rango-vacio.sql` en DESARROLLO (con confirmación, vía `jkmate-apply`). Verificar con `SELECT * FROM PROC_INS_COSTOS_PARCELAS(<zona>, <manzana>, 'Z', 'Z', 999, 999, CURRENT_DATE, 1, 0)` sobre un rango sin parcelas: debe devolver `RESULTADO = 0` y `MENSAJE_ERROR = 'No hay parcelas en el rango indicado'`, sin filas nuevas en `COSTOS_PARCELAS`. Correrlo dentro de una transacción que se descarta
- [x] 1.4 Aplicar `db-scripts/costos_parcelas/pendientes/proc-ins-costos-fijos-parcelas-rango-vacio.sql` en DESARROLLO (mismo grupo de confirmación). Verificar con un rango sin parcelas: `RESULTADO = 0` y el mismo mensaje

## 2. Formulario: mensajes y manejo de respuestas

- [x] 2.1 En `eventos/111741392-FORM_SCRIPTS.js`, `BuscarCostosVariables`: reemplazar "No hay parcelas con costos" por "Este rango de parcelas aun no tiene costos cargados" y `alert(error)` por `BSAlert(error)`. Verificar releyendo el archivo completo en frío contra el original (no se pierde `BuscarCostosFijos` ni `PanelActivo`)
- [x] 2.2 En `eventos/111741392-FORM_SCRIPTS.js`, `BuscarCostosFijos`: mismo mensaje nuevo, `FuncionesGrillas.limpiarGrilla("grillaCostosFijos")` en vez de `grillaCostosParcelas`, y `alert(error)` → `BSAlert(error)`. Verificar con una relectura en frío
- [x] 2.3 En `eventos/111741392-111746380-BTN_GUARDAR_CLICK.js`: en el callback de éxito, si `!resultados || !resultados.length`, ocultar `#spinner` y mostrar `BSAlert("No se recibió respuesta del servidor")` antes de leer `resultados[0]`; además `alert(error)` → `BSAlert(error)`. Verificar con una relectura en frío
- [x] 2.4 En `eventos/111741392-1124652-BTNGUARDARCOSTOSFIJOS_CLICK.js`: el mismo control de respuesta vacía y `alert(error)` → `BSAlert(error)`. Verificar con una relectura en frío
- [x] 2.5 Llamar `compilar_y_previsualizar` (form `111741392`) y esperar `exitoso: true`. Verificar en frío que `eventos/*.js` tenga el código nuevo (`form.html` no embebe el JS de eventos) y que no quede ningún `alert(` en los cuatro archivos tocados

## 3. Verificación funcional

- [x] 3.1 Testing automatizado (Playwright): `costos_parcelas` (`111741392`) ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y no hay spec para escribir. Correr `npm test -- -g "costos_parcelas"` desde la toolchain de `playwright/` (ver `playwright/README.md`) y verificar que pase en verde
- [x] 3.2 Testing con Claude in Chrome sobre DESARROLLO: (a) en "Costos variables", buscar un rango sin costos → "Este rango de parcelas aun no tiene costos cargados"; (b) lo mismo en "Costos fijos", con la grilla de costos variables intacta; (c) guardar un costo variable en un rango sin parcelas → "No hay parcelas en el rango indicado" y no aparece "Costos guardados"; (d) lo mismo con costos fijos; (e) guardar en un rango válido sigue mostrando "Costos guardados" y la búsqueda posterior trae el costo. Dejar constancia de lo ejercitado (capturas o descripción)
  - Constancia (2026-11-12): probado por el desarrollador en el testing del cliente (no en DESARROLLO, que no tiene parcelas con letra/número), tras aplicar la migración (script 6). Con capturas: (a) CRIPTAS / ETERNIDAD, letras hasta D, números 1–2 → "Este rango de parcelas aun no tiene costos cargados"; (c) letras W–W, números 1–2, fecha 01/11/2026, costo 1 → "No hay parcelas en el rango indicado". (b), (d) y (e) no se ejercitaron: el desarrollador consideró suficientes (a) y (c), que son los casos que pidió el usuario.

## Workflow follow-up

- Archivar con `jkmate-archive`: sincroniza `costos_parcelas/carga-costos-parcelas` y ofrece subir el DDL de los dos SP al repositorio central de migraciones, para que llegue a `tepic-prod`.
- Deuda documentada en `design.md` (hallazgos 6 a 12), para un change aparte si se prioriza.
