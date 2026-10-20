# Tests E2E (Playwright)

## Qué responde esta suite — y qué no

La suite automatizada responde **una sola pregunta**:

> ¿El formulario abre y sus controles responden?

Es decir: el formulario abre sin error, cada combo se despliega, cada check cambia
de estado, cada campo de fecha y de texto acepta un valor, cada grilla renderiza sus
columnas, no hay errores de JavaScript en la consola y ninguna respuesta HTTP es 5xx.

**Nunca responde "¿el circuito de negocio funciona?".** Un verde acá **no es un aval
funcional**: el ritual no valida cálculos, ni totales, ni reglas de negocio, ni que
lo que se guarda sea correcto. Eso sigue siendo verificación manual. El change que
armó esta suite cambió deliberadamente profundidad por amplitud y portabilidad
(cientos de formularios × N entornos) — si alguien lee un verde como "el formulario
está bien", está leyendo algo que la suite no dijo.

Por la misma razón ninguna aserción mira datos: un combo sin opciones no falla, una
grilla vacía no falla. Así el mismo test da el mismo resultado en DESARROLLO
(Argentina) y en una base de Chile con datos completamente distintos.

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

## Config local antes de correr

Cada entorno necesita su archivo `playwright/local/<Entorno>.json` con `baseUrl` y
credenciales — ver [`docs/testing/playwright-config.md`](../docs/testing/playwright-config.md).
El nombre del archivo es el nombre del project de Playwright.

## Cómo correr los tests

**La unidad de trabajo es el formulario, no el archivo de spec.** Al tocar un
formulario, correr solo sus tests con el filtro por título:

```
npm test -- -g "ver_movimientos_fondos"
```

Eso alcanza tanto al test que genera el ritual smoke desde el manifiesto como a un
spec puntual de ese formulario, si lo tiene. Combinable con el entorno:

```
npm test -- -g "ver_movimientos_fondos" --project=DESARROLLO
```

Sin `-g` corre la suite completa (cientos de formularios × N entornos): queda para
los entornos de testing, no para cada change.

Sin `--project` corre contra todos los entornos que esa máquina tenga configurados.

`npm test` dispara `run-tests.js`, que llama a `node` con el `cli.js` de
`@playwright/test` instalado en `node_modules/` local. No pasa por el shim
`.bin/playwright.cmd` porque ese shim, invocado desde PowerShell/npm en Windows,
hace que Playwright cargue dos instancias distintas de `@playwright/test` y tire
"did not expect test() to be called here".

`run-tests.js` también traduce el resultado a un código de salida propio: `0` todo
bien, `1` fallas de aserción, `78` sin fallas pero con algún entorno inalcanzable.

## Cuándo escribir un spec puntual

El ritual genérico (`specs/_smoke.spec.js`) ya cubre todos los formularios del
manifiesto: **no hace falta escribir un spec para que un formulario se pruebe**.

Un spec puntual se justifica solo cuando el formulario necesita **un paso previo que
el ritual genérico no puede inferir**: abrir una solapa que recién ahí renderiza sus
controles, atravesar un modal propio, un frame embebido al que no se llega desde la
vista por defecto.

Ese spec usa los mismos helpers y corre bajo los mismos projects — el único agregado
es el callback `pasoPrevio`:

```js
const { smokeFormulario, describir } = require('../helpers/smoke');

test('1111111486-clientes — solapa Datos adicionales responde', async ({ page }) => {
  const conteos = await smokeFormulario({
    page,
    formulario: '1111111486-clientes',
    pasoPrevio: async (pagina) => {
      await pagina.locator('#TAB_tpDatosAdicionales').click();
    },
  });
  test.info().annotations.push({ type: 'controles', description: describir(conteos) });
});
```

Ver `specs/frame_domicilios.spec.js` y `specs/frame_medios_cobros.spec.js`.

Si el spec puntual **reemplaza** al genérico para ese formulario, marcalo con
`excluirDelRitualGenerico: true` en el manifiesto. Si lo **complementa** (el genérico
cubre la vista por defecto y el puntual otra), declarás el archivo en `specPuntual`
para que la doble ejecución quede explícita. `validar-manifiesto.js` verifica que una
de las dos cosas esté declarada.

## Regenerar el manifiesto de formularios

`playwright/formularios.json` es la lista versionada de formularios a smoke-testear.
Se genera desde el catálogo de procesos de **una** base, así que es una lista de
*candidatos*: qué formulario está realmente disponible en cada entorno se resuelve en
tiempo de corrida (un formulario que no existe en esa base queda omitido con motivo).

La generación es una consulta de **solo lectura** vía MCP — no hay driver de base en
el repo, a propósito: agregar uno obligaría a cada dev a tener credenciales de base
de sus N entornos.

**1.** Ejecutar contra el entorno elegido, con la tool `query_database` del MCP
`jk3-<Instancia>` (o `db_ejecutar_query` del asistente):

```sql
SELECT
  COD_PROCESO_SISTEMA || '|' || TRIM(SUBSTRING(PROCESO FROM 5)) || '|' || TRIM(NOMBRE) || '|' ||
  TRIM(
    CASE WHEN MODULO_CENTRAL=1            THEN 'CENTRAL '            ELSE '' END ||
    CASE WHEN MODULO_COMPRAS=1            THEN 'COMPRAS '            ELSE '' END ||
    CASE WHEN MODULO_CONTABILIDAD=1       THEN 'CONTABILIDAD '       ELSE '' END ||
    CASE WHEN MODULO_FONDOS=1             THEN 'FONDOS '             ELSE '' END ||
    CASE WHEN MODULO_LEGAJOS=1            THEN 'LEGAJOS '            ELSE '' END ||
    CASE WHEN MODULO_PARQUE=1             THEN 'PARQUE '             ELSE '' END ||
    CASE WHEN MODULO_PERSONAL=1           THEN 'PERSONAL '           ELSE '' END ||
    CASE WHEN MODULO_STOCK=1              THEN 'STOCK '              ELSE '' END ||
    CASE WHEN MODULO_VENTAS=1             THEN 'VENTAS '             ELSE '' END ||
    CASE WHEN MODULO_VISITAS=1            THEN 'VISITAS '            ELSE '' END ||
    CASE WHEN MODULO_FUNERARIA=1          THEN 'FUNERARIA '          ELSE '' END ||
    CASE WHEN MODULO_SERVICIOS_SOCIALES=1 THEN 'SERVICIOS_SOCIALES ' ELSE '' END ||
    CASE WHEN MODULO_ESTADISTICA=1        THEN 'ESTADISTICA '        ELSE '' END
  ) AS FILA
FROM PROC_GET_PROCESOS_SISTEMAS_WEB
WHERE PROCESO STARTING WITH 'abm/'
ORDER BY COD_PROCESO_SISTEMA
```

`PROCESO` es lo que arma la URL: `abm/<identificador>`. El `SUBSTRING(... FROM 5)` le
saca el prefijo `abm/`. Las filas que no empiezan con `abm/` son WebForms legacy
(`WForm*.aspx`), que esta suite no cubre.

**2.** Volcar las filas (una por línea) a un archivo y normalizarlas:

```
node playwright/scripts/generar-manifiesto.js --entorno DESARROLLO < filas.txt
```

El script ordena por `proceso` y conserva las decisiones marcadas a mano
(`excluirDelRitualGenerico`, `motivoExclusion`, `specPuntual`), así que **el diff
contra el manifiesto anterior es revisable** antes de commitear: lo que aparece en el
diff son formularios nuevos, renombrados o dados de baja en el catálogo. Informa
además cuántas filas descartó y por qué.

**3.** Verificar la consistencia con los specs puntuales:

```
node playwright/scripts/validar-manifiesto.js
```

Revisá el diff antes de commitear: el catálogo es la fuente, pero que la lista sea la
correcta es criterio humano.

### Formularios excluidos del ritual genérico

De los 1921 formularios del catálogo de DESARROLLO hay **197 marcados con
`excluirDelRitualGenerico`**, por estos criterios (revisados y confirmados con el
desarrollador al generar el manifiesto por primera vez):

| Motivo | Cuántos | Criterio |
|---|---|---|
| `marcado NO USAR en el catálogo` | 77 | El nombre o el proceso dice "NO USAR" / "No_Usar". |
| `formulario de prueba` | 119 | El nombre o el proceso contiene "prueba" o "test". |
| `nombre autogenerado (hash), ...` | 1 | El proceso es un hash hexadecimal, no un formulario de negocio. |

Quedan **1724 formularios** en el ritual genérico. El script de regeneración conserva
estas marcas, así que no hay que rehacerlas: un formulario nuevo entra sin excluir y,
si corresponde, se lo marca a mano una sola vez.
