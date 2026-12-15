# Tasks

## 1. Función Externa ANALIZAR_ARCHIVO_CARTOLA

- [x] 1.1 Leer el DDL de `PROC_VAL_FORMATO_CARTOLA` (`extract_ddl` de `jk3-DESARROLLO`) y el lector de
  `openspec/changes/dreg-importar-cartola-excel/funcion-externa/LEER_EXCEL_CARTOLA.cs`; anotar en
  `design.md` solo lo que cambie una decisión. Verificar con `leer_funcion_externa` si
  `LEER_EXCEL_CARTOLA` ya está creada en DESARROLLO.
- [x] 1.2 Escribir `funcion-externa/ANALIZAR_ARCHIVO_CARTOLA.cs` en este change (D1-D3: tipo por
  contenido, lector de Excel anidado, separador, encabezado, tipos, destinos, avisos) y probarlo como
  prototipo fuera del servidor con archivos de muestra: los de `db-scripts/ImportarCartola/datos-prueba/`
  (Libro Banco Continental `.xls`, Sudameris `.xls`), un CSV de dos columnas `DEBE`/`HABER`, uno con
  importe con signo y uno con columna D/C. Verificar que cada caso devuelve las columnas esperadas del
  spec.
- [x] 1.3 Crear la función con `crear_funcion_externa` y el código completo del `.cs`; releer con
  `leer_funcion_externa` y comparar contra el archivo (código completo, sin faltantes). Pedir al
  desarrollador que reinicie el webservice de DESARROLLO.
- [x] 1.4 Probar `WebserviceJKMT.FuncionExterna("ANALIZAR_ARCHIVO_CARTOLA", {CONTENIDO, NOMBRE_ARCHIVO})`
  con los casos de 1.2 y con un PDF (debe devolver `RESULTADO = 0` con mensaje claro). No marcar hasta
  verlo funcionar en el servidor.

## 2. Pantalla de Formatos Cartolas Bancos

- [x] 2.1 Revisar `docs/convenciones/preferencias-formularios.md` y confirmar con `listar_tipos_control`
  y `skills/esquema-eventos.json` el tipo de control de archivo y su evento (el mismo que usa
  `abm/ImportarCartola`). Verificar que el evento figura en `relaciones_controles` del tipo elegido.
- [x] 2.2 Crear con `crear_control` (formId 100841252) el control de archivo (`archivoMuestraFormato`) y el HTMLBOX de vista previa (`previaArchivoFormato`; el
  botón "Aplicar al formato" va dentro de su HTML y el análisis corre al elegir el archivo), con `RESPONSIVE` Bootstrap y ubicados arriba de la grilla;
  verificar los IDs en `form.json` tras compilar.
- [x] 2.3 Reescribir `eventos/100841252-FORM_SCRIPTS.js` completo con las funciones nuevas
  (`analizarArchivoCartola`, `mostrarVistaPreviaFormato`, `aplicarPropuestaFormato`), conservando
  `valorCombo`, `valorCelda`, `tipoDatoDeCampo`, `validarFormatoCartola` y el resto sin tocar; releer
  en frío contra el original (diff: solo líneas agregadas) y buscar `fetch`/`$.ajax`/`alert(` (no debe
  haber).
- [x] 2.4 Crear con `crear_evento_control` el evento del botón (y del control de archivo, si hace
  falta leerlo en base64) que llame a `analizarArchivoCartola`; verificar el nombre del `.js` generado
  en `eventos/`.
- [x] 2.5 Actualizar con `modificar_control` el texto de `ayudaFormatoCartola` (paso "subí un archivo
  de muestra y revisá la propuesta"); verificar que el resto del HTML queda igual.
- [x] 2.6 `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío `form.json`/`form.html`: IDs
  nuevos, tag renderizado correcto y eventos asociados.

## 3. Pruebas

- [x] 3.1 En DESARROLLO, con el archivo `.xls` de Libro Banco Continental: subir, analizar y aplicar con
  la grilla vacía; revisar la vista previa y los avisos, guardar con un banco y un nombre de prueba
  (debe pasar `PROC_VAL_FORMATO_CARTOLA`). Pedir confirmación del desarrollador con captura.
- [x] 3.2 Probar un CSV con `;`, uno con `,` y comillas, uno con importe con signo y uno con columna D/C;
  aplicar con la grilla ya cargada y comprobar el pedido de confirmación (y que cancelar no cambia nada).
- [ ] 3.3 Usar un formato generado en `abm/ImportarCartola` con vista previa: líneas y totales deben
  coincidir con el archivo. Limpiar los formatos de prueba creados.
- [ ] 3.4 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`;
  correr `npm test -- -g "formatos_cartolas_bancos"` y confirmar que el smoke genérico sigue en verde
  con los controles nuevos (sin spec nuevo).

## Workflow follow-up

- Enviar `ANALIZAR_ARCHIVO_CARTOLA` al VCS central (`enviar_funcion_externa_vcs`) cuando el
  desarrollador lo decida.
- Archivar el change con `jkmate-archive`.
