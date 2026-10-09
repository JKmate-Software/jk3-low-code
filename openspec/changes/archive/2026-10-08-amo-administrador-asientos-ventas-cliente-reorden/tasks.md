## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/administradorAsientosVentas/pendientes/PROC_TRAER_ASIENTOS_VENTAS.sql` con
  el `CREATE OR ALTER PROCEDURE PROC_TRAER_ASIENTOS_VENTAS` que agrega al final de `RETURNS`
  `NRO_DOCUMENTO VARCHAR(30)` y `CLIENTE VARCHAR(100)` (`LEFT JOIN CLIENTES` por `COD_CLIENTE` en el `FOR SELECT`) y
  resetea `COD_ASIENTO_MODULO = NULL` y `COD_ASIENTO_MODELO_AUX = NULL` antes del `SELECT ... INTO` de
  `ASIENTOS_MODULOS`, sin tocar los parámetros de entrada; con encabezado `Nombre`/`Descripción`/`Última
  modificación` y el DDL actual comentado para rollback. No se ejecuta: queda pendiente de confirmación explícita
  del desarrollador según `db-scripts/README.md`. Verificar: el archivo existe y el diff contra `extract_ddl` se
  limita a esos cambios.
- [x] 1.2 Una vez aplicado el script (por el desarrollador o tras su confirmación), verificar con `query_database`
  que `SELECT * FROM PROC_TRAER_ASIENTOS_VENTAS(...)` devuelve `NRO_DOCUMENTO`/`CLIENTE` correctos y
  `COD_ASIENTO_MODULO` nulo en comprobantes sin asiento que siguen a uno con asiento, y comparar el tiempo de
  respuesta con el anterior; mover el script a `aplicados/AAAAMMDD-PROC_TRAER_ASIENTOS_VENTAS.sql`.
  (2026-10-07: 7392 filas del 01 al 05/12/2021, 0 inconsistencias entre `CON_ASIENTO` y `COD_ASIENTO_MODULO`; la
  comparación de tiempos no se pudo hacer porque el script ya estaba aplicado.)

- [x] 1.3 Escribir el script en `db-scripts/administradorAsientosVentas/pendientes/PROC_ACT_CONDICIONAL_DET_COMP.sql`
  con el `CREATE OR ALTER PROCEDURE PROC_ACT_CONDICIONAL_DET_COMP` que agrega `AND C.ORDEN = :ORDEN` al
  `SELECT ... INTO` de `DET_COMPROBANTES` (mismo filtro que `PROC_ACT_CONDI_DET_ALI/GAST/DESC/RECAR_COMP`), sin otros
  cambios de lógica ni de firma; con encabezado `Nombre`/`Descripción`/`Última modificación` y el DDL actual comentado
  para rollback. No se ejecuta: queda pendiente de confirmación explícita del desarrollador según
  `db-scripts/README.md`. Verificar: el diff contra `extract_ddl` se limita a esa línea y al encabezado.
- [x] 1.4 Una vez aplicado el script (por el desarrollador o tras su confirmación), verificar con `extract_ddl` que el
  filtro por `ORDEN` está en la base y mover el script a `aplicados/AAAAMMDD-PROC_ACT_CONDICIONAL_DET_COMP.sql`.
- [x] 1.7 Revertir `PROC_ACT_CONDICIONAL_DET_COMP` a su versión original (se pidió no tocarlo: la tarea se limita a lo
  que llena la grilla). Script en `db-scripts/administradorAsientosVentas/pendientes/PROC_ACT_CONDICIONAL_DET_COMP-revertir.sql`,
  armado con el DDL original guardado en el script aplicado; se ejecuta solo con confirmación del desarrollador. Una vez
  aplicado, verificar que la consulta de `DET_COMPROBANTES` ya no filtra por `ORDEN` y mover el script a
  `aplicados/AAAAMMDD-PROC_ACT_CONDICIONAL_DET_COMP-revertir.sql`.

- [x] 1.5 Escribir el script en `db-scripts/administradorAsientosVentas/pendientes/JKMT_AGRUPAR_ASIENTO.sql` con el
  `CREATE OR ALTER PROCEDURE JKMT_AGRUPAR_ASIENTO` que en el bloque del Haber cambia `UPDATE DET_ASIENTOS_MODULOS SET
  DEBE = :NETO` por `SET HABER = :NETO`, sin otros cambios; con encabezado y el DDL actual comentado para rollback. No se
  ejecuta: queda pendiente de confirmación explícita del desarrollador. Verificar: el diff contra `extract_ddl` se limita
  a esa línea y al encabezado.
- [x] 1.6 Una vez aplicado, verificar con `extract_ddl` el cambio en la base y mover el script a
  `aplicados/AAAAMMDD-JKMT_AGRUPAR_ASIENTO.sql`.
  (2026-10-07: no aplica. El desarrollador actualizó `JKMT_AGRUPAR_ASIENTO` en DESARROLLO con una versión vigente
  que ya agrupa el Haber con `D.HABER = :NETO`; el script de la 1.5 quedó obsoleto y se borró sin ejecutarse.)

## 2. Grilla GRILLA_LISTADO_COMPROBANTES

- [x] 2.1 Con `agregar_columna_grilla` en el control 100202189, crear las columnas `NRO_DOCUMENTO` ("Nro. Documento")
  y `CLIENTE` ("Cliente"), `COD_TIPO_CONTROL` 1, no editables, `RESPONSIVE` `col-md-4`. Verificar: aparecen con su ID
  en `form.json` tras compilar.
- [x] 2.2 Con `modificar_columna_grilla`, fijar `POSICION` de las 17 columnas según la tabla de design.md
  (decisión 5), sin modificar `ORDEN`. Verificar: `POSICION` 1..17 sin repetidos en `form.json`.

## 3. Compilación

- [x] 3.1 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.json`/`form.html`
  buscando `GRILLA_LISTADO_COMPROBANTES`, `NRO_DOCUMENTO` y `CLIENTE`, confirmando el orden de encabezados.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `administradorAsientosVentas` (1002011618) ya está en
  `playwright/formularios.json`, el smoke genérico lo cubre sin spec nuevo. Correr
  `npm test -- -g "administradorAsientosVentas"` y verificar verde.
- [ ] 4.2 Testing con Claude in Chrome (opcional, contra DESARROLLO): actualizar la grilla, revisar orden y datos de
  cliente, y ejercitar Generar/Eliminar/Imprimir con selección mixta (fila con asiento seguida de fila sin asiento);
  registrar qué se ejercitó.
- [x] 4.3 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura):
  - orden de columnas y Nro. Documento/Cliente correctos para comprobantes de al menos dos clientes;
  - regresión: Ver Asiento, Ver Comprobante, Condicionales, Imprimir/Generar/Eliminar Asiento y selección múltiple
    funcionan igual en filas con asiento, y las filas sin asiento ya no heredan el asiento ni el asiento modelo de
    la fila anterior.
  (2026-10-07, confirmado por el desarrollador con capturas, filtro 01/12/2021 Comprobante/Ambos: orden de las 17
  columnas OK; Nro. Documento/Cliente correctos en filas sin asiento y en `A-0307-00000766` (5597778 / CASTILLO ISACIA,
  ✔ Con Asiento); Ver Asiento abre 1332062; Ver Comprobante abre la factura 003-007-0000766; Condicionales responde;
  Imprimir sin selección avisa; Imprimir con `A-0307-00000766` seleccionado saca solo su asiento con cliente y
  documento en el encabezado; Generar sobre esa fila (con asiento) avisa que no hay filas sin asiento; Eliminar borró
  solo el asiento 1332062 de esa fila (verificado en `ASIENTOS_MODULOS`; 1332063 de `-767` intacto). La
  regeneración del asiento de `A-0307-00000766` quedó en la 4.4.)
- [x] 4.4 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura), después de la
  1.4: con el filtro del 01/12/2021, elegir "FAC VENTAS/NOTA DE DEBITO" en el combo Asiento Modelo, seleccionar
  `A-0307-00000766` (2 líneas de detalle) y presionar Generar Asiento: se genera sin error, la fila pasa a ✔ Con
  Asiento al actualizar y `DET_COMPROBANTES_COND_CC` tiene condicionales para ORDEN 1 y 2 (verificar con
  `query_database`). Restaura además el asiento eliminado durante la 4.3.
  (2026-10-07, confirmado por el desarrollador con captura: "El proceso se realizó con éxito". En la base:
  `ASIENTOS_MODULOS` 1332083 para `A-0307-00000766` con `COD_ASIENTO_MODELO` 3. Sin filas en `DET_COMPROBANTES_COND_CC`
  porque el artículo `CTA` de ambas líneas no tiene `ARTICULOS_CONDICIONALES`: es lo esperado, no un fallo.)
- [x] 4.5 Verificación manual (requiere confirmación del desarrollador), después de la 1.6: eliminar el asiento 1332083
  de `A-0307-00000766` (quedó desbalanceado), regenerarlo con el modelo "FAC VENTAS/NOTA DE DEBITO" y verificar con
  `query_database` que `DET_ASIENTOS_MODULOS` suma Debe = Haber = 123.200 y que la grilla muestra ✔ Balanceado.
  (2026-10-08, confirmado por el desarrollador con capturas: grilla con ✔ Con Asiento, ✔ Balanceado y ✔ Con cuenta.
  En la base: asiento 1332084, modelo 3, 3 líneas agrupadas: IVA Haber 11.200, Ingresos Haber 112.000, Clientes Debe
  123.200; Debe = Haber = 123.200.)
