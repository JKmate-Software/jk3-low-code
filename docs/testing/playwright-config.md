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
    },
    "porEscenario": {
      "1111210224-ConsultaCaja:sinPermiso": { "usuario": "TESTER", "clave": "1" }
    }
  }
}
```

- `baseUrl`: host:puerto de esa instancia (lo sabe el developer, es quien la montó).
- `credenciales.default`: usuario que se usa si el formulario no tiene un override
  puntual.
- `credenciales.porFormulario`: override por formulario (clave = nombre de carpeta
  del formulario en `Forms/`, con el prefijo numérico incluido), para cuando el
  formulario requiere un usuario con permisos específicos.
- `credenciales.porEscenario`: override por formulario **y** escenario, para cuando
  un mismo formulario necesita más de un usuario con distinto nivel de permisos
  dentro de la misma suite (ej. un test que verifica el comportamiento con permiso y
  otro sin él). Clave = `"<formulario>:<escenario>"`. Si el spec pasa `escenario` y
  no existe la entrada correspondiente, `abrirFormulario` tira error explícito en vez
  de caer silenciosamente al usuario default.

## Cómo se usa

`playwright/helpers/login.js` (función `abrirFormulario`) lee este archivo, resuelve
credenciales (por escenario si se pasó `escenario` y existe esa entrada; si no,
override por formulario; si no, el default), hace login contra
`<baseUrl>/account/login`, y navega a `<baseUrl>/abm/<nombre-sin-prefijo-numerico>`.
Los specs no necesitan saber nada de esto más allá de pasar `escenario` cuando
necesitan un usuario puntual — solo llaman a
`abrirFormulario({ page, instancia, formulario, escenario? })`.

## Si tenés más de una instancia

Un archivo por instancia. Ej. si además tenés `DEV-LOCAL/` montada, agregás
`playwright/local/DEV-LOCAL.json` con su propio `baseUrl`, y en el spec
correspondiente pasás `instancia: 'DEV-LOCAL'`.
