# Configuración local para abrir un formulario con Playwright

## El problema: host y credenciales no son fijos

- El **host:puerto** depende de cómo esté montada la instancia en la máquina del
  developer (`DESARROLLO`, o cualquier otra carpeta hermana de `Forms/` a nivel de
  una instancia). Un mismo developer puede tener más de una instancia montada, cada
  una con su propio host:puerto.
- El **usuario/clave** dependen del formulario a probar: algunas funcionalidades
  están habilitadas solo para ciertos usuarios. Todas las bases usadas para esto son
  de prueba, así que no hay problema en tener credenciales reales (aunque
  descartables) en un archivo local.

## Convención: `playwright/local/<Instancia>.json`

Un archivo por instancia, nombrado igual que la carpeta-instancia (ej.
`DESARROLLO.json` para la instancia `DESARROLLO/`). **No vive dentro de la
carpeta-instancia** (esa carpeta es virtual, administrada por ADA — nada propio que
se guarde ahí persiste). Vive en `playwright/local/`, que sí es una carpeta real del
repo y está gitignoreada.

Schema:
```json
{
  "baseUrl": "http://localhost:7000",
  "credenciales": {
    "default": { "usuario": "apelaez", "clave": "1" },
    "porFormulario": {
      "100841265-ver_movimientos_fondos": { "usuario": "apelaez", "clave": "1" }
    }
  }
}
```

- `baseUrl`: host:puerto de esa instancia (lo sabe el developer, es quien la montó).
- `credenciales.default`: usuario que se usa si el formulario no tiene un override
  puntual.
- `credenciales.porFormulario`: override por formulario (clave = nombre de carpeta
  del formulario en `Forms/`, con el prefijo numérico incluido), para cuando el
  formulario requiere un usuario con permisos específicos. Un override puede incluir
  también su propio `baseUrl` (ej. `{ "usuario": "...", "clave": "...", "baseUrl":
  "http://host:puerto" }`) para el caso de un portal de cliente servido en un
  host/puerto distinto al de la instancia admin (ej. Portal de Tickets cliente vs.
  interno) -- si no lo trae, se usa el `baseUrl` de nivel instancia como siempre.

## Cómo se usa

`playwright/helpers/login.js` (función `abrirFormulario`) lee este archivo, resuelve
credenciales (override por formulario si existe, si no el default), hace login
contra `<baseUrl>/account/login`, y navega a `<baseUrl>/abm/<nombre-sin-prefijo-numerico>`.
Los specs no necesitan saber nada de esto — solo llaman a
`abrirFormulario({ page, instancia, formulario })`.

## Si tenés más de una instancia

Un archivo por instancia. Ej. si además tenés `DEV-LOCAL/` montada, agregás
`playwright/local/DEV-LOCAL.json` con su propio `baseUrl`, y en el spec
correspondiente pasás `instancia: 'DEV-LOCAL'`.
