## 1. Eventos (JS)

- [ ] 1.1 `eventos/111741628-FORM_SCRIPTS.js`: agregar una función (p.ej. `ocultarColumnaVencimiento()`) que
  oculte en el DataTable de `grillaSaldos` la columna cuyo header tiene `data-campo` `VENCIMIENTO`
  (`visible(false)`), sin depender del índice de `th` (design.md, Decisión 2). Escribir el archivo completo,
  conservar `generateAsExcel` tal cual y releerlo en frío contra el original.
- [ ] 1.2 `eventos/111741628-FORM_ONLOAD.js`: después de `FuncionesGrillas.ocultarSeleccion("grillaSaldos")`,
  `if (!existePrecompilador("PRJ_PLENITUD")) { ocultarColumnaVencimiento(); }`. Archivo completo, releer en frío
  (deben seguir `activarBuscador` y la inicialización de fechas).
- [ ] 1.3 `eventos/111741628-1117411095-BTNEXPORTAR_CLICK.js`: si `!existePrecompilador("PRJ_PLENITUD")`, sumar
  `'VENCIMIENTO'` a `keysToRemove` antes del `map` (design.md, Decisión 3). Archivo completo, releer en frío.
  `BTNCONSULTAR_CLICK` sin cambios.
- [ ] 1.4 `compilar_y_previsualizar` hasta `exitoso: true`; con lectura fresca, buscar `ocultarColumnaVencimiento` y
  `PRJ_PLENITUD` en `form.html` y confirmar que los tres eventos quedaron con el código nuevo.

## 2. Testing automatizado (Playwright)

- [ ] 2.1 Extender `playwright/specs/saldos_favor_clientes.spec.js` (formulario `111741628-saldos_favor_clientes`,
  instancia DESARROLLO, que tiene `PRJ_PLENITUD` real):
  - Los tests actuales de VENCIMIENTO (Excel y grilla) quedan como caso **con** `PRJ_PLENITUD`, sin cambios.
  - Caso nuevo **sin** `PRJ_PLENITUD` (simulado con `addInitScript` sobre `_PRECOMPILADORES`, patrón
    `forzarPrecompiladores` de `funerariaDatosGenerales.spec.js`), rango 18/10/2024-23/10/2024: el Excel no tiene
    `VENCIMIENTO`, sí `ESTADO_CLIENTE`, 4 filas; `grillaSaldos` no muestra "Vencimiento" y conserva "Documento".
- [ ] 2.2 Correr solo ese spec con el toolchain externo (`playwright/README.md`, sin `npm install` en el repo):
  `npm test -- -g "saldos_favor_clientes"` (con `--workers=1` si el entorno está cargado). Confirmar que pasan
  todos los casos.

## 3. Verificación manual

- [ ] 3.1 Una vez publicado en Plenitud testing (`PRJ_PLENITUD` activo), consultar y exportar un rango con saldos y
  confirmar que "Vencimiento" sigue apareciendo en `grillaSaldos` y en el Excel. Requiere confirmación del
  desarrollador con captura o descripción explícita.
