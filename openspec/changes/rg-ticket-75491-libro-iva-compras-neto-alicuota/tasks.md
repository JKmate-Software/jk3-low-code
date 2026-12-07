## 1. Respaldo previo

- [ ] 1.1 Verificar que existe el respaldo del JSON del reporte
  `db-scripts/LibroIVACompras/rollback/20261207-SR_Libro_IVA_Compra_ARG-11174183-backup.json` y que
  coincide con `obtener_json_reporte` de `SR_Libro_IVA_Compra_ARG` (11174183) de ese momento (mismo
  largo y hash). Si el reporte cambió desde el 2026-12-07, rehacer el respaldo antes de seguir.
- [ ] 1.2 Extraer el DDL actual de `PROC_GET_IVA_COMPRAS_GRAL` en DESARROLLO con `extract_ddl` de
  `jk3-DESARROLLO` (envuelto en `SET TERM ^ ;` / `SET TERM ; ^`) a
  `db-scripts/LibroIVACompras/rollback/PROC_GET_IVA_COMPRAS_GRAL-neto-alicuota-rollback.sql`. Verificar
  que el archivo existe y que no contiene `NETO_ALICUOTA`.
- [ ] 1.3 Extraer el DDL actual de `LIST_LIBRO_IVA_COMPRA_ARG_FMT` a
  `db-scripts/LibroIVACompras/rollback/LIST_LIBRO_IVA_COMPRA_ARG_FMT-neto-alicuota-rollback.sql`.
  Verificar que contiene `TAM_PAGINA1 = 41;` y `PROC_GET_TIPO_DOC_PRJ` en los dos títulos (estado del
  ticket 75270).

## 2. Reporte de Chile (antes de tocar el de Argentina)

- [ ] 2.1 Crear `SR_Libro_IVA_Compra_CHI` con `crear_reporte` (`codReporteWebPlantilla = 11174183`,
  misma categoría que `SR_Libro_IVA_Compra_ARG`). Verificar con `obtener_json_reporte` que su JSON es
  igual al respaldo de 1.1 (mismas bandas, 17 textos de la banda `Data` en las mismas posiciones,
  banda de 0,4 cm).
- [ ] 2.2 Con `listar_webservices_del_reporte` del reporte nuevo, comprobar que tiene
  `PROC_ENCAB_REPORT_CONTABLE` (112463) y `LIST_LIBRO_IVA_COMPRA_ARG_FMT` (111741599); agregar el que
  falte con `agregar_webservice_reporte`.
- [ ] 2.3 Linkear `SR_Libro_IVA_Compra_CHI` al formulario `abm/LibroIVACompras` (1008010180) con
  `linkear_reporte_formulario`. Verificar con `listar_reportes_del_formulario` que aparece junto a
  `SR_Libro_IVA_Compra_ARG`.

## 3. Base de datos

- [ ] 3.1 Aplicar `db-scripts/LibroIVACompras/pendientes/PROC_GET_IVA_COMPRAS_GRAL-neto-alicuota.sql`
  en DESARROLLO (dentro de `jkmate-apply`, con confirmación). Verificar con
  `SELECT P.NRO_COMPROBANTE, P.NETO, P.NETO_ALICUOTA1, P.NETO_ALICUOTA2, P.NETO_ALICUOTA3, P.MONTO_ALICUOTA1, P.MONTO_ALICUOTA2, P.MONTO_ALICUOTA3 FROM PROC_GET_IVA_COMPRAS_GRAL(...) P`
  sobre un período de DESARROLLO con comprobantes de IVA que, en cada fila sin líneas en dos alícuotas
  de IVA, la suma de `NETO_ALICUOTA1..15` es igual a `NETO`, y que las columnas que no son de IVA
  vienen NULL.
- [ ] 3.2 Aplicar `db-scripts/LibroIVACompras/pendientes/LIST_LIBRO_IVA_COMPRA_ARG_FMT-neto-alicuota.sql`
  (después de 3.1, con la misma confirmación). Verificar con
  `SELECT TIPO_BANDA, RAZON_SOCIAL, NETO_IVA, NETO_ALICUOTA1, MONTO_ALICUOTA1, NETO_ALICUOTA2, MONTO_ALICUOTA2 FROM LIST_LIBRO_IVA_COMPRA_ARG_FMT(...)`
  que:
  - el título (`TIPO_BANDA = 7`) trae `'Neto <alícuota>'` solo en las columnas de IVA;
  - con `PRJ_ARGENTINA` (DESARROLLO) el primer "Subtotal" aparece en la fila 20;
  - el "Transporte anterior:" repite el "Subtotal";
  - la fuente del SP sigue teniendo `PROC_GET_TIPO_DOC_PRJ` en los dos títulos.

## 4. Diseño del reporte de Argentina

- [ ] 4.1 Armar el JSON nuevo de `SR_Libro_IVA_Compra_ARG` a partir del respaldo de 1.1, según D1 de
  `design.md`:
  - banda `Data` de 0,8 cm;
  - `TextNeto1..6` (copias de `Text32` con `Guid` y nombre nuevos) en `Y = 0`, en la X de su impuesto;
  - `Text32`–`Text35`, `Text1`, `Text2` en `Y = 0,4`;
  - los 11 textos fijos con alto 0,8 y `VertAlignment = Top`;
  - bordes por `TIPO_BANDA` según D1;
  - `ShrinkFontToFit` en los 12 textos de alícuota;
  - `NETO_ALICUOTA1..6` (`System.String`) en el diccionario del data source
    `LIST_LIBRO_IVA_COMPRA_ARG_FMT`.

  Guardar el borrador en el scratchpad y verificar con un script que es JSON válido, que la banda tiene
  23 textos y que no hay `Guid` ni `Name` repetidos.
- [ ] 4.2 Subirlo con `modificar_json_reporte` (11174183). Verificar con `obtener_json_reporte` que la
  banda `Data` mide 0,8 y tiene los 23 textos.
- [ ] 4.3 `capturar_vista_previa_reporte` de `SR_Libro_IVA_Compra_ARG` con un período de DESARROLLO de
  más de 20 comprobantes. Verificar en la captura:
  - neto arriba e impuesto abajo en cada columna de IVA;
  - los campos fijos en la línea del neto;
  - sin rayas entre "Neto IVA 21" e "IVA 21" en el título;
  - borde superior de los totales solo sobre el renglón del neto;
  - el "Subtotal" de cada hoja al pie y el "Transporte anterior:" al principio de la siguiente.

## 5. Formulario: reporte según el país en Imprimir

- [ ] 5.1 Tomar `abm/LibroIVACompras` (1008010180) con `jkmate-form-checkout` si no está montado en
  `JK3-ADA/Forms/`. Leer su `AGENTS.md` y ubicar en `eventos/` el `.js` del `click` de
  `CONTROL_FORM_10080841`.
- [ ] 5.2 En la rama `PRJ_ARGENTINA || PRJ_CHILE`, cambiar solo el primer argumento de
  `ReporteJKMT.stimulsoft('SR_Libro_IVA_Compra_ARG', ...)` por
  `existePrecompilador("PRJ_ARGENTINA") ? 'SR_Libro_IVA_Compra_ARG' : 'SR_Libro_IVA_Compra_CHI'`
  (variable `let nombreReporte`, con un comentario del ticket). `NOMBRE_REPORT` (libro de IVA o de
  honorarios) y el resto de los parámetros no cambian.
  Escribir el evento completo (Edit sobre el `.js`) y releerlo en frío contra el original.
- [ ] 5.3 `compilar_y_previsualizar` (esperar `exitoso: true`). Verificar en
  `PROCESOS_SIS_CONTROL_EVENTOS` (última `COD_MODIFICACION` del control) que el evento contiene
  `SR_Libro_IVA_Compra_CHI` y conserva `NOMBRE_REPORT` y el resto del código.
- [ ] 5.4 Verificar en `dependencias/dependencias.json` (lectura fresca) que figura el reporte
  `SR_Libro_IVA_Compra_CHI`.

## 6. Verificación

- [ ] 6.1 Testing automatizado (Playwright): el formulario `LibroIVACompras` (1008010180) ya está en
  `playwright/formularios.json`; el smoke genérico lo cubre: `npm test -- -g "LibroIVACompras"`.
  Verificar que pasa.
- [ ] 6.2 Verificación manual en DESARROLLO (`PRJ_ARGENTINA`), "Libro de IVA", botón Imprimir, período
  con más de 20 comprobantes y al menos uno con dos alícuotas de IVA:
  - cada columna de IVA muestra el neto arriba y el impuesto abajo;
  - las percepciones dejan vacío el renglón del neto;
  - el "Total General:" muestra los netos y los impuestos;
  - el corte de hoja cae en el "Subtotal".

  Confirmación del desarrollador con captura.
- [ ] 6.3 Verificación manual en DESARROLLO (`PRJ_ARGENTINA`), "Libro de Honorario": el PDF se titula
  "LIBRO DE HONORARIOS" con el diseño de dos renglones. Confirmación del desarrollador con captura.
- [ ] 6.4 Verificación manual en VU testing (`PRJ_CHILE`), tras migrar los SPs y enviar el formulario:
  Libro de IVA y de Honorarios de octubre 2026 salen igual que antes (un renglón, 41 filas por hoja,
  "RUT" en todas las páginas, sin neto por alícuota). Confirmación del desarrollador con captura.
- [ ] 6.5 Verificación con el cliente en Aires de Paz (tras la migración): octubre 2026, facturas
  A-0724-00003121 (La Gallega) y A-1340-00822284 (AMX Argentina) con los importes de los escenarios del
  spec. Confirmación del desarrollador (respuesta del cliente o de Carolina en el ticket).
