## 1. Base de datos (scripts, sin ejecutar)

- [ ] 1.1 Escribir `db-scripts/mapaManzanas/pendientes/01-alter-color-web-estados-deudas-tipos-contratos.sql`
      con `ALTER TABLE ESTADOS_DEUDAS ADD COLOR_WEB VARCHAR(7)` y
      `ALTER TABLE TIPOS_CONTRATOS ADD COLOR_WEB VARCHAR(7)`.
- [ ] 1.2 Escribir `db-scripts/mapaManzanas/pendientes/02-migrar-color-web-estados-deudas.sql` con los 14
      `UPDATE` literales de la tabla de conversión de `design.md` — Decisions. `CANCELADO`
      (`COD_ESTADO_DEUDA = 31`) se deja en `NULL`. `TIPOS_CONTRATOS` no lleva `UPDATE`.
- [ ] 1.3 Escribir `db-scripts/mapaManzanas/pendientes/03-alter-proc-datos-mapa-parc-x-man2.sql`:
      `PROC_DATOS_MAPA_PARC_X_MAN2` agrega los parámetros de salida `ESTADO_MANT VARCHAR`,
      `COLOR_MANT_WEB VARCHAR(7)` y `COLOR_TIPO_CONT_WEB VARCHAR(7)`. `ESTADO_MANT` y `COLOR_MANT_WEB`
      salen de un `SELECT` sobre `ESTADOS_DEUDAS` por `COD_ESTADO_MANT` (que ya resuelve el caso `-1` vía
      la fila `SIN MANT`); `COLOR_TIPO_CONT_WEB` sale de `TIPOS_CONTRATOS.COLOR_WEB` en el mismo
      `SELECT FIRST 1` que ya obtiene `COD_ESTADO_TIPO_CONT`. No modificar ni quitar parámetros de salida
      existentes.
- [ ] 1.4 Pedir confirmación explícita al desarrollador antes de ejecutar los tres scripts, en el orden
      1.1 → 1.2 → 1.3. Ejecutarlos sólo tras la confirmación y mover cada archivo a
      `db-scripts/mapaManzanas/aplicados/` con prefijo `AAAAMMDD-`.
- [ ] 1.5 Verificar contra la base que `datosMapaPacXMan` devuelve los tres campos nuevos para una
      manzana con parcelas en varios estados de deuda.

## 2. Controles del formulario (tools MCP)

- [ ] 2.1 `crear_control`: `INPUT CHECK` (`COD_TIPO_CONTROL = 2`) con título
      **Visualizar Mantenimientos**, padre `Div_Lateral`, `RESPONSIVE = col-md-12`, ubicado antes del
      `HTMLBOX Estados`.
- [ ] 2.2 `crear_control`: `INPUT CHECK` (`COD_TIPO_CONTROL = 2`) con título
      **Visualizar Tipos Contratos**, mismo padre y `RESPONSIVE`, inmediatamente después del anterior.
- [ ] 2.3 Ajustar el orden de los dos controles con `mover_control` si `crear_control` no los dejó donde
      corresponde — recordar que `crear_control` pisa `ORDEN` y que `modificar_control` ignora `titulo`
      suelto.
- [ ] 2.4 `crear_evento_control`: evento `onChange` del check de Mantenimientos.
- [ ] 2.5 `crear_evento_control`: evento `onChange` del check de Tipos Contratos.
- [ ] 2.6 `compilar_y_previsualizar`, esperar `exitoso: true`, y recién entonces releer en frío
      `form.json` y `form.html` buscando los dos IDs nuevos para confirmar que quedaron dentro de
      `Div_Lateral` y antes de `Estados`.

## 3. Lógica de modos en FORM_SCRIPTS

Todo en `JK3-ADA/Forms/1002011517-mapaManzanas/eventos/1002011517-FORM_SCRIPTS.js`.

- [ ] 3.1 Agregar las variables de módulo: `modoColoreo` (`'ESTADOS'` por defecto) y
      `parcelasManzanaActual` (caché del array de `datosMapaPacXMan`), más las constantes
      `SIN_CONTRATO_ETIQUETA = 'SIN CONTRATO'` y el gris de fallback.
- [ ] 3.2 En el callback de `datosMapaPacXMan` dentro de `DibujarManzana()`, guardar `resultados2` en
      `parcelasManzanaActual` antes de armar el SVG.
- [ ] 3.3 Implementar `colorDeParcela(parcela, modo)`: resuelve el hex según el modo, normaliza el `#`
      inicial (los `COLOR_WEB` de la base vienen con y sin almohadilla) y devuelve el gris de fallback
      cuando el color es nulo.
- [ ] 3.4 Implementar `etiquetaDeParcela(parcela, modo)`: `ESTADO`, `ESTADO_MANT` o `TIPO_CONTRATO` según
      el modo, con `SIN CONTRATO` cuando `COD_ESTADO_TIPO_CONT` es nulo.
- [ ] 3.5 Usar `colorDeParcela()` también al construir el SVG en `DibujarManzana()`, reemplazando la
      expresión ternaria de normalización de `COLOR_WEB` que hoy está inline.
- [ ] 3.6 Implementar `pintarParcelas(modo)`: recorre `parcelasManzanaActual` y aplica
      `$("#" + COD_PARCELA).css("fill", colorDeParcela(...))`. No reconstruye el SVG.
- [ ] 3.7 Implementar `renderLeyenda(modo)`: para `MANTENIMIENTOS` y `TIPOS_CONTRATO` deduplica
      `parcelasManzanaActual` por etiqueta, ordena alfabéticamente y escribe el mismo HTML de tabla que
      hoy usa `#Estados`. Para `ESTADOS` conserva la leyenda que ya arma `getEstados` al inicio.
- [ ] 3.8 Implementar `cambiarModo(nuevoModo)`: destilda el otro check, fija `modoColoreo`, llama a
      `pintarParcelas()` y `renderLeyenda()`, y re-sincroniza `colorAnterior` con el color de la parcela
      resaltada en el modo nuevo.
- [ ] 3.9 En `renderLeyenda()` y `pintarParcelas()`, no hacer nada si `parcelasManzanaActual` está vacío
      (todavía no se dibujó ninguna manzana).

## 4. Correcciones e integración con lo existente

- [ ] 4.1 Corregir `Alerta()`: reemplazar `$(idAnterior).css("fill", "#" + colorAnterior)` por la
      normalización de `colorDeParcela()`, para que un `COLOR_WEB` que ya trae `#` (estado `LIBRE`,
      `#c7c2c2`) no produzca `##c7c2c2`.
- [ ] 4.2 Guardar en `colorAnterior` el color del modo activo al resaltar una parcela, no el `COLOR_WEB`
      crudo del estado de parcela.
- [ ] 4.3 Deshabilitar los dos `INPUT CHECK` en `BuscarTodasLasManzanas()` y rehabilitarlos al dibujar
      una manzana puntual en `DibujarManzana()`.
- [ ] 4.4 Al dibujar una manzana nueva con un modo distinto de `ESTADOS` activo, aplicar el modo sobre el
      SVG recién armado sin destildar el check.
- [ ] 4.5 Escribir el cuerpo de los dos eventos `onChange` creados en 2.4 y 2.5 — cada uno llama a
      `cambiarModo()` con su modo, o a `'ESTADOS'` si el check quedó destildado.

## 5. Testing automatizado (Playwright)

Spec a crear: `playwright/specs/mapa-manzanas.spec.js`.

- [ ] 5.1 Caso: al abrir el formulario y dibujar una manzana, los dos checks están destildados y los
      `<polygon>` llevan el `fill` del estado de parcela.
- [ ] 5.2 Caso: tildar **Visualizar Mantenimientos** cambia el `fill` de las parcelas y la leyenda pasa a
      listar estados de deuda, sin que se emita una nueva request a `datosMapaPacXMan` (interceptar la
      red para verificarlo).
- [ ] 5.3 Caso: con Mantenimientos tildado, tildar **Visualizar Tipos Contratos** destilda el primero y
      deja mapa y leyenda en modo tipos de contrato.
- [ ] 5.4 Caso: destildar el check activo devuelve mapa y leyenda al modo `ESTADOS`.
- [ ] 5.5 Caso: una parcela con `COD_ESTADO_MANT = -1` aparece en la leyenda como `SIN MANT` en modo
      Mantenimientos.
- [ ] 5.6 Caso: una parcela sin contrato vigente aparece como `SIN CONTRATO` y en gris en modo Tipos
      Contratos.
- [ ] 5.7 Caso: en la vista de todas las manzanas los dos checks quedan deshabilitados, y vuelven a
      habilitarse al dibujar una manzana puntual.
- [ ] 5.8 Caso: buscar una parcela la resalta en amarillo; cambiar de modo la mantiene amarilla, y al
      buscar otra la primera recupera el color del modo nuevo (no `##` ni el color del modo anterior).

## 6. Testing con Claude in Chrome

- [ ] 6.1 Recorrer contra la instancia real una manzana grande (cercana a las 2406 parcelas) alternando
      los tres modos, para confirmar que el repintado es inmediato y que el zoom y el desplazamiento del
      Panzoom sobreviven al cambio.

## 7. Verificación manual

- [ ] 7.1 Confirmar con el desarrollador, con captura, que los dos checks quedaron visualmente bien
      ubicados y alineados dentro de `Div_Lateral`, sobre la leyenda, en el ancho real de la columna
      `col-md-3`.
- [ ] 7.2 Confirmar con el desarrollador, con captura, que en modo Tipos Contratos la mayoría de las
      parcelas se ven grises con sus nombres listados en la leyenda — es el resultado esperado hasta que
      se carguen los `COLOR_WEB`, no un defecto.
