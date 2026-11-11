# Tasks

## 1. Preparación

- [x] 1.1 Tomar/montar `1002011707-ver_comprobantes_proveedores` en esta instancia (no está en `JK3-ADA/Forms/`), leer su `AGENTS.md` y confirmar que `eventos/1002011707-FORM_SCRIPTS.js` coincide con la versión vigente en BD (sin el código de este change). Verificación: el archivo existe y contiene `validarFiltros` y `tituloCamposPaises`.

## 2. Relleno con ceros y copia Desde → Hasta

- [x] 2.1 En `eventos/1002011707-FORM_SCRIPTS.js`, agregar `largosNroComprobante()` y `completarCajaNroComprobante(caja, largo, esLetra)` (design D1), escribiendo el archivo completo con Edit/Write (nunca append por shell). Verificación: relectura en frío contra el original; no falta ninguna función previa (`cargarGrillaTalonarios`, `cargarGrillaTiposComprobantes`, `validarFiltros`, `verArchivoPDF`, `verArchivoXML`, `tituloCamposPaises`).
- [x] 2.2 En el mismo archivo, registrar los manejadores `focus`/`blur` de `NRO_COMPROBANTE_EMPRESA_`/`PUNTO_`/`VALOR_` de `comprobante_desde` y `comprobante_hasta` (design D2), con la copia a "Hasta" por valor anterior (design D3). Verificación: relectura en frío del archivo completo.
- [x] 2.3 `compilar_y_previsualizar` y esperar `exitoso: true`; después, lectura fresca de `form.html` buscando `NRO_COMPROBANTE_VALOR_comprobante_desde` y los nombres de las funciones nuevas. Verificación: compila y el script nuevo figura en el HTML.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json` (`ver_comprobantes_proveedores`), lo cubre el smoke genérico; correr `npm test -- -g "ver_comprobantes_proveedores"` y verificar que pasa (sin errores de consola por el script nuevo).
  - Resultado 2026-11-04 (DESARROLLO): 1 falla, `pageerror: google is not defined`, originada en el motor (`api/cMapJKMT.js` usa `google.maps` sin el script de Google Maps cargado), no en el script nuevo. Aceptada por el desarrollador como ajena al change.
- [x] 3.2 Verificación manual en DESARROLLO (con confirmación del desarrollador, preferentemente con captura), escenarios del spec `ver_comprobantes_proveedores/filtro-nro-comprobante`: tildar Número, tipear `m`/`1`/`276` en Desde → Desde y Hasta quedan `M`/`0001`/`00000276` y Filtrar encuentra `M-0001-00000276`; cambiar el número de Desde a `300` → Hasta pasa a `00000300`; cargar Hasta a mano y cambiar Desde → Hasta no cambia; valor no numérico en punto/número → no se modifica.
  - Confirmada por el desarrollador 2026-11-05 con captura (DESARROLLO, formato 3/3/7): Desde y Hasta quedaron en `M` / `001` / `0000300`, con Hasta copiado desde Desde.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando la verificación esté confirmada.
