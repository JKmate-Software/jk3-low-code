## Context

`FILTRAR_CLICK` (`JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/eventos/1002011707-100203817-FILTRAR_CLICK.js`,
líneas 96-122) recorre `resultados` y por cada fila llama a `WebserviceJKMT.Ejecutar("getPDFXMLCompProv",
{PCOD_COMPROBANTE_PROVEEDOR: ...}, ..., false)` — síncrono — para construir los botones `VER_PDF`/
`VER_XML`. `getPDFXMLCompProv` ejecuta `PROC_GET_PDF_XML_COMP_PROV`, que solo hace
`SELECT CP.PDF, CP.XML FROM COMPROBANTES_PROVEEDORES CP WHERE COD_COMPROBANTE_PROVEEDOR = :x`. Esas
mismas columnas de esa misma tabla ya están al alcance de `PROC_GET_COMP_PROVEEDORES_FIL` (SP detrás
de `getComprobanteProveedorXFiltrado`), que ya arma `FROM COMPROBANTES_PROVEEDORES CP` como base de
su SQL dinámico. Ver proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- Reducir la carga de `GRILLA_COMP_PROV` a una sola llamada de red (`getComprobanteProveedorXFiltrado`),
  sin importar cuántas filas devuelva.
- Preservar el comportamiento visual actual: mismos botones, mismas condiciones de aparición.

**Non-Goals:**
- No se toca `verArchivoPDF`/`verArchivoXML` ni el flujo de descarga/apertura del archivo puntual.
- No se agrega paginación ni virtualización de la grilla — fuera de alcance de este change.
- No se declara la dependencia faltante `getPDFXMLCompProv` en `dependencias/dependencias.json` (uso
  preexistente, no introducido por este change).

## Decisions

**Agregar `TIENE_PDF`/`TIENE_XML` como flags calculados en la SP principal, en vez de crear un
webservice batch nuevo (`getPDFXMLCompProvMasivo(lista_ids)`).**
- Motivo: la SP principal (`PROC_GET_COMP_PROVEEDORES_FIL`) ya escanea `COMPROBANTES_PROVEEDORES CP`
  fila por fila — agregar dos columnas calculadas (`CASE WHEN CP.PDF/XML IS NOT NULL THEN 1 ELSE 0
  END`) al mismo `SELECT` dinámico no agrega ningún costo de acceso a datos nuevo, solo dos columnas
  de salida.
- Alternativa descartada: un webservice batch que reciba una lista de `COD_COMPROBANTE_PROVEEDOR` y
  devuelva flags para todos. Funcionaría (1 llamada en vez de N), pero sigue siendo una segunda
  consulta de red evitable, y obliga a armar/parsear una lista de IDs en JS. Se prefiere no introducir
  ese round-trip cuando el dato ya está a un `CASE WHEN` de distancia en la consulta existente.

**Devolver flags (`SMALLINT` 0/1), no el valor real de `PDF`/`XML`.**
- Motivo: durante la carga de la grilla solo se necesita saber si el botón debe aparecer, no el
  contenido/ruta del archivo — eso se resuelve recién al click, con `verArchivoPDF`/`verArchivoXML`.
  Devolver `XML` completo (columna `BLOB SUB_TYPE TEXT`) para cada fila de la grilla sería traer datos
  innecesarios en la respuesta principal.

## Risks / Trade-offs

- **[Riesgo] `ALTER PROCEDURE` sobre un objeto de base compartido** → Mitigado: `JKMT_DONDE_SE_USA`
  confirma que `PROC_GET_COMP_PROVEEDORES_FIL` solo lo consume este mismo formulario/evento; el cambio
  es aditivo (agrega columnas de salida al final de `RETURNS`, no quita ni renombra nada existente).
  Riesgo BAJO según la clasificación de `jkmate-propose`.
- **[Riesgo] El script de `ALTER PROCEDURE` no se ejecuta solo** → Por regla del repo
  (`CLAUDE.md` - Seguridad de datos), el script queda en
  `db-scripts/ver_comprobantes_proveedores/pendientes/` esperando confirmación explícita del
  desarrollador antes de aplicarse contra la base.

## Migration Plan

1. Escribir el script `ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL` (agrega `TIENE_PDF`,
   `TIENE_XML` a `RETURNS` y al `SELECT`/`INTO` dinámico) en
   `db-scripts/ver_comprobantes_proveedores/pendientes/<fecha>-agregar-tiene-pdf-xml-comp-proveedores.sql`.
2. Esperar confirmación explícita del desarrollador y aplicar el script (o que el desarrollador lo
   aplique manualmente) contra la base de la instancia correspondiente; mover el archivo a
   `db-scripts/ver_comprobantes_proveedores/aplicados/` con prefijo de fecha una vez confirmado.
3. Editar `eventos/1002011707-100203817-FILTRAR_CLICK.js` para eliminar el loop de
   `getPDFXMLCompProv` y usar `resultados[i].TIENE_PDF`/`TIENE_XML` directo.
4. `compilar_y_previsualizar` y verificar visualmente que los botones `VER_PDF`/`VER_XML` siguen
   apareciendo igual que antes en una grilla con filas mixtas (con/sin PDF, con/sin XML).

Rollback: si algo falla, revertir el `.js` (git) y dejar el `ALTER PROCEDURE` sin aplicar o revertido
— las columnas nuevas son aditivas, no rompen al webservice si quedan sin usar del lado del cliente.
