# Tasks

## 1. Preparación

- [x] 1.1 Tomar `abm/mayor_contabilidad` (100841194) con `jkmate-form-checkout`. Al 2026-12-16 está `BLOQUEADO` por
  `RGOMEZ-FUTURONUEVO-OFICJK` (desde el 2026-10-06): antes tiene que enviarlo o liberarlo, y después hay que
  solicitar la autorización. Verificar que existe `JK3-ADA/Forms/100841194-mayor_contabilidad/`.
- [x] 1.2 Leer su `AGENTS.md` y releer `generateAsExcel()` y `llenarParametros()` en
  `eventos/100841194-FORM_SCRIPTS.js`. Verificar que este alias sigue cayendo en el `else` final y que
  `LIST_BALANCE_PRUEBA_3RO_CONTAB` figura en `dependencias/dependencias.json`; si no figura, mostrar la tabla y
  pedir ok antes de `linkear_webservice_formulario`.

## 2. Exportación

- [x] 2.1 En `eventos/100841194-FORM_SCRIPTS.js`, escribiendo el código completo: agregar
  `exportarBalancePruebaTercero()` y la rama `balance_prueba_tercero_contabilidad` en `generateAsExcel()` (design
  D1 a D5). Verificar con una relectura en frío que el diff contra el original tiene solo esos dos cambios.
- [x] 2.2 `compilar_y_previsualizar(100841194)` con `exitoso: true`. Verificar en lectura fresca que `form.json` y
  `form.html` conservan `btnExportar` (100842740) y `spinner` (100842818), y que el `.js` releído tiene la función
  nueva.

## 3. Pruebas

- [x] 3.1 Testing automatizado (Playwright): `mayor_contabilidad` y `balance_prueba_tercero_contabilidad` ya están en
  `playwright/formularios.json` y los cubre el smoke genérico, sin spec nuevo. Correr
  `npm test -- -g "mayor_contabilidad"` y `npm test -- -g "balance_prueba_tercero_contabilidad"` y verificar que
  pasan.
- [x] 3.2 Testing con Claude in Chrome en DESARROLLO, sobre `abm/balance_prueba_tercero_contabilidad`. La descarga
  real no se puede probar ahí (falta la API). Verificar:
  - `btnExportar` muestra el `BSAlert` de no disponible, sin `#spinner` ni error en consola;
  - sin fechas, aparece el aviso de `validarFiltros()`;
  - con un `WebapiJKMT.exportar` simulado desde la consola: `#spinner` visible hasta el callback y oculto después,
    tanto en éxito como en error; parámetros según los filtros elegidos, sin claves vacías ni `_dividir_`.
- [x] 3.3 Regresión en DESARROLLO: exportar desde `abm/mayor_contabilidad` sin alias y verificar que descarga
  `libro_mayor.xlsx` como antes.
  - 2026-12-17, DESARROLLO, con `XLSX.writeFile` interceptado (sin descargar): sin alias arma `libro_mayor.xlsx` (sin
    filas en 01/2021) y `listado_balance_prueba_terceros` arma su archivo con datos. La descarga real la
    confirmó el desarrollador en Plenitud el 2026-12-17.

## Workflow follow-up

- Enviar el formulario a la central con `jkmate-form-checkout` (con ok). Hecho el 2026-12-17.
- Verificación manual en producción, a confirmar por el desarrollador (preferentemente con captura): en
  `abm/balance_prueba_tercero_contabilidad` se ve el spinner, se descarga el Excel con una única hoja `Datos` (más
  `Resumen`), `COD_CUENTA` oculta, y los totales coinciden con los de la exportación anterior para los mismos
  filtros.
  - 2026-12-17, Plenitud (producción): el desarrollador confirmó que se ve el spinner y que el Excel sale con la
    función nueva, con `COD_CUENTA` oculta, hoja `Datos` única y totales correctos.
