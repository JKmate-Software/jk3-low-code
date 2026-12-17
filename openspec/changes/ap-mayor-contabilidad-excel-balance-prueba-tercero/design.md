# Design

## Context

Ver `proposal.md` para la motivación. Estado actual, leído en inspección el 2026-12-16 (copia en curso de RGOMEZ):

- `BTNEXPORTAR_CLICK` (100842740) solo llama a `generateAsExcel()`, en `FORM_SCRIPTS.js`.
- `generateAsExcel()` elige nombre y hoja por alias. Después, `control_contable_modulos` y `control_contable` usan
  `WebapiJKMT.exportar` con `#spinner`; el resto, incluido este alias, cae en el `else` final: `getDatos()`
  (síncrono) + `XLSX`.
- `#spinner` (control 100842818, pantalla de cargando) ya existe y lo usan esas dos ramas y `consultarDatos()`.
- El servidor (`JK3_BS5/WSServidorJK_V3/Controllers/ExportController.cs`) vuelve a ejecutar el webservice con los
  parámetros recibidos, ignora los `_xxx_` y exporta todas las columnas de salida del SP.
- `WebapiJKMT.exportar` no está en `docs/convenciones/`; el patrón sale de las specs
  `catalogos_articulos/exportacion-catalogo` y `consulta_afectacion_cuentas/afectacion-cuentas-contables`.

## Goals / Non-Goals

**Goals:** reusar el patrón de exportación y el spinner que el formulario ya tiene, tocando solo la rama de este
alias.

**Non-Goals:** unificar las ramas existentes de `generateAsExcel()`, migrar otros alias, corregir
`validarFiltros()`, modificar la librería `cWebapiJKMT.js`.

## Decisions

### D1 — Rama propia que llama a una función nueva
En `generateAsExcel()` se agrega, antes del `else` final, la rama `balance_prueba_tercero_contabilidad`, que llama a
`exportarBalancePruebaTercero()`. Se quita la asignación de `filename`/`sheet` de este alias solo si queda sin uso;
si no, se deja.

```js
function exportarBalancePruebaTercero() {
    if (!validarFiltros()) {
        return;
    }
    if (typeof WebapiJKMT.exportar !== "function") {
        BSAlert("La exportacion a Excel todavia no esta disponible en este servidor.");
        return;
    }

    let parametros = llenarParametros();
    let opciones = {
        "_nombreArchivo_": "bal_prueba_tercero_contab",
        "_ocultarCod_": "1"
    };

    $("#spinner").show();
    WebapiJKMT.exportar(llenarparametrosAdic().NOMBRE_METODO, parametros, opciones,
        function () {
            $("#spinner").hide();
        },
        function (error) {
            $("#spinner").hide();
            BSAlert("Ocurrio un error al generar el archivo: " + error);
        }
    );
}
```

*Alternativa descartada:* cambiar el `else` final para todos los alias. El pedido es puntual, y los otros listados
quitan muchas más columnas (`keysToRemove`), que el servidor no sabe ocultar.

### D2 — Parámetros con `llenarParametros()`
Ya arma exactamente los diez parámetros del webservice para este alias y omite los vacíos. Las ramas que ya usan
`exportar` duplican ese armado a mano; no se repite.

### D3 — Sin `_dividir_`
`CHECK_DIVIDIR_EXCEL_MESES` está oculto en este alias, pero el script lo deja **tildado** por defecto. Copiar la
rama de `control_contable` tal cual dividiría el balance por mes, con un saldo inicial y final por hoja en lugar de
los del período. No se lee ese check.

### D4 — `_ocultarCod_: "1"` y nombre sin extensión
- Hoy se quita `COD_CUENTA`. De las doce columnas del SP es la única que empieza con `COD_`, así que el servidor
  oculta solo esa (queda en el archivo, oculta).
- El servidor agrega `_<fecha y hora>.xlsx`. Las otras ramas pasan el nombre con `.xlsx` y el archivo sale con la
  extensión repetida; acá se pasa sin extensión.

### D5 — Siempre con `callbackError`, sin volver a `XLSX`
Sin `callbackError`, `exportar` llama a `armarExcel` sin `this.` y da `ReferenceError`. Tampoco se recurre al
Excel del navegador si el servidor no tiene la API: la spec pide informar la falta, igual que en
`catalogos_articulos`. Consecuencia aceptada por el desarrollador: en DESARROLLO no se descarga el archivo.

## Risks / Trade-offs

- [En DESARROLLO no se puede probar la descarga] → Se prueban ahí el aviso de no disponible y, con un
  `WebapiJKMT.exportar` simulado desde la consola, los parámetros y el spinner. La descarga real se verifica en
  producción.
- [Producción sin la carpeta `temp` configurada (pasó en Plenitud el 2026-10-21)] → El usuario ve el error del
  servidor en el `BSAlert`; se corrige en `FilesConfig.FolderAttachments`.
- [Si el servidor responde sin error pero sin `ruta`, `exportar` avisa con `BSAlert` y no llama a ningún callback,
  con lo que `#spinner` queda visible] → `ExportController` siempre devuelve `ruta` o un error, así que no se
  espera. Corregirlo es de la librería compartida.
- [Formulario tomado por otro desarrollador, con trabajo en curso] → No se edita hasta que lo envíe o libere; al
  tomarlo se relee `generateAsExcel()` antes de aplicar D1.

## Migration Plan

Se publica con el envío del formulario a la central. Para volver atrás, se restaura la versión anterior de
`FORM_SCRIPTS.js`. No hay cambios de BD.
