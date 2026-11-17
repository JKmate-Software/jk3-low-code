## Context

- `abm/ConsultaMostradorServiciosSociales` (form 1000010134) carga un contrato con
  `BuscaDatos(parametros)` en `eventos/1000010134-FORM_SCRIPTS.js`. Esa función fija `SOLO_ACTIVO`
  según `chkActivo` y abre el browser `CONSULTA_CO_TITULAR_FILTRO_JK3`, que luego llama a
  `llenarcampos(fila)`.
- `CONSULTA_CO_TITULAR_FILTRO_JK3` (8 parámetros) no busca por códigos y no devuelve `CODIGO`.
  También lo usa `abm/ficha_visaciones` (resultado de `JKMT_DONDE_SE_USA` en la exploración).
  Agregarle un parámetro sería un cambio de riesgo ALTO.
- La búsqueda por Solicitud (`TXTCOD_CONFIG_CLICKBUSCAR`) ya resuelve un contrato puntual con
  `BuscaDatos({COD_CONFIGURACION_ING})`. Ese es el punto de entrada que se reutiliza.
- Datos en Plenitud México (`plenitud-mexico`, 51.424 contratos):
  - `CODIGO_EXTERNO_2` es único.
  - `CODIGO` repite 700 valores (hasta 4 veces) y tiene relleno: `0` ×2.904, `NA` ×1.427, `N/A` ×290,
    `S/N`, `0000` y 4.080 vacíos.
  - Ambos campos tienen índice en México. En DESARROLLO solo `CODIGO_EXTERNO_2` tiene índice.
- `codigoExterno` (tipo 6, STATIC de solo lectura) hoy recibe `fila.CODIGO`, que llega `undefined`
  porque el browser no devuelve esa columna.

## Goals / Non-Goals

**Goals:**
- Que la búsqueda use los índices de `CODIGO` y `CODIGO_EXTERNO_2`, también en bases grandes
  (Plenitud Colombia tiene 655.087 contratos).
- Reutilizar el flujo de carga existente (`BuscaDatos` → `llenarcampos` → `CargarParametros`) sin
  duplicarlo.

**Non-Goals:**
- Buscar por prefijo o con coincidencias parciales.
- Modificar `CONSULTA_CO_TITULAR_FILTRO_JK3` o su browser.
- Limpiar o normalizar los valores de relleno en los datos.
- Corregir las `FECHA_BAJA = 1900-01-01` (412 contratos en México): siguen el mismo criterio de
  "activo" que el resto de los buscadores.

## Decisions

1. **SP de búsqueda nuevo y aislado (`PROC_LIST_CONFIG_X_COD_EXTERNO`).**
   - Se descartó agregarle `ENTRADA_CODIGO_EXTERNO` a `CONSULTA_CO_TITULAR_FILTRO_JK3` (riesgo ALTO
     para `ficha_visaciones` y lógica ya extensa).
   - El SP nuevo solo resuelve qué contratos coinciden. La carga posterior sigue por
     `COD_CONFIGURACION_ING`, que ya existe.
2. **Comparación con `=` sobre la columna, sin `TRIM`.**
   - En Firebird los espacios finales no cuentan al comparar `VARCHAR`. Se verificó en DESARROLLO:
     `'MX00068   ' = 'MX00068'` da verdadero.
   - Así el `OR` entre las dos columnas usa los dos índices.
   - En la exploración, `TRIM(campo) = :v` tardó más de 2 minutos en México.
   - Al valor ingresado se le aplica `TRIM` dentro del SP.
3. **Validación del relleno y mensajes en el SP (BD-01).**
   - El SP devuelve el contrato `RESULTADO`/`MENSAJE_ERROR`.
   - Con un valor de relleno o sin coincidencias, devuelve una sola fila con `RESULTADO = 0`. El JS
     solo muestra `MENSAJE_ERROR` con `BSAlert`.
   - Se rechaza cualquier valor compuesto solo por ceros (`TRIM(LEADING '0' ...) = ''`), no solo los
     ceros listados, porque son el mismo tipo de relleno.
4. **Webservice primero, browser solo si hay varios resultados.**
   - `buscarPorCodigoExterno()` (en `FORM_SCRIPTS`) llama al webservice
     `PROC_LIST_CONFIG_X_COD_EXTERNO` con `P_CODIGO` y `P_SOLO_ACTIVO`.
   - Con una fila válida, llama a `BuscaDatos({COD_CONFIGURACION_ING})`.
   - Con varias, abre `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` con los mismos parámetros y, al elegir
     una fila, llama a `BuscaDatos`.
   - Así se evita mostrar la ventana de selección cuando el código es único, que es el caso normal
     con `CODIGO_EXTERNO_2`.
   - `BuscaDatos` puede abrir igual su propio browser, porque con `COD_CONFIGURACION_ING` lista
     titular, adherentes y configuraciones relacionadas. Es el mismo comportamiento que la búsqueda
     por Solicitud y no se cambia.
5. **SP aparte para los códigos de la ficha (`PROC_GET_CODIGOS_EXT_CONFIG`).**
   - `llenarcampos` se ejecuta desde todos los buscadores y la fila del browser no trae los códigos.
   - Se descartó agregar `CODIGO_EXTERNO_2` como salida de `CONS_CERTIFICADO_CLIENTE_EXT`. Sería de
     riesgo BAJO, pero toca un objeto compartido. Un SP chico y aislado mantiene el change sin
     modificar objetos existentes.
   - Corrige además el `fila.CODIGO` indefinido.
6. **Índice sobre `CODIGO` condicional.**
   - Se crea con un `EXECUTE BLOCK` que primero verifica si ya existe un índice con `CODIGO` como
     primer segmento.
   - Así el script es idempotente y no falla al migrarlo a bases que ya lo tienen (México).
7. **Controles.**
   - Se reutiliza `SEARCH_COD_EXT` (tipo 34): título "Código / Cód. Externo 2", `col-md-3`.
   - La fila queda `col-md-4` + `col-md-3` + `col-md-2`.
   - `codigoExterno2` se crea como tipo 6 igual a `codigoExterno`, y los dos van en `col-md-6`.
   - `mover_control` deja el control **antes** del indicado, así que se mueve antes de
     `txtFechaRenovado`.
8. **Textos por cliente (pedido de Plenitud México).**
   - La estructura conserva las etiquetas genéricas ("Código / Cód. Externo 2", "Código Externo",
     "Código Externo 2").
   - Con `existePrecompilador("PRJ_MEXICO")`, `FORM_SCRIPTS` las reemplaza por "Código ISSSTE /
     Contrato Planes", "Código ISSSTE" y "Contrato Planes", junto al bloque que ya cambia RUC por RFC.
     Selector: `$("#<id>").closest(".form-group").find("label").first()`, porque en el buscador
     (tipo 34) el `label` es hermano del `.input-group`, no padre directo del `input`.
   - El browser `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` lleva títulos globales "Contrato Planes"
     (`CODIGO_EXTERNO_2`) y "Código ISSSTE" (`CODIGO`): sus títulos no se cambian por cliente desde el
     JS, y el desarrollador decidió que el dato es propio de México.

## Risks / Trade-offs

- **[Riesgo]** Si `EXECUTE STATEMENT` dentro del `EXECUTE BLOCK` del índice es rechazado por el filtro
  `validateSql` de `firebird-desarrollo` → el script no se reescribe. Lo corre el desarrollador a mano
  en DESARROLLO, según `db-scripts/README.md`.
- **[Riesgo]** Distinción entre mayúsculas y minúsculas: `mx00068` no encuentra `MX00068`. En los
  datos de México los códigos están en mayúsculas → se acepta así por ser búsqueda exacta. Si el
  cliente lo pide, se puede pasar a `UPPER` con índice por expresión en otro change.
- **[Trade-off]** El usuario puede ver dos ventanas seguidas: la selección por código y después el
  browser de titular/adherentes de `BuscaDatos`. Es aceptado por consistencia con la búsqueda por
  Solicitud.
- **[Riesgo]** El límite de 100 filas podría ocultar contratos, pero el máximo real de repeticiones es
  4 → no hay mitigación necesaria.

## Migration Plan

- Aplicar los 3 scripts de `db-scripts/ConsultaMostradorServiciosSociales/pendientes/` en DESARROLLO
  (`jkmate-apply`, con confirmación). Después, dar de alta los webservices y el browser, que dependen
  de que los SPs existan.
- Pase a clientes: por el repositorio central de migraciones (ClienteFlutterMigraciones), fuera de
  este change.
- Rollback:
  - `DROP PROCEDURE` de los dos SPs y `DROP INDEX` solo si lo creó este script (inversos en el
    encabezado de cada script).
  - Restaurar el evento `SEARCH_COD_EXT_CLICKBUSCAR` anterior y la última línea de `llenarcampos`
    (`$("#codigoExterno").val(fila.CODIGO);`). El evento anterior era:
    `parametros = {}; parametros.ENTRADA_CODIGO_EXTERNO = $("#SEARCH_COD_EXT").val(); BuscaDatos(parametros);`
  - Quitar el bloque `PRJ_MEXICO` de textos de `FORM_SCRIPTS`.
