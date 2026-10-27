# Diagnóstico — `WebapiJKMT.exportar` en DESARROLLO

Change `amo-consulta-afectacion-cuentas-contables` · Tarea #D-6416 · V4 · 2026-10-26

Solo hubo lecturas: GET de archivos estáticos y de rutas de la API, consultas de solo lectura y comparación de
archivos. No se reemplazó ni modificó ningún archivo compartido, del runtime ni de la API.

## 1. Versión nueva

- **Archivo:** `C:\Jakemate\ADA_VFS\Resources\api\cWebapiJKMT.js`.
  - 10.969 bytes, fecha 31/07/2026, sha256 `4747266e330f63b3…`.
  - El ADA VFS lo proyecta idéntico en `JK3-ADA/Forms/<form>/api/cWebapiJKMT.js` de cada formulario (mismo
    hash en 111741714 y 111741713). Es una copia de referencia para trabajar con el VFS: el navegador no la
    usa.
- **Firma:** `exportar(nombre_metodo, parametros, options, callbackSuccess, callbackError)`.
  - `parametros`: los filtros del webservice. La función les agrega `_nombreMetodo_`; con `options`, también
    `_nombreArchivo_`, `_ocultarCod_`, `_dividir_`, `_nombreDesde_`, `_nombreHasta_` y `_mapTitulo_`.
  - Hace `WebapiJKMT.llamada({ destino: 'webservice', controlador: 'Export', metodo: 'GenerarExcel',
    tipo: 'POST', mime: 'application/x-www-form-urlencoded' })`, o sea, POST a
    `WebapiJKMT.webservice + '/Export/GenerarExcel'`.
  - Si el servidor responde `{ ruta }`, descarga `WebapiJKMT.webservice + '/' + ruta` con un `<a download>`. Si
    responde sin `ruta`, avisa con `BSAlert("El servidor no ha devuelto ninguna ruta…")`.
  - Si hay error y no se pasa `callbackError`, llama a `armarExcel(...)` sin `this.`/`WebapiJKMT.`, lo que da
    `ReferenceError`. **Es un bug de la librería.** Este formulario siempre pasa `callbackError`.
- **Dependencias en el cliente:** `WebapiJKMT.llamada` con destino `webservice`, la propiedad
  `WebapiJKMT.webservice` (la URL de la API, que inicializa el runtime), `BSAlert` y, solo para el fallback
  `armarExcel`, la librería `XLSX`, `ABMForm.COD_PROCESO_SISTEMA` y `_cod_desarrollador`.

## 2. Versión que carga el navegador en DESARROLLO

- El runtime web `http://telemedicina.jakemate.net:7950` (IIS 10, ASP.NET) incluye el script en su layout como
  `/js/cWebapiJKMT.js?nocache=5`.
  - Respuesta: 7.078 bytes, `Last-Modified: Thu, 04 Sep 2025 15:38:29 GMT`, `ETag "1dc1db1f6205326"`, sin
    `Cache-Control`.
  - Métodos: solo `llamada` y `capturarDebug`. No tiene `exportar`, `armarExcel` ni `llamadaAsinc`.
  - En el navegador, `typeof WebapiJKMT.exportar` da `'undefined'` (Playwright, 21/10 y 26/10).
- **Por qué sigue con la del 04/09/2025:** porque es el archivo físico publicado en ese sitio IIS. El ADA VFS no
  publica en el runtime: su `Resources/api` es una copia aparte. Nadie desplegó una versión con `exportar` en
  este servidor. El parámetro `nocache=5` lo fija el layout del runtime; si el archivo cambia sin cambiar ese
  número, algunos navegadores pueden seguir usando la copia en caché un tiempo, porque no hay `Cache-Control`.

## 3. Qué hace falta publicar

Hay que intervenir el runtime compartido y la API. Con el formulario no alcanza.

| Componente | Qué falta | Dónde |
|---|---|---|
| Runtime web (front) | Una versión de `cWebapiJKMT.js` con `exportar` | Sitio IIS de `:7950`, carpeta `/js` |
| Layout del runtime | Subir `nocache=5`, para que los navegadores tomen el archivo nuevo | Página o layout que incluye los scripts |
| API | El controlador `Export` con la acción `GenerarExcel` | Sitio IIS de `:7951/api` |
| Configuración de la API | `FilesConfig.FolderAttachments` con la carpeta `temp`, con permisos de escritura y servida para la descarga en `…/api/<ruta>` | `appsettings` de la API |

Sobre la API en DESARROLLO hay un indicio, no una prueba:
- `GET :7951/api/Export/GenerarExcel` devuelve **404**, igual que una ruta inventada (`/api/Export/NoExisteXYZ`).
- En el runtime web, un GET a una ruta POST que existe (`:7950/webservice/wsmetodo`) devuelve **405**.
- Eso sugiere que el controlador `Export` no está publicado en la API de DESARROLLO. Lo tiene que confirmar el
  responsable de la API, porque son aplicaciones distintas.

Antecedente: en Plenitud (21/10), `exportar` existía en el navegador y llegaba al servidor, pero fallaba con
"No se encontró la carpeta solicitada 'temp' en FilesConfig.FolderAttachments". Hacen falta las dos cosas: el
front publicado y la API configurada.

## 4. Dependencias de la exportación

- **Servidor:**
  - `POST api/Export/GenerarExcel`, que vuelve a ejecutar el webservice indicado en `_nombreMetodo_` con los
    filtros y devuelve `{ ruta }`;
  - la carpeta `temp` en `FilesConfig.FolderAttachments`;
  - que la ruta devuelta se pueda descargar bajo la URL de la API.

  En DESARROLLO no hay evidencia de ninguna de las tres.
- **Cliente:** nada más que la librería publicada. El formulario ya llama con `callbackError`, nombre de archivo
  y una copia de los filtros, y controla `typeof WebapiJKMT.exportar`.

## 5. Impacto de actualizar la librería

- **`cWebapiJKMT.js` del VFS no es solo "lo publicado + `exportar`".** También cambia `cLlamadaWebapiJKMT`, la
  clase por la que pasan todas las llamadas:
  - error de servidor con `codError` 666: antes mostraba un `alert`; ahora llama al callback de error;
  - falla HTTP (`.fail`): antes `alert(data.error)`, con `data` fuera de alcance; ahora `this.error(textStatus)`;
  - suma `llamadaAsinc` (Promise).
- **Alcance:** `cWebserviceJKMT.js` también usa `WebapiJKMT.llamada`, así que el cambio de errores afecta a todo
  formulario que llame webservices. En DESARROLLO hay 2.192 formularios con JS: 321 con
  `WebserviceJKMT.Ejecutar` literal y 38 con `WebapiJKMT.llamada` directo. Un error 666 que hoy muestra un
  `alert` pasaría a no mostrar nada si el formulario no pasa callback de error.
- **El `api/` del VFS no está alineado con lo publicado.** Difieren 11 de 14 archivos, y en algunos lo
  publicado es más nuevo que el VFS: `apiJKMT.js` y `cFuncionesGrillas.js` publicados son del 04/08/2026, y
  `cMapJKMT.js` publicado es más grande. Copiar un archivo del VFS al runtime mezclaría versiones.
- **Formularios que ganan la exportación al publicarse:** `abm/mayor_contabilidad` (100841194, usa `_dividir_`),
  `abm/consulta_saldos` (100841200), `abm/consulta_reasignaciones_saldos` (111741709),
  `abm/consulta_saldos_pasivos` (111741710) y este (111741714). Hoy su Excel no funciona en DESARROLLO.

## Solución recomendada

1. **No copiar `Resources/api/cWebapiJKMT.js` del VFS al runtime.** No es una fuente de despliegue, cambia el
   manejo de errores de toda la instancia y mezclaría versiones.
2. **Que el responsable del runtime publique la versión oficial de `cWebapiJKMT.js` con `exportar`.** Es la
   misma que ya corre en Plenitud; conviene comparar el archivo publicado allá. Tiene que confirmar si el cambio
   de manejo de errores (666 y `.fail`) es intencional y está probado, y subir `nocache` en el layout.
3. **Que el responsable de la API publique `ExportController`/`GenerarExcel` en `:7951` y configure
   `FilesConfig.FolderAttachments` (`temp`)** con permisos y descarga.
4. **Reportar el bug del fallback:** en `exportar`, `armarExcel(...)` debería ser `WebapiJKMT.armarExcel(...)`.
   No afecta a este formulario.
5. **En este formulario no hay nada que cambiar.** Después de publicar se corre la task 5.3. Lo mismo vale
   después en el servidor de Inmobiliaria de Cortés.

*Alternativa de menor impacto, solo si el dueño de la librería la aprueba:* publicar en DESARROLLO una versión
que agregue `exportar`/`armarExcel` (con el bug corregido) sobre la librería actual, sin tocar
`cLlamadaWebapiJKMT`. Evita cambiar el manejo de errores de toda la instancia, pero crea una variante de la
librería compartida: lo decide su responsable, no este change.
