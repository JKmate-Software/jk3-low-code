**Tarea JKmate:** #6016 -- Rediseñar esquema de configuración/ejecución de Playwright para no depender de un único entorno fijo

## Why

Los 35 specs de `playwright/specs/` hardcodean la instancia contra la que corren (28 `'DESARROLLO'`, 6 `'PLENITEST'`, 1 `'HONDURAS'`) y assertean datos concretos de esa base (`anulacionasientos` asume `COD_EMPRESA` 23; `consulta_mostrador_servicios_sociales` depende de clientes reales de DESARROLLO y de que el precompilador `PRJ_ODONTOS` esté apagado; `cobranza_mantenimiento` espera cobros en un período fijo). Consecuencia: un spec escrito en un entorno no sirve en ningún otro, y los 11 que apuntan a `PLENITEST`/`HONDURAS` hoy ni siquiera arrancan — `loadConfig` tira error porque esos `playwright/local/<Instancia>.json` no existen en la máquina.

El equipo trabaja contra bases heterogéneas (DESARROLLO, HONDURAS, LOCAL/Chile, PLENITUD/Colombia) y se suman 3 entornos de testing sin datos controlados. Con el esquema actual eso es inviable. Además, la caída del único servidor de una instancia hace fallar toda la corrida con `net::ERR_CONNECTION_TIMED_OUT`, indistinguible a simple vista de una regresión real (disparador original de la tarea #6016: 6 de 12 tests de `ver_comprobantes_proveedores.spec.js` el 2026-09-15).

## What Changes

- **BREAKING** — `abrirFormulario({ page, formulario })` deja de recibir `instancia`: el entorno lo aporta el project activo de Playwright, no el spec. Los 35 specs se actualizan.
- **BREAKING** — Los specs existentes se convierten de E2E de negocio a **smoke tests**: verifican que el formulario abra sin error y que sus controles básicos respondan. La cobertura de negocio actual no se preserva; pasa a verificación manual.
- `playwright.config.js` genera **un project por cada `playwright/local/*.json`** presente en la máquina. Sin `--project` corre todos los entornos que ese dev tenga; `--project=HONDURAS` acota a uno. Sumar un entorno de testing = sumar un JSON, sin tocar código.
- Nuevo helper de **ritual smoke** reutilizable: combo abre y lista sin error, check togglea, campo fecha acepta un valor, grilla renderiza sus columnas, consola del browser sin errores, sin respuestas HTTP 500. Prohibido assertear cantidades o datos concretos.
- Nuevo **manifiesto de formularios generado desde la BD** y versionado, con comando para regenerarlo, más un spec genérico que lo itera emitiendo un test por formulario.
- **Escape hatch**: sigue siendo posible escribir un spec puntual por formulario cuando el ritual genérico no alcanza, usando los mismos helpers y los mismos projects.
- Un formulario **no disponible en un entorno** (precompilador/módulo apagado, sin permiso) queda *skipped con motivo explícito*, nunca *failed*.
- **Reuso de sesión por entorno** (`storageState`): un login por project en vez de uno por test.
- **Preflight de entorno inalcanzable**: si el `baseUrl` de un project no responde, ese project se salta con motivo explícito y los demás corren igual; el fallo de infra queda distinguible de una regresión real en el reporte y en el exit code.
- Documentación actualizada: `playwright/README.md`, `docs/testing/playwright-config.md` y la regla de ejecución acotada de `CLAUDE.md` (pasa de "el spec del formulario" a `npm test -- -g "<formulario>"`).

## Capabilities

### New Capabilities
- `testing/smoke-multientorno`: cómo se configuran, seleccionan y ejecutan los tests automatizados de formularios contra N entornos (bases) heterogéneos — resolución de entorno por project, ritual smoke portable, manifiesto de formularios, aplicabilidad por entorno, reuso de sesión y tratamiento de entorno inalcanzable.

### Modified Capabilities
<!-- Ninguna. Las 47 capabilities existentes en openspec/specs/ describen comportamiento de formularios de negocio; este change no altera ninguno de esos comportamientos, solo cómo se los prueba. -->

## Impact

**Código afectado (rutas completas)**
- `playwright/playwright.config.js` — reescritura: genera projects desde `playwright/local/*.json`, define `globalSetup`, `storageState` y reporter.
- `playwright/helpers/login.js` — `abrirFormulario` pierde el parámetro `instancia`; `loadConfig` pasa a resolver el entorno desde el project activo.
- `playwright/helpers/smoke.js` — **nuevo**: ritual smoke reutilizable.
- `playwright/specs/*.spec.js` — los 35 specs: se les quita `instancia` y se los reduce a smoke.
- `playwright/specs/_smoke.spec.js` (o equivalente) — **nuevo**: spec genérico que itera el manifiesto.
- `playwright/formularios.json` (o equivalente) — **nuevo**: manifiesto versionado de formularios a smoke-testear.
- `playwright/run-tests.js` — remapeo de exit code para distinguir "entorno inalcanzable" de falla de aserciones.
- `playwright/local/<Entorno>.json` — schema extendido (gitignorado, cada dev mantiene el suyo).
- Script generador del manifiesto (ubicación a definir en `design.md`).

**Tools MCP para cambio estructural**
- Ninguna. Este change no toca formularios de JK3 (ni controles, ni columnas de grilla, ni eventos), así que no intervienen `crear_control`/`modificar_control`/`crear_evento_*` ni el protocolo de `compilar_y_previsualizar`.

**Cambios de BD**
- Sin cambios de esquema. La generación del manifiesto es una consulta de **solo lectura** contra el catálogo de procesos del sistema — no hay DDL ni INSERT, por lo que no aplica el circuito de `db-scripts/<Formulario>/pendientes/`. La tabla/vista exacta queda por determinar en `design.md` (el MCP `jk3-DESARROLLO` falló al consultarse durante la exploración).

**Dependencias nuevas a declarar en `dependencias.json`**
- Ninguna. El change no agrega webservices, browsers ni reportes a ningún formulario.

**Documentación**
- `playwright/README.md`, `docs/testing/playwright-config.md`, `CLAUDE.md`.

**Riesgo asumido explícitamente**
- Se pierde la cobertura de negocio de los 35 specs actuales. Es una decisión tomada por el desarrollador: la suite es reciente y el valor buscado es cobertura amplia y portable (¿abre? ¿los controles responden?) por sobre cobertura profunda en una sola base.
