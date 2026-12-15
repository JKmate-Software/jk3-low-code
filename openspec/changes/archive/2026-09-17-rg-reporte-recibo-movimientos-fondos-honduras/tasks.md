## 1. Base de datos: extender `CONS_RECIBO_MOVIMIENTO_ENCAB` y `CUOTAS_IMPUTADAS_MOV`

- [x] 1.1 Escribir el script `ALTER PROCEDURE CONS_RECIBO_MOVIMIENTO_ENCAB` que agrega, al final de
      la lista `RETURNS` (sin renombrar/quitar/tocar ninguna columna existente):
      `COMP_PAGO_EFECTIVO`, `COMP_PAGO_CHEQUE`, `COMP_PAGO_TARJETA`, `COMP_PAGO_DESCRIP`,
      `COMP_PAGO_NRO`, `COMP_RECIBO_PROVISORIO`, `COMP_OBSERVACIONES_MOV`,
      `MOVI_NRO_COMPROBANTE_FORMATO`, y el envoltorio `"LPS ... ***"` sobre `IMPORTE_LETRAS` --
      todo bajo `IF (PROC_EXISTE_PRECOMPILADOR('PRJ_HONDURAS'))`, replicando la lógica exacta de
      `PROC_REP_FACTURACION_ENCAB` (`LIST_DET_CUPONCHEQUEDOC_X_MOVIF(COD_MOVIMIENTO_FONDO)` para
      forma de pago/recibo provisional, `PROC_NRO_COMPROBANTE_HONDURAS` para el número de
      comprobante). Guardar en
      `db-scripts/CONS_RECIBO_MOVIMIENTO_ENCAB/pendientes/alter_cons_recibo_movimiento_encab_honduras.sql`
      -- no ejecutarlo contra la base sin confirmación explícita del desarrollador.
- [x] 1.2 En el mismo script, verificar que fuera de `PRJ_HONDURAS` las columnas nuevas queden en
      blanco/`NULL` (rama `ELSE` explícita o inicialización por defecto), de forma que
      `reporteReciboCaja`, `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`
      y `reporteReciboDeCobroTepic` no cambien de comportamiento.
- [x] 1.3 Una vez que el desarrollador confirme la ejecución del script (directamente vía
      `query_database` si el agente puede correrlo, o manualmente por el desarrollador), mover el
      archivo a `aplicados/` con prefijo `AAAAMMDD-`. Confirmado con `extract_ddl` +
      `query_database` (columnas nuevas presentes y devuelven valores correctos) -- movido a
      `db-scripts/CONS_RECIBO_MOVIMIENTO_ENCAB/aplicados/20260917-alter_cons_recibo_movimiento_encab_honduras.sql`.
- [x] 1.4 **Corrección post-aplicación:** se detectó que `MOVI_NRO_COMPROBANTE_FORMATO` (agregado
      en 1.1) calculaba mal el número de recibo (`LETRA-LPAD(COD_TALONARIO,4)-RIGHT(NRO_COMPROBANTE,8)`).
      Verificado contra datos reales de `MOVIMIENTOS_FONDOS` que `NRO_COMPROBANTE` ya viene
      guardado con el formato completo de 3 segmentos (ej. `P-0001-00800009`) y que el segmento
      medio no depende de `COD_TALONARIO`. Se quitó esa columna y su cálculo -- `MOVI_NRO_COMPROBANTE`
      (ya existente, sin cambios) es el dato correcto. Como `CREATE OR ALTER PROCEDURE` reemplaza el
      cuerpo completo (no es un diff), el script de corrección reemplazó por completo al de 1.1 --
      queda un único archivo en `aplicados/` con el estado final:
      `db-scripts/CONS_RECIBO_MOVIMIENTO_ENCAB/aplicados/20260917-alter_cons_recibo_movimiento_encab_honduras.sql`.
- [x] 1.5 **Detalle del recibo -- cambio de rumbo:** se descartó `RECIBO_CUOTAS_IMPUTADAS`
      (parámetros `COD_TALONARIO`/`NRO_COMPROBANTE`, no compatible con el flujo de este reporte) y
      se descartó también `LIST_DET_MOVIMIENTOS_FONDOS` (el que sugiere la tarea original como
      punto de partida, pero su `DESCRIPCION` sale de `CUENTAS_FONDOS` -- nombre de cuenta contable
      genérico, no el texto de detalle esperado). Se extendió en su lugar
      `CUOTAS_IMPUTADAS_MOV(COD_MOVIMIENTO_FONDO)` (misma familia/lógica que `CUOTAS_IMPUTADAS`,
      que es la que usa el Delphi original, y ya recibe el mismo parámetro que
      `CONS_RECIBO_MOVIMIENTO_ENCAB`) agregando un fallback a `MOVIMIENTOS_FONDOS.CONCEPTO` +
      `TOTAL` para cuando el movimiento no tiene cuotas/créditos asociados. Sin consumidores
      previos (confirmado con `JKMT_DONDE_SE_USA`) -- sin riesgo de romper nada existente. Script:
      `db-scripts/CUOTAS_IMPUTADAS_MOV/aplicados/20260917-alter_cuotas_imputadas_mov_fallback_concepto.sql`.
- [x] 1.6 Aplicado por el desarrollador y verificado con `extract_ddl` + `query_database`: caso
      simple (`COD_MOVIMIENTO_FONDO` 1075051863) devuelve `"ORDEN DE PAGO CC"` / total 100; caso
      simple con factura (1075051617) devuelve `"FACTURA - 1563793"` / total 1.800.000; caso
      multi-cuota (332) devuelve 3 líneas (`"CRED.: Prop:100635 Cuota 1 Pago 1 de 4..."`, etc.) con
      totales individuales -- coincide con lo ya validado antes vía `RECIBO_CUOTAS_IMPUTADAS` para
      el mismo comprobante.
- [x] 1.7 El desarrollador ya registró el webservice `CUOTAS_IMPUTADAS_MOV` él mismo
      (`COD_METODO_WEBSERVICE 111741922`, confirmado con `listar_webservices`) -- no hace falta
      crearlo desde este change.
- [x] 1.8 **Propuesta/Parcela/Manzana/Localidad:** se detectó (comparando campo a campo contra
      `Recibo.pdf`) que faltaban los datos de la línea "Propuesta: 104258 FID-C-03-004 FIDELIDAD"
      y la localidad del cliente ("SAN PEDRO SULA COL. VILLA FLORENCIA"). Se extendió
      `CONS_RECIBO_MOVIMIENTO_ENCAB` (bajo el mismo bloque `PRJ_HONDURAS`) copiando la lógica ya
      usada por `PROC_REP_FACTURACION_ENCAB`: `COMP_PROPUESTA` (`PROPUESTA.LEGAJO`),
      `COMP_PARCELA` (`PARCELA.LEGAJO`), `COMP_PARCELA_MANZANA` (`MANZANA.NOMBRE`) y
      `COMP_LOCALIDAD` (`COMPROBANTES.LOCALIDAD`, vía el mismo join por `COD_MOVIMIENTO_FONDO` que
      ya usa `DIRECCION_COBRO`). `COD_PROPUESTA` se resuelve igual que ya hace el procedure con
      `COD_CLIENTE`: preferir el de la `COMPROBANTES` vinculada, si no el propio de
      `MOVIMIENTOS_FONDOS`. Aplicado por el desarrollador y verificado (columnas presentes, sin
      error, `NULL` fuera de `PRJ_HONDURAS`) -- movido a
      `db-scripts/CONS_RECIBO_MOVIMIENTO_ENCAB/aplicados/20260917-alter_cons_recibo_movimiento_encab_honduras.sql`
      (mismo archivo que 1.1/1.4 -- `CREATE OR ALTER PROCEDURE` reemplaza el cuerpo completo, así
      que vuelve a quedar un único script con el estado final).

## 2. Verificación de los procedures (sin crear reporte ni webservice todavía)

- [ ] 2.1 Probar `CONS_RECIBO_MOVIMIENTO_ENCAB` ya extendido con `query_database` contra al menos
      tres movimientos de fondos reales: uno pagado en efectivo, uno con tarjeta, uno con cheque --
      confirmar que el casillero marcado y `COMP_PAGO_DESCRIP`/`COMP_PAGO_NRO` coinciden con el
      medio de pago real. **Parcialmente validado:** se confirmó la lógica de prioridad
      Cheque > T.C. > Efectivo contra 3 casos reales de `LIST_DET_CUPONCHEQUEDOC_X_MOVIF`
      (COD_MOVIMIENTO_FONDO 1075048965 tarjeta, 1075048879 cheque, 1075051863 efectivo) --
      coincide en los 3 con el flag `EFECTIVO` que la propia función ya calcula. **Pendiente:** la
      instancia `jk3-DESARROLLO` no tiene el precompilador `PRJ_HONDURAS` activo
      (`TABLA_PRECOMPILADORES` vacío para ese valor), así que no se pudo ejercitar el bloque
      `IF (PRJ_HONDURAS=1)` de punta a punta invocando el procedure real -- falta que el
      desarrollador lo pruebe contra una instancia/entorno con ese precompilador activo antes de
      darlo por cerrado.
- [x] 2.2 Probar `CONS_RECIBO_MOVIMIENTO_ENCAB` para un movimiento fuera de `PRJ_HONDURAS` (o con
      el precompilador desactivado en un entorno de prueba) y confirmar que las columnas nuevas
      viajan vacías/`NULL` sin alterar el resto de la fila. Confirmado contra 2 movimientos reales
      (COD_MOVIMIENTO_FONDO 1075051863 y 1075048965): `COMP_PAGO_*` en `''`, `COMP_PAGO_DESCRIP`/
      `COMP_PAGO_NRO`/`COMP_RECIBO_PROVISORIO`/`COMP_OBSERVACIONES_MOV` en `NULL`, resto de la fila
      sin alterar.
- [x] 2.3 Probar `CUOTAS_IMPUTADAS_MOV` con `query_database` contra un movimiento con un solo
      renglón de detalle y contra uno con más de un renglón, confirmando que las descripciones
      devueltas son equivalentes a las líneas del recibo Delphi de referencia (`Recibo.pdf`) --
      documentar cualquier caso no cubierto antes de asumir que alcanza tal cual (ver `design.md`
      - Decisions, Detalle). Ver 1.6 -- ya validado como parte de aplicar la extensión: caso
      simple (`"ORDEN DE PAGO CC"`, `"FACTURA - 1563793"`) y caso múltiple (3 líneas de cuota,
      `COD_MOVIMIENTO_FONDO` 332) devuelven totales que coinciden con `MOVI_TOTAL`. **Pendiente:**
      el texto exacto del renglón simple (`MOVIMIENTOS_FONDOS.CONCEPTO`) no necesariamente coincide
      carácter a carácter con el mockup del Delphi (`"0-0001-00074401 - Pago RODRIGUEZ AURORA"`) --
      no se encontró en `jk3-DESARROLLO` ningún objeto que reproduzca ese formato exacto (se
      investigaron `LIST_DET_MOVIMIENTOS_FONDOS`, `CUOTAS_IMPUTADAS`, `RECIBO_CUOTAS_IMPUTADAS`).
      Confirmar con el desarrollador al comparar contra `Recibo.pdf` (tarea 3.2) si esto es
      aceptable o si hace falta ajustar el origen de ese texto.
- [x] 2.4 Confirmar con el desarrollador si necesita que se registre un webservice para
      `CUOTAS_IMPUTADAS_MOV` como parte de este change, o si lo da de alta él mismo al armar el
      reporte manualmente. Ya lo registró él mismo (`COD_METODO_WEBSERVICE 111741922`) -- ver 1.7.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): no aplica a este change -- no se toca ningún
      formulario ni UI de JK3, solo procedures de base de datos. Cuando el reporte quede armado y
      vinculado a un formulario (trabajo del desarrollador, potencialmente un change futuro), ese
      trabajo deberá agregar el spec de Playwright correspondiente.
- [x] 3.2 Verificación manual: comparar la salida combinada de `CONS_RECIBO_MOVIMIENTO_ENCAB` +
      `CUOTAS_IMPUTADAS_MOV` (tareas 2.1-2.3) campo a campo contra `Recibo.pdf` y, si es posible,
      contra una impresión real del Delphi del mismo comprobante -- requiere confirmación explícita
      del desarrollador antes de darlo por validado. Confirmado explícitamente por el desarrollador:
      todos los campos del mapeo contra `Recibo.pdf` quedaron cubiertos (incluye la corrección de
      1.8, Propuesta/Parcela/Manzana/Localidad).
