## 1. Dependencias

- [x] 1.1 Linkear el webservice `get_consultas_historia_clinica` (cod 111741884) al formulario `1000010148-teleconsulta` con `linkear_webservice_formulario`, previa confirmación del desarrollador; verificar que aparece en `dependencias/dependencias.json` junto a `getConsultasHC`

## 2. Evento SCRIPT

- [x] 2.1 En `eventos/1000010148-FORM_SCRIPTS.js`, modificar `obtenerconsultas(CODCLIENTE)`: con `existePrecompilador("PRJ_CAPS")` ejecutar `get_consultas_historia_clinica` con `{ COD_CLIENTE: CODCLIENTE, PCOD_PROFESIONAL: _cod_proveedor }` (sin `PCOD_ESPECIALIDAD` ni `PFECHA_DESDE`); si no, `getConsultasHC` con `{ COD_CLIENTE: CODCLIENTE }`. Una sola llamada a `WebserviceJKMT.Ejecutar` con los mismos callbacks y el render sin cambios. Comentario `// 2026-12-03 rg-caps-historia-clinica-por-profesional: ...`, sin firmas. Verificar con un diff contra el original que solo cambian esas líneas y el callback de error
- [x] 2.2 En el `callbackError` de `obtenerconsultas`, agregar `BSAlert` con el detalle del error (conservando el `console.log`); verificar en el mismo diff
- [x] 2.3 Releer en frío el `.js` completo y compararlo con el original (cantidad de funciones y líneas fuera de `obtenerconsultas` idénticas): la compilación sale OK aunque falte código

## 3. Compilación

- [x] 3.1 `compilar_y_previsualizar` del formulario hasta `exitoso: true`; luego confirmar que la función quedó como en 2.1 (el SCRIPT no se embebe en `form.html`/`form.json`: se verifica en `PROCESOS_SISTEMAS_EVENTOS`, última `COD_MODIFICACION` del SCRIPT contiene `wsHistorial`)

## 4. Testing

**Testing automatizado (Playwright)**: Teleconsulta (`codProcesoSistema` 1000010148) ya está en
`playwright/formularios.json`; el ritual smoke genérico lo cubre, sin spec nuevo. Correr
`npm test -- -g "teleconsulta"` contra DESARROLLO (el historial ahí falla porque los SPs no existen en
esa base: solo valida que el formulario carga y compila).

**Verificación manual** (en la base de CAPS, `testing-caps`, porque los SPs solo existen ahí; cada
ítem lo confirma el desarrollador, preferentemente con captura):

- [x] 4.1 Con un paciente que tenga consultas de dos médicos, abrir Teleconsulta logueado como uno: `#datosconsultas` muestra solo sus consultas. Elegir el caso con `SELECT C.COD_CLIENTE, COUNT(DISTINCT C.COD_PROVEEDOR) FROM CONSULTAS_MEDICAS C GROUP BY 1 HAVING COUNT(DISTINCT C.COD_PROVEEDOR) > 1` por `firebird-clientes` (`base: "testing-caps"`)
- [x] 4.2 Guardar la consulta: después de la recarga el historial sigue mostrando solo las del médico
- [x] 4.3 Paciente sin consultas del médico logueado: historial vacío, sin `BSAlert`
- [x] 4.4 En un cliente sin `PRJ_CAPS`, el historial muestra las consultas de todos los profesionales, igual que antes

## 5. Historias clínicas

- [x] 5.1 En `JK3-ADA/Forms/1000010192-historias_clinicas/eventos/1000010192-FORM_ONLOAD.js`, dentro del bloque `PRJ_CAPS` (línea 16), cambiar `moment().startOf('month')` por `moment().subtract(1, 'year')` en la inicialización de `#fecha_desde`, con comentario `// 2026-12-03 rg-caps-historia-clinica-por-profesional: ...`; verificar con un diff contra el original que solo cambia esa línea y el comentario
- [x] 5.2 `compilar_y_previsualizar` de 1000010192 hasta `exitoso: true`; verificar en `PROCESOS_SISTEMAS_EVENTOS` que la última versión del ONLOAD contiene `subtract(1, 'year')`
- [x] 5.3 Verificación manual en `testing-caps` (la confirma el desarrollador): al abrir Historias Clínicas, "Fecha desde" muestra hoy menos un año; Actualizar trae las consultas desde esa fecha (filtradas por profesional/especialidad si están elegidos)
