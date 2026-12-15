## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE CONS_CERTIFICADO_EXT` (agrega la columna de salida
  `FECHA_HORA_ULTIMA_RENOVACION`, calculada con el subselect contra `CONFIG_CUOTA_PER_RENOVA`
  ordenado por `FECHA_HORA_REALIZO DESC`, ver `design.md` — Decisiones) en
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/alter-cons-certificado-ext-fecha-renovado.sql`.
  No ejecutar contra la base sin confirmación explícita del desarrollador.
- [x] 1.2 Tras la confirmación del desarrollador, aplicar el script (vía `query_database` si el
  agente puede, o pidiéndole al desarrollador que lo corra manualmente) y mover el archivo a
  `db-scripts/ConsultaMostradorServiciosSociales/aplicados/AAAAMMDD-alter-cons-certificado-ext-fecha-renovado.sql`
  recién cuando quede confirmada la aplicación.
- [x] 1.3 Verificar con `extract_ddl(type: "procedure", name: "CONS_CERTIFICADO_EXT")` que el
  `RETURNS` incluye la nueva columna `FECHA_HORA_ULTIMA_RENOVACION` y que el resto de columnas de
  salida existentes no cambió.

## 2. Estructura del formulario

- [x] 2.1 Crear el control `INPUT TEXT` con `crear_control` (`ID = txtFechaRenovado`,
  `RESPONSIVE = col-md-4`), ubicado a la izquierda de `txtFechaUltimaRenovacion`
  (`COD_PROCESO_SISTEMA_CONTROL 111749219`, mismo contenedor/`COD_PROCESO_SIST_CONTROL_PADRE
  1000148`) — ajustar `ORDEN`/usar `mover_control` según corresponda para que quede antes que
  `txtFechaUltimaRenovacion` en el layout.
- [x] 2.2 `compilar_y_previsualizar` y verificar en frío (releyendo `form.json`/`form.html`, sin
  reutilizar una copia previa) que `txtFechaRenovado` aparece con el `ID` y `RESPONSIVE` esperados,
  a la izquierda de `txtFechaUltimaRenovacion`, y que renderiza como `<input type="text">` en
  `form.html`.

## 3. Eventos (JS)

- [x] 3.1 Editar `llenarcamposdet(COD_CONFIGURACION)` en
  `eventos/1000010134-FORM_SCRIPTS.js` (línea ~578-579) agregando
  `$("#txtFechaRenovado").val(moment(datos[0].FECHA_HORA_ULTIMA_RENOVACION).format('DD/MM/YYYY HH:mm'));`
  junto a las líneas existentes de `txtFechaUltimaRenovacion`/`txtFechaProximaRenovacion`.
- [x] 3.2 Editar el mismo archivo en el punto de reset existente (línea ~1216, donde hoy se limpia
  `txtFechaUltimaRenovacion`) agregando `$("#txtFechaRenovado").val('');`.
- [x] 3.3 `compilar_y_previsualizar` y verificar en frío que ambos cambios de JS quedaron
  persistidos (releer el archivo de eventos tras compilar).

## 4. Testing

- [x] 4.1 Verificación manual (dato depende de estado real en `CONFIG_CUOTA_PER_RENOVA` de la
  instancia, no reproducible de forma determinística en Playwright sin fixtures): cargar en la
  ficha una configuración con más de una renovación registrada en `CONFIG_CUOTA_PER_RENOVA` y
  confirmar (con captura, o descripción explícita de lo visto) que `txtFechaRenovado` muestra el
  `FECHA_HORA_REALIZO` de la fila más reciente por esa columna, no por `FECHA_RENOVACION` ni por
  orden de inserción arbitrario — pedir confirmación del desarrollador.
- [x] 4.2 Verificación manual: cargar una configuración sin ninguna renovación registrada en
  `CONFIG_CUOTA_PER_RENOVA` y confirmar que `txtFechaRenovado` queda vacío sin error visible.
