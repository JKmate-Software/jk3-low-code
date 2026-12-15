# Tests E2E (Playwright)

## `npm install` sí, pero nunca vía `Z:\...`

`Z:\` es un disco montado por WinFsp (la misma tecnología de VFS que usa ADA para
proyectar `DESARROLLO/`) que proyecta en vivo la carpeta real de este repo en disco
(la misma que ves como `D:\...\Jk3OpenSpec` o equivalente en tu checkout). Confirmado
de forma reproducible: instalar paquetes npm *a través de* `Z:\...` corrompe los
archivos instalados (quedan rellenos con bytes NUL hasta el borde de página, y
`require()` falla con `Invalid package config`) — es un bug de la capa de escritura
de WinFsp, no del backing store real.

La solución es instalar con la carpeta real del repo como directorio de trabajo
(nunca `cd Z:\...` antes de instalar):

```
npm install
npx playwright install chromium
```

Como `Z:\` es solo una proyección de esos mismos archivos, el `node_modules` que
quedó instalado en disco real aparece automáticamente también del lado de `Z:\` —
no hace falta instalar nada aparte ni mantener un toolchain compartido en otra
carpeta de la máquina.

## Cómo correr los tests

Desde la raíz del repo — indistintamente `Z:\` o la ruta real en disco:

```
npm test -- specs/ver_movimientos_fondos.spec.js
```

`npm test` dispara `run-tests.js`, que llama a `node` con el `cli.js` de
`@playwright/test` instalado en `node_modules/` local. No pasa por el shim
`.bin/playwright.cmd` porque ese shim, invocado desde PowerShell/npm en Windows,
hace que Playwright cargue dos instancias distintas de `@playwright/test` y tire
"did not expect test() to be called here".

Alternativa manual (sin `npm`), equivalente a lo que hace `run-tests.js`. El path del
spec tiene que ser relativo (Playwright lo matchea como regex contra el path del
archivo; un path absoluto con backslashes no matchea y tira "No tests found"):

```
cd Z:\playwright
node Z:\node_modules\@playwright\test\cli.js test --config=Z:\playwright\playwright.config.js specs/ver_movimientos_fondos.spec.js
```

**Correr siempre acotado al spec del formulario que se está tocando** (como en el
ejemplo de arriba) — no el comando sin argumentos, que corre todo `specs/`. La
cantidad de specs va a crecer a cientos con el tiempo; correr la suite completa en
cada change no escala. Más adelante se van a armar suites por circuito de negocio
(compras, cobranza, facturación, etc.) para las corridas más amplias — hasta que eso
exista, la unidad de trabajo es "el spec del formulario", no "toda la carpeta".

## Config local antes de correr

Cada instancia (`DESARROLLO/`, etc.) necesita su archivo
`playwright/local/<Instancia>.json` con `baseUrl` y credenciales — ver
`docs/testing/playwright-config.md`.
