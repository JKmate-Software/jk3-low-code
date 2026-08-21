# Integrar testing con Playwright al flujo OpenSpec

## Objetivo

Que la etapa final de un change (hoy, la sección "Verificación manual" de
`tasks.md`) incluya (o directamente sea reemplazada por) pasos de testing
automatizado con Playwright, apoyándose en `playwright/` (ver
`docs/testing/playwright-config.md` para la config y
`docs/testing/instalador-playwright.md` para el setup de la máquina).

## Qué se agregó a `openspec/config.yaml`

`context`, `rules.tasks` y `operations.apply/archive.guidance` ya están completados
en el archivo real con la convención de abajo, para que cualquier change nuevo la
tenga presente al generar `tasks.md`:

```yaml
context: |
  Hay una suite de testing E2E en playwright/ (Node + @playwright/test) que abre
  formularios reales vía Playwright, logueando contra la instancia local del
  developer. La config de host/credenciales por instancia vive en
  playwright/local/<Instancia>.json (no versionada, ver docs/testing/playwright-config.md).
  Los specs viven en playwright/specs/<nombre-formulario>.spec.js.

rules:
  tasks:
    - "Terminar siempre con una sección 'Testing automatizado (Playwright)' (en vez de solo 'Verificación manual') que liste qué archivo de playwright/specs/ crear o actualizar, y qué casos cubre."

operations:
  apply:
    guidance:
      - "Antes de marcar como terminada la sección de testing, correr SOLO el/los spec(s) del/los formulario(s) que tocó este change (no la suite completa — va a crecer a cientos, no escala correrla entera en cada change), usando el toolchain externo (ver playwright/README.md — nunca `npm install` dentro del repo) y confirmar que pasan."
  archive:
    guidance:
      - "Mencionar en el resumen de archivado si la corrida de Playwright pasó, y el nombre del/los spec(s) tocados."
```

**Importante**: nunca correr `npm install` dentro de `playwright/` en este repo — el
disco donde vive (`Z:\`) está montado por WinFsp y corrompe los paquetes instalados
ahí. El toolchain (Node + `@playwright/test` + Chromium) vive en un disco real,
instalado una sola vez por el instalador de ADA (ver
`docs/testing/instalador-playwright.md`); correr los tests es apuntar ese toolchain
externo a los specs del repo (comando exacto en `playwright/README.md`).

## Alcance recomendado para empezar

Arrancar con **smoke tests** (la página carga, título correcto, controles clave
visibles) en vez de flujos de negocio completos (los que escriben en BD). Aunque las
bases son de prueba y no hay riesgo de romper datos reales, separar "¿Playwright
funciona bien contra este formulario?" de "¿el flujo de negocio es correcto?" evita
que un test frágil de UI tape un bug real de negocio, o viceversa. Migrar a flujos
completos formulario por formulario, a medida que se necesite verificar algo que un
smoke test no cubre (ej. el caso de "Seleccionar todos" de
`fix-seleccionar-todos-traslado-anticipo-cl`).

## Alcance de la corrida: acotado al formulario, no la suite completa

La cantidad de specs va a crecer rápido (a cientos). Por eso la regla es: cada
change de OpenSpec corre **solo el spec del formulario que tocó**, nunca la suite
completa de `playwright/specs/`. Ver el comando exacto (acotado a un spec) en
`playwright/README.md`.

Correr todo junto queda pendiente para más adelante, cuando se armen **suites por
circuito de negocio** (compras, cobranza, facturación, etc.) que agrupen los specs
de los formularios de ese circuito — todavía no está definido cómo se van a agrupar
ni cuándo se corren. Hasta que eso exista, no hay ninguna corrida "completa" prevista
en el flujo de OpenSpec.

## Convención de nombres de specs

`playwright/specs/<nombre-formulario-sin-prefijo>.spec.js`, ej.
`ver_movimientos_fondos.spec.js` para `100841265-ver_movimientos_fondos`. Un spec
por formulario, con un test por caso relevante dentro.
