## 1. Stored procedure

- [x] 1.1 Respaldo `db-scripts/reasignar_articulos/rollback/proc-gene-ordenes-serv-sep-neto-cantidad-rollback.sql`
  con el cuerpo vigente de `PROC_GENE_ORDENES_SERV_SEP_JK3` (`extract_ddl` de `jk3-DESARROLLO`, versión con
  autorización automática del 2026-12-03). Se verifica cuando el archivo existe y su cuerpo coincide con
  `extract_ddl` justo antes de aplicar 1.2 (si difiere, se vuelve a extraer y se revisa que el script de 1.2
  parta de esa versión).
- [x] 1.2 `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3` de
  `db-scripts/reasignar_articulos/pendientes/proc-gene-ordenes-serv-sep-neto-cantidad.sql`: neto de renglón
  `PRECIO × CANTIDAD` y cabecera = suma de renglones, `CANTIDAD NUMERIC(18,3)`, validaciones previas y
  `RESULTADO`/`MENSAJE_ERROR` al final de los campos de salida, sin `WHEN ANY`. Se verifica con `extract_ddl`
  (aparecen `NETO_RENGLON`, `RESULTADO`, `MENSAJE_ERROR` y se conserva la lógica de `AUTORIZA_AUTOMATICO`) y con
  `consultar_webservice_por_nombre("Insertar_Orden_Serv_Sep")` (sigue siendo `select *` sobre el SP, sin cambios).

## 2. Evento del formulario

- [x] 2.1 Tener `reasignar_articulos` (100385023) tomado en esta instancia: hoy lo tiene APELAEZ. Coordinar que
  lo envíe y luego solicitarlo/tomarlo con `jkmate-form-checkout` (o acordar que él aplique 2.2). Se verifica
  con `buscar_formulario_vcs("reasignar_articulos")` (`TOMADO_POR` = este desarrollador) y la carpeta
  `JK3-ADA/Forms/100385023-reasignar_articulos/` montada.
- [x] 2.2 En `eventos/100385023-100381505-CONTROL_FORM_100381505_CLICK.js`, en el callback de éxito de
  `Insertar_Orden_Serv_Sep`: llamar `cargarGrid()`; si `resultados.length > 0 && resultados[0].RESULTADO == 0`,
  `BSAlert(resultados[0].MENSAJE_ERROR)`; si no, el aviso actual con los `NRO_COMPROBANTE`. Comentario con fecha
  y ticket. Escribir el código completo y releerlo en frío contra el original (sin pérdida de código fuera
  del callback).
- [x] 2.3 `compilar_y_previsualizar` del formulario hasta `exitoso: true`.

## 3. Verificación integrada (DESARROLLO)

- [x] 3.1 (Validado en el cliente, Plenitud test.) Con un servicio de sepelio con un proveedor y artículos de cantidad 2 y 1, generar la orden desde
  Guardar Cambios y verificar con
  `SELECT D.CANTIDAD, D.IMPORTE, D.NETO, C.NETO FROM DET_COMPROBANTES_PROVEEDORES D JOIN COMPROBANTES_PROVEEDORES C ON C.COD_COMPROBANTE_PROVEEDOR = D.COD_COMPROBANTE_PROVEEDOR WHERE D.COD_COMPROBANTE_PROVEEDOR = <nuevo>`
  que `NETO = IMPORTE × CANTIDAD` por renglón y la cabecera es la suma. Datos de prueba, si hacen falta, en
  `db-scripts/reasignar_articulos/datos-prueba/` con el ok del desarrollador.
- [x] 3.2 (Validado en el cliente, Plenitud test.) Llamar al SP para un servicio sin renglones pendientes y con un talonario inexistente
  (`SELECT RESULTADO, MENSAJE_ERROR FROM PROC_GENE_ORDENES_SERV_SEP_JK3(...)` dentro de una transacción que se
  descarta) y verificar `RESULTADO = 0`, el mensaje y que no aparecen filas nuevas en `COMPROBANTES_PROVEEDORES`.
- [x] 3.3 (Validado en el cliente, Plenitud test.) Con un renglón pendiente sin `PRECIO_COSTO` y otro proveedor con renglones válidos, presionar
  Guardar Cambios: se muestra el mensaje del SP con el artículo y no se genera ninguna orden (tampoco la del
  otro proveedor).

## Testing automatizado (Playwright)

- `reasignar_articulos` ya está en `playwright/formularios.json`: el smoke genérico confirma que el formulario
  sigue abriendo y compilando (`npm test -- -g "reasignar_articulos"`). No hace falta un spec puntual: el
  cálculo y las validaciones quedan cubiertos por 3.1–3.3.

## Workflow follow-up

- Desplegar en Plenitud el SP y el formulario juntos (el evento viejo no lee `RESULTADO`).
- Las OC ya generadas con el neto mal (en plenitud-test: 94635, 96776, 97542) quedan fuera de alcance.
