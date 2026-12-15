## 1. Base de datos (Firebird)

- [x] 1.1 Redactar el `ALTER PROCEDURE PROC_CONTRATOS_CLIENTES_PAR` agregando el output `FECHA_FALLECIMIENTO DATE` (derivado de `CLI.FECHA_FALLECIMIENTO`) en el `RETURNS` y en los 4 bloques `SELECT ... INTO ...` (búsqueda por parcela sin fila en `CONTRATOS_PARCELAS`, búsqueda por parcela con fila en `CONTRATOS_PARCELAS`, búsqueda por cliente, búsqueda por propuesta) — **no ejecutar directo**: escribir el script SQL completo en `db-scripts/consultageneralcliente/pendientes/agregar-fecha-fallecimiento-contratos-clientes-par.sql`.
- [x] 1.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de aplicarlo contra la base. Recién con esa confirmación, ejecutarlo (vía `query_database` si el agente puede) y mover el archivo a `db-scripts/consultageneralcliente/aplicados/<AAAAMMDD>-agregar-fecha-fallecimiento-contratos-clientes-par.sql`. Si el agente no puede ejecutarlo, pedirle al desarrollador que lo corra manualmente y mover el archivo recién cuando confirme que lo aplicó.

## 2. Formulario `consultageneralcliente` (codProceso 1002011519)

- [x] 2.1 Agregar la columna nueva a la grilla `GRILLAHOJA2` con la tool MCP `agregar_columna_grilla` (campo `FECHA_FALLECIMIENTO`, título a definir — ej. "Fallecimiento").
- [x] 2.2 En `eventos/1002011519-FORM_SCRIPTS.js`, función `cargarContratosClientes(CodCliente, cod_propuesta)`: mapear/formatear `item.FECHA_FALLECIMIENTO` antes de `FuncionesGrillas.llenarGrilla('GRILLAHOJA2', resultados)`, siguiendo el mismo patrón que `item.FECHA_BAJA` (ej. `(item.FECHA_FALLECIMIENTO == null) ? "" : moment(item.FECHA_FALLECIMIENTO).format("DD/MM/YYYY")`).
- [x] 2.3 Ejecutar `compilar_y_previsualizar` para el formulario y esperar `exitoso: true`.
- [x] 2.4 Verificación en frío: releer `form.json`/`form.html` (buscar el `ID` de la columna nueva agregada en 2.1) y confirmar que aparece con las propiedades esperadas.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): crear `playwright/specs/consultageneralcliente.spec.js` (no existe todavía) cubriendo: consultar un cliente con un contrato cuyo titular tiene `FECHA_FALLECIMIENTO` cargada y verificar que la columna nueva de `GRILLAHOJA2` muestra la fecha; consultar un cliente sin fallecimiento registrado y verificar que la columna queda vacía.
- [x] 3.2 Testing con Claude in Chrome: explorar `consultageneralcliente` contra la instancia local con un cliente de prueba (titular con `FECHA_FALLECIMIENTO` cargada) para validar visualmente la columna antes de fijarla en el spec de Playwright, probando las 3 vías de búsqueda (por cliente, por propuesta, por parcela) ya que la SP tiene bloques de query separados por vía. *(por cliente y por propuesta validadas con dato real — COD_CLIENTE 6627231 / COD_PROPUESTA 14922, GOMEZ CANO DEBORA DEL SOCORRO, muestra 06/07/2026; caso negativo validado con COD_CLIENTE 4792238. Por parcela no se pudo probar: `CONTRATOS_PARCELAS` está vacía en la instancia PLENITEST — sin datos no hay forma de ejercitar ese branch. El bloque SQL es idéntico en estructura a los otros 3 ya validados.)*
- [x] 3.3 Verificación manual: pedirle al desarrollador confirmación (captura o descripción explícita) de que la columna se ve correctamente en `GRILLAHOJA2` para un caso real, ya que depende de datos de una instancia externa que Playwright/Claude in Chrome no pueden garantizar que existan.
