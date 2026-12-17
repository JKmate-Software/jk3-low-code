## 1. Preparación

- [x] 1.1 Confirmar que `abm/ordenescompra` (1002011537) está tomado en esta instancia
  (`JK3-ADA/Forms/1002011537-ordenescompra/` montado; si no, ofrecer `jkmate-form-checkout`) y leer su
  `AGENTS.md`. Verificar con Grep que `obtenerLargosNroComprobante` y `completarCerosNroComprobante` siguen
  en `eventos/1002011537-FORM_SCRIPTS.js` con la condición `/^\d+$/`.

## 2. Completado alfanumérico en Plenitud

- [x] 2.1 En `eventos/1002011537-FORM_SCRIPTS.js`, `obtenerLargosNroComprobante()`: agregar `admiteLetras`
  al objeto devuelto (`existePrecompilador("PRJ_PLENITUD")` en la salida temprana de orden de compra /
  nota de pedido / sin modalidad; `true` en la rama `PRJ_PLENITUD`; `false` en las demás), según
  design.md, decisión 1. Verificar releyendo en frío que las seis ramas y la salida temprana devuelven la
  bandera.
- [x] 2.2 En `completarCerosNroComprobante()`: completar si el valor no está vacío, no supera el largo y
  (`admiteLetras` o `/^\d+$/`); comentar la condición anterior con fecha, sin firma, y actualizar el
  comentario de cabecera de la función. Verificar releyendo en frío.
- [x] 2.3 Escribir el archivo completo y compararlo en frío contra el original (cantidad de líneas y
  funciones intactas fuera de las dos funciones tocadas), según "Escritura sobre el VFS" de `CLAUDE.md`.

## 3. Compilación y verificación

- [x] 3.1 `compilar_y_previsualizar` (1002011537) con `exitoso: true`. Como `form.html` no trae el JS de
  eventos, verificar en `PROCESOS_SISTEMAS_EVENTOS` (versión vigente del SCRIPTS, `SELECT` por
  `firebird-desarrollo`) que contiene `admiteLetras` y la condición nueva.
  (2026-12-17: compilación OK; vigente 174010, largo 189748, con `admiteLetras: true` y la condición nueva;
  sigue el código del ticket 75203. Comparación en frío contra la copia previa: solo cambian las dos
  funciones; 290 funciones antes y después.)

## 4. Testing

- [x] 4.1 **Testing automatizado (Playwright)**: `ordenescompra` ya está en `playwright/formularios.json`;
  correr `npm test -- -g "ordenescompra"` (smoke genérico, sin spec nuevo) y confirmar verde.
  (2026-12-17, `--project=DESARROLLO`: 1 passed.)
- [x] 4.2 **Testing con Claude in Chrome** en DESARROLLO: abrir el formulario con
  `MODALIDAD=FACTURACIONPROVEEDORES`, forzar `PRJ_PLENITUD` desde la consola y verificar los escenarios de
  la spec: `FEVE221` → `0FEVE221`, `FE247` → `000FE247`, `221` → `00000221`, `FEVE12345` sin cambios, caja
  vacía sin cambios, `P` en la letra sin cambios. Repetir `FE295` → `000FE295` sin modalidad (orden de
  compra). Sin forzar Plenitud (base de DESARROLLO) y forzando `PRJ_HONDURAS`, `FE221` queda igual. Dejar
  captura o descripción de lo visto.
  (2026-12-17: sin Claude in Chrome en la sesión. Se probó la lógica aislada con Node: las dos funciones
  extraídas del `FORM_SCRIPTS.js` compilado, con jQuery y precompiladores simulados. Los 20 casos dan OK,
  incluidos todos los de esta task, Plenitud+Paraguay, Paraguay, Santa Rosa y Ecuador. Contra la versión
  anterior fallan los 6 casos con letras de Plenitud, que es el error del ticket. Falta la prueba en el
  navegador, que puede cubrir 4.3 en la web de test de Plenitud.)
  (2026-12-17: la prueba en navegador la hizo el desarrollador en la web de test de Plenitud, ver 4.3.)
- [x] 4.3 **Verificación manual** en Plenitud (después de la sección 5, a cargo del desarrollador, sin
  grabar): en "Factura proveedor" de test y de producción, proveedor FRACTAL DESIGN (12323), `FEVE221` +
  Tab → `0FEVE221`; `221` + Tab → `00000221`. Confirmar con captura o descripción.
  (2026-12-17, test: el desarrollador sincronizó `PLENITUD_TEST` (SCRIPTS 45691, largo 189748, con
  `admiteLetras: true`, verificado por `firebird-clientes`) y confirmó que funciona. Producción: sincronizada
  y probada por el desarrollador el mismo día, funciona bien.)

## 5. Publicación y seguimiento

- [x] 5.1 Antes de enviar, revisar el estado de `amo-ticket-75203-cai-honduras-factura-proveedor` (mismo
  `FORM_SCRIPTS.js`, pendiente su prueba 3.2) y confirmar con el desarrollador que se puede publicar junto.
  Enviar el formulario con `jkmate-form-checkout` (ok del desarrollador) y verificar con
  `buscar_formulario_vcs("ordenescompra")` que quedó liberado.
  (2026-12-17: el código del 75203 ya estaba en la central y en plenitud-test, versión 45688; el
  desarrollador dio el ok. Enviado sin dependencias y liberado en central y local; la búsqueda lo muestra
  `SOLICITUD APROBADA` sin `TOMADO_POR` y la carpeta ya no está en `JK3-ADA/Forms/`.)
- [x] 5.2 **Descartada (2026-12-17, decisión del desarrollador; no se hizo la revisión).** Revisión post-despliegue (solo lectura): en producción de Plenitud, listar facturas de proveedor
  cargadas desde el despliegue de la versión del 02/12 con número alfanumérico de menos de 8 caracteres
  (`COMPROBANTES_PROVEEDORES`, `FECHA_HORA_CARGA >= '2026-12-01'`, consulta en
  `docs/explorations/T-75774-numeracion-factura-proveedor-validacion.md`), por SQL si hay acceso o desde la
  web. Dejar el resultado en esa exploración; si hay casos, avisar al desarrollador para coordinar la
  corrección con el cliente (fuera de este change).
