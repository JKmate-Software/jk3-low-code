# Playwright en el instalador de ADA

## Por qué

Antes de correr los tests E2E de `playwright/` en cualquier repo de formularios JK3,
la máquina necesita Node.js y el browser Chromium ya descargado. El paquete
`@playwright/test` en sí **no** se instala a nivel máquina: cada repo trae su propio
`node_modules` local (ver `playwright/README.md`), instalado con `npm install` desde
la carpeta real del repo en disco — nunca desde `Z:\...` (el disco montado por
WinFsp, la misma tecnología de VFS que usa ADA para proyectar `DESARROLLO/`). Se
confirmó de forma reproducible que correr `npm install` *a través de* `Z:\...`
corrompe los archivos instalados (quedan con bytes NUL de relleno hasta el borde de
página, y `require()` falla); instalar directo contra la carpeta real (el backing
store del que `Z:\` es solo una proyección) no tiene ese problema, y el resultado
queda visible igual del lado de `Z:\`.

## Qué agregar al instalador (en este orden)

1. **Node.js**: verificar que exista `node` en el PATH, versión ≥ 18. Si no está,
   instalarlo (validado con Node v24.18.0, pero cualquier LTS ≥18 sirve).
2. **Browser Chromium**: en cualquier carpeta con un `node_modules` que tenga
   `@playwright/test` instalado (por ejemplo, después del `npm install` de un repo
   de formularios),
   ```
   npx playwright install chromium
   ```
   Solo Chromium (no `--with-deps` ni el resto de los browsers) — es el único que se
   usa hoy, y cada browser adicional son cientos de MB. Se descarga a la caché
   global del usuario (`%LOCALAPPDATA%\ms-playwright\`), así que alcanza con
   correrlo una vez por máquina — no depende de qué repo lo dispare.

El paquete `@playwright/test` en sí **no va en este instalador**: cada repo lo trae
en su propio `package.json` (versión pineada) y se instala con `npm install` como
parte del checkout/setup de ese repo puntual — ver `playwright/README.md`.

## Qué NO debe hacer el instalador

- No debe escribir nada dentro de las carpetas-instancia (`DESARROLLO/`, o cualquier
  otra que monte) — son una proyección virtual de ADA, cualquier archivo propio ahí
  se pierde.
- No debe correr `npm install` de ningún repo en nombre del developer, ni generar
  ni completar `playwright/local/<Instancia>.json` — esa config (host, usuario,
  clave) depende del checkout del repo de cada developer y del formulario a probar;
  la crea el developer a mano (ver `docs/testing/playwright-config.md`).

## Verificación de que quedó bien instalado

Desde cualquier repo con `playwright/` (ver estructura en
`docs/testing/openspec-integracion.md`), con la carpeta real del repo (no `Z:\...`)
como directorio de trabajo:
```
npm install
npx playwright install chromium
```
y después, desde `Z:\` (o la ruta real, es indistinto):
```
node Z:\node_modules\@playwright\test\cli.js test --config=Z:\playwright\playwright.config.js
```
(ajustar la ruta `Z:\...` al repo que corresponda). Invocar `cli.js` con
`node` directamente, no el shim `.bin\playwright.cmd` — ese shim, corrido desde
PowerShell/npm en Windows, hace que Playwright cargue dos instancias distintas de
`@playwright/test` y falle con "did not expect test() to be called here" (ver
`playwright/README.md`). Si el browser y Node están bien instalados, el único
motivo de falla debería ser no tener todavía `playwright/local/<Instancia>.json`
configurado — ver `playwright/README.md`.
