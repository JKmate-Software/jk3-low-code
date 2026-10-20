# Configuración local de entornos para Playwright

## El problema: host y credenciales no son fijos

- El **host:puerto** depende de cómo esté montada la instancia en la máquina del
  developer. Un mismo developer puede tener más de una montada, cada una con su
  propio host:puerto, y el equipo trabaja contra bases heterogéneas (DESARROLLO,
  HONDURAS, LOCAL/Chile, PLENITUD/Colombia, entornos de testing).
- El **usuario/clave** dependen del entorno, y a veces del formulario: algunas
  funcionalidades están habilitadas solo para ciertos usuarios. Todas las bases
  usadas para esto son de prueba, así que no hay problema en tener credenciales
  reales (aunque descartables) en un archivo local.

## Convención: un archivo por entorno en `playwright/local/`

Un archivo `playwright/local/<Entorno>.json` por cada entorno contra el que esa
máquina puede correr los tests. `playwright/local/` es una carpeta real del repo y
está gitignoreada: cada developer mantiene la suya.

**El nombre del archivo es el nombre del entorno y del project de Playwright.**
`DESARROLLO.json` se corre con `--project=DESARROLLO`.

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

- `baseUrl` (obligatorio): host:puerto de ese entorno.
- `credenciales.default` (obligatorio): usuario con el que se abre la sesión del
  entorno y el que usa el ritual smoke genérico.
- `credenciales.porFormulario` (opcional): override por formulario, para cuando el
  formulario requiere un usuario con permisos específicos. Clave = nombre de carpeta
  del formulario, con el prefijo numérico incluido.
- `credenciales.porEscenario` (opcional): override por formulario **y** escenario,
  para un spec puntual que necesita más de un usuario. Clave = `"<formulario>:<escenario>"`.
  Si el spec pasa `escenario` y no existe la entrada, `abrirFormulario` tira error
  explícito en vez de caer silenciosamente al usuario default.

Si falta `baseUrl` o `credenciales.default`, la corrida termina con un mensaje que
dice qué archivo y qué campo, no con un error opaco de Playwright. Lo mismo si
`playwright/local/` está vacía o no existe.

## Un project por entorno

`playwright/playwright.config.js` lee `playwright/local/*.json` al cargar y emite un
**project de Playwright por archivo**. Consecuencias:

```
npm test                              # corre contra TODOS los entornos configurados
npm test -- --project=HONDURAS        # corre solo contra HONDURAS
```

El reporte identifica el entorno de cada resultado con el prefijo `[<Entorno>]`.

**Sumar un entorno es agregar un archivo**, sin tocar nada versionado del repo. Los
specs nunca nombran un entorno: `abrirFormulario({ page, formulario })` resuelve
`baseUrl` y credenciales desde el project activo.

## Cómo interpretar cada resultado

Al final de cada corrida se imprime un resumen que separa las tres causas que antes
eran indistinguibles:

```
─── Resumen por causa ───
  Pasados: 12
  Fallas reales: 1
    ✗ [DESARROLLO] smoke › 1111210224-ConsultaCaja abre y sus controles responden
  Omitidos por formulario no disponible: 3
    - [HONDURAS] smoke › 100385004-formulario_servicio_sepelios ... — formulario no disponible: ...
  Entornos inalcanzables: 1
    - LOCAL — entorno inalcanzable: http://... no respondió en 5000 ms (fetch failed)
```

| Resultado | Qué significa | Qué hacer |
|---|---|---|
| **Falla real** | El formulario abrió y algo no responde: un error de JavaScript, una respuesta HTTP 5xx, una grilla sin columnas, un control que no cambia de estado. | Investigar el formulario. |
| **Omitido por formulario no disponible** | El formulario está en el manifiesto pero no existe en la base de ese entorno: JK3 respondió "No existe el ABM solicitado". | Nada: el manifiesto es una lista de candidatos generada desde UNA base. |
| **Omitido por entorno inalcanzable** | El `baseUrl` de ese entorno no respondió al chequeo previo. Se informa una vez, no una vez por test. | Problema de infraestructura, no del código. |

Códigos de salida de `npm test`:

| Código | Significado |
|---|---|
| `0` | Todo pasó. |
| `1` | Hubo fallas de aserción. |
| `78` | No hubo fallas de aserción, pero al menos un entorno quedó inalcanzable. |

## Nota sobre permisos

En JK3 el permiso de un usuario sobre un proceso gobierna el **menú**, no la ruta:
navegar directo a `/abm/<formulario>` abre el formulario igual aunque el usuario no
tenga `ACCESO` sobre ese proceso (verificado contra DESARROLLO con un usuario no
administrador). Por eso no existe un resultado "omitido por falta de permiso": no
hay señal que detectar. Los overrides de `porFormulario`/`porEscenario` siguen
sirviendo para probar un formulario *como* un usuario puntual, no para saltearlo.

## Archivos de estado de la corrida

`playwright/.runtime/` (gitignorada) guarda el estado del chequeo previo de entornos,
las sesiones cacheadas por (entorno, usuario) y el reporte JSON de la última corrida.
Se regenera en cada `npm test`; borrarla es seguro.
