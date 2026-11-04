# Design

## Context

Ver proposal.md (Why). Estado actual relevante:

- **Eventos del formulario.** `BTNCONSULTAR_CLICK` arma los parámetros de `getCompProvPendientes`
  leyendo IDs inexistentes. Los eventos `change` de los checks y `FORM_ONLOAD` sí usan los IDs
  reales. `PROC_GET_COMP_PROV_PENDIENTES` filtra bien cuando recibe los valores, porque cada filtro
  es `(campo = :param OR :param IS NULL)`.
- **Grilla.** `GRILLA_LISTADO_COMPROBANTES_PROV` es una SELGRID (20) con `MULTISELECCION = 0` y
  sin clave primaria. Hoy `BTNVERDETALLE_CLICK` y `CONTROL_FORM_100842789_CLICK` cruzan
  `seleccionado()` con `_idx`.
- **Cierre actual.** `PROC_CERRAR_COMPROBANTE_PROV` cierra un solo comprobante y siempre devuelve
  `RESULTADO = 1`. El cierre consiste en poner la cabecera en `Cerrado` y, en cada renglón con
  pendiente, `CANTIDAD_CERRO = pendiente` y `CANTIDAD_RECHAZADO += pendiente`.
  `CANTIDAD_PENDIENTE` es una columna calculada, de modo que después del cierre queda en 0.
- **Carga de claves.** `PROC_LLENAR_TABLA_TEMP_FILTRO(CLAVES)` ya existe y tiene webservice con
  el mismo nombre.
  - Recibe las claves separadas por `|`, las inserta en `TABLA_TEMPORAL_FILTRO (CLAVE_UNICA,
    FILTRO)` con `GROUP BY` y devuelve `FILTRO` (desde `GEN_TABLA_FILTRO`).
  - Corta el texto a 32000 caracteres.
  - `TABLA_TEMPORAL_FILTRO` es una tabla física compartida por cerca de 392 SPs.

## Goals / Non-Goals

**Goals:**
- Cerrar N comprobantes con dos llamadas fijas (cargar las claves y cerrar), sin loop de webservices.
- No tocar los SPs existentes, para no generar riesgo a otros consumidores.

**Non-Goals:**
- Corregir el `RESULTADO = 1` incondicional de `PROC_CERRAR_COMPROBANTE_PROV`. Queda sin uso en
  este formulario, pero no se modifica.

## Decisions

1. **Cargar las claves con `PROC_LLENAR_TABLA_TEMP_FILTRO` y cerrar con un SP nuevo que recibe el
   `FILTRO`.** Es la alternativa que pidió el desarrollador y reutiliza un patrón muy difundido en
   la base.
   - Descartado: un loop JS sobre `cerrarComprobanteProv`. La convención prohíbe invocar en loop,
     se hacen N viajes al servidor y puede quedar un cierre parcial.
   - Descartado: un SP con su propio parseo de BLOB. Duplica lo que ya resuelve
     `PROC_LLENAR_TABLA_TEMP_FILTRO`.
   - Descartado: el patrón `SEMI_`. Aplica cuando hay un staging de varios pasos que se edita; acá
     es una sola pasada.
2. **`PROC_CERRAR_COMP_PROV_FILTRO` replica la lógica de cierre en vez de invocar
   `PROC_CERRAR_COMPROBANTE_PROV`.**
   - Así se puede revalidar el estado (`Abierto`, no anulado, con pendiente) y contar
     cerrados/omitidos, cosa que el SP actual no informa.
   - El `UPDATE` de los renglones es set-based por comprobante. `CANTIDAD_PENDIENTE` se evalúa con
     el valor previo al cambio.
   - Contrato `RESULTADO`/`MENSAJE_ERROR` más `CANT_CERRADOS`/`CANT_OMITIDOS`, sin `WHEN ... DO` ni
     transacción autónoma.
   - Un error inesperado deshace todo el lote (undo automático del savepoint), así que no quedan
     cierres a medias.
   - Script en `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_CERRAR_COMP_PROV_FILTRO.sql`.
3. **Comprobantes omitidos sin error.** Si algunos ya no son cerrables, el SP cierra los demás y
   devuelve `RESULTADO = 1` con `CANT_OMITIDOS > 0`. El formulario informa las dos cantidades.
   Rechazar todo el lote por uno solo ya cerrado por otro usuario sería más molesto y no aporta
   seguridad.
4. **Tope de 4000 filas en JS.** Las claves llegan hasta 6 dígitos más `|`, unos 7 caracteres cada
   una, así que 4000 claves ocupan cerca de 28000 caracteres, por debajo del corte de 32000. Sin
   tope, un código podría quedar truncado y cerrar otro comprobante. Se valida antes de llamar,
   con `BSAlert`.
5. **Columna `COD_COMPROBANTE_PROVEEDOR`, oculta y como clave primaria**, creada con
   `agregar_columna_grilla`. `MULTISELECCION = 1` se declara en la estructura con
   `modificar_control` y además se activa con `FuncionesGrillas.modoMultiseleccion(true, ...)` en
   `FORM_ONLOAD`: la compilación no emite `data-multiseleccion` en el HTML y, sin ese atributo,
   `cFuncionesGrillas.js` trabaja con selección simple (verificado en la vista previa).
   - Con clave primaria, `seleccionado()` devuelve los códigos pelados: en multiselección un array,
     y `""` sin selección. Verificado en la vista previa (`CLAVES: "74896|74898|..."`).
   - Ver detalle ubica la fila con `buscarFila(id, "COD_COMPROBANTE_PROVEEDOR", cod)` en vez de
     `_idx`.
6. **La consulta pasa a una función `consultarComprobantes()` en `FORM_SCRIPTS`.**
   `BTNCONSULTAR_CLICK` solo la llama, y el cierre la reutiliza para recargar la grilla con los
   filtros vigentes. Si no hay resultados, primero se limpia la grilla; si no se hiciera, después
   de cerrar todo seguirían a la vista las filas ya cerradas.
7. **Errores visibles.** Todos los callbacks de error y los casos de `RESULTADO != 1` usan
   `BSAlert`, según la convención JS. Los `console.log` actuales se reemplazan.
8. **Webservice nuevo con el mismo nombre del SP** (`PROC_CERRAR_COMP_PROV_FILTRO`), creado con
   `crear_webservice_desde_procedure`. Los parámetros (`P_FILTRO`, `P_COD_USUARIO`) se verifican
   contra los registrados antes de usarlos en el JS.

9. **`#tipoComprobante` pasa a SELECT AJAX con `modificar_control`** (`COD_TIPO_CONTROL: 17` y
   `DATASET: select * from PROC_GET_TIPOS_COMP_CIERRE_PROV`, con clave y descripción
   `TIPO_COMPROBANTE`). Así se conservan el ID 100842778, la posición y las referencias
   `#tipoComprobante` del JS. Si la tool no deja cambiar el tipo, se elimina el control y se crea
   de nuevo con `crear_control` usando el mismo `ID`, dentro de `CONTROL_FORM_100842776`.
   - El valor sigue siendo el nombre del tipo, porque `PROC_GET_COMP_PROV_PENDIENTES` filtra por
     `TC.TIPO_COMPROBANTE`. El JS lo lee con `.val()`.
   - Descartado `PROC_GET_TIPOS_COMPROBANTES`: devuelve una fila por empresa e incluye Factura.
     Ningún otro `PROC_GET_TIPO*` devuelve los nombres sin repetir.
   - `PROC_GET_TIPOS_COMP_CIERRE_PROV` no lleva el contrato `RESULTADO`/`MENSAJE_ERROR`, porque es
     un listado para un `DATASET` y no tiene casos de error. Script en
     `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_GET_TIPOS_COMP_CIERRE_PROV.sql`.

10. **Montos con `jk_Numero` en las dos grillas** (GRID-02), con `modificar_columna_grilla`.
    - `GRILLA_LISTADO_COMPROBANTES_PROV`: Neto, IVA y Total (órdenes 6, 7 y 8) pasan de INPUT INT
      (24) a INPUT TEXT (1), porque CTRL-03 reserva el 24 para códigos y cantidades enteras.
    - `GRILLA_INFERIOR`: Precio Unitario e Importe (órdenes 4 y 5) ya son INPUT TEXT; solo suman
      la clase.
    - Cantidad y Cant. Pendiente quedan sin clase: son cantidades, no montos.
    - Nunca `jk_Moneda` en grilla (GRID-02) ni formateo por JS (EVT-01): el JS sigue cargando los
      valores sin formato.

## Risks / Trade-offs

- [Riesgo] No está confirmado que `.prop("disabled")` (en `FORM_ONLOAD` y
  `CHECKTIPOCOMPROBANTE_CHANGE`) deshabilite el widget de un SELECT AJAX. -> Se verifica en la
  vista previa. Si no funciona, se usa la API de `JKSelectInstances["tipoComprobante"]` (por
  ejemplo `clean` para limpiar la selección al destildar).
- [Riesgo] Literales con tilde en el SP ('Nota de crédito'). -> Se verifica tras aplicarlo que la
  lista no traiga esos dos tipos; si los trae, se revisa el charset con el que se aplicó.

- [Riesgo] Puede quedar basura en `TABLA_TEMPORAL_FILTRO` si falla la segunda llamada, porque la
  primera ya insertó las claves. -> El SP borra su `FILTRO` en todos los caminos con `RESULTADO`.
  Un residuo por error de red no afecta a otros procesos (cada uno usa su propio `FILTRO`) y lo
  barre la limpieza general existente.
- [Riesgo] La validación es entre dos llamadas: otro usuario puede cerrar un comprobante en el
  medio. -> El SP revalida y lo cuenta como omitido.
- [Trade-off] La lógica de cierre queda duplicada en dos SPs. -> Se acepta para no tocar el SP
  existente. El encabezado del SP nuevo referencia al original.

## Migration Plan

1. Aplicar el script en DESARROLLO con `jkmate-apply`, que pide confirmación.
2. Crear y linkear los webservices.
3. Cambios de estructura, compilar y editar eventos.

Rollback: `DROP PROCEDURE PROC_CERRAR_COMP_PROV_FILTRO`, quitar el link del webservice y restaurar
los eventos anteriores, que quedan versionados en el VFS (`COD_MODIFICACION`).
