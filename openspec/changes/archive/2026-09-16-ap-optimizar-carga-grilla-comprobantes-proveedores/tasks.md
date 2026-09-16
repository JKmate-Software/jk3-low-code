## 1. Base de datos

- [x] 1.1 Redactar el script `ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL` que agrega
      `TIENE_PDF SMALLINT` y `TIENE_XML SMALLINT` a `RETURNS`, calculados con
      `CASE WHEN CP.PDF IS NOT NULL THEN 1 ELSE 0 END` / `CASE WHEN CP.XML IS NOT NULL THEN 1 ELSE 0 END`
      dentro del mismo `SELECT` dinámico existente (agregar las columnas al `ssql` y al `INTO`).
      Escribir el script en
      `db-scripts/ver_comprobantes_proveedores/pendientes/<AAAAMMDD>-agregar-tiene-pdf-xml-comp-proveedores.sql`
      — **no ejecutarlo directo contra la base**.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
      aplicarlo. Una vez confirmado y aplicado (por el agente vía `query_database` si está
      habilitado, o manualmente por el desarrollador), mover el archivo a
      `db-scripts/ver_comprobantes_proveedores/aplicados/` con el prefijo de fecha ya usado en el
      nombre.

## 2. Evento del formulario

- [x] 2.1 Editar `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/eventos/1002011707-100203817-FILTRAR_CLICK.js`
      directamente (evento ya existente): eliminar el bloque `WebserviceJKMT.Ejecutar("getPDFXMLCompProv", ...)`
      dentro del `for (let i in resultados)` (líneas ~99-114) y construir `resultados[i].VER_PDF` /
      `resultados[i].VER_XML` evaluando `resultados[i].TIENE_PDF === 1` / `resultados[i].TIENE_XML === 1`
      en su lugar, manteniendo el mismo HTML de botón (`id`, `onclick="verArchivoPDF(...)"` /
      `onclick="verArchivoXML(...)"`) que ya arma el código actual.
- [x] 2.2 Confirmar que `verArchivoPDF`/`verArchivoXML` (en `eventos/1002011707-FORM_SCRIPTS.js`) no
      requieren ningún cambio — siguen llamando a `getPDFXMLCompProv` bajo demanda, una fila a la vez.

## 3. Compilación y verificación

- [x] 3.1 Llamar a la tool MCP `compilar_y_previsualizar` para el formulario 1002011707 y esperar
      `exitoso: true` (no hay cambios de controles/columnas en este change, pero el evento editado
      requiere igual una recompilación para que la vista previa refleje el `.js` nuevo).
- [x] 3.2 Releer en frío `eventos/1002011707-100203817-FILTRAR_CLICK.js` para confirmar que el loop
      de `getPDFXMLCompProv` ya no está presente.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar o crear
      `playwright/specs/ver_comprobantes_proveedores.spec.js` cubriendo: (a) filtrar y obtener una
      grilla con filas que tengan PDF/XML disponibles y verificar que los botones `VER_PDF`/`VER_XML`
      aparecen; (b) filtrar y obtener filas sin PDF/XML y verificar que no aparecen; (c) click en
      "Ver PDF"/"Ver XML" de una fila ya cargada sigue abriendo el archivo correcto.
- [x] 4.2 Verificación manual: con una grilla de más de 50 comprobantes filtrados, confirmar con el
      desarrollador (captura o descripción explícita) que el tiempo de carga percibido bajó
      notoriamente respecto al comportamiento actual, y que no quedó ningún llamado a
      `getPDFXMLCompProv` disparándose durante el filtrado (verificable en la pestaña de red del
      navegador).
