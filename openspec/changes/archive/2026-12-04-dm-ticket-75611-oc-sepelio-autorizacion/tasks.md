## 1. Stored procedure

- [x] 1.1 Respaldo `db-scripts/reasignar_articulos/rollback/proc-gene-ordenes-serv-sep-autoriza-rollback.sql`
  con el cuerpo actual de `PROC_GENE_ORDENES_SERV_SEP_JK3` (`extract_ddl` de `jk3-DESARROLLO`). Se verifica
  cuando el archivo existe y su cuerpo coincide con `extract_ddl` justo antes de aplicar 1.2 (si difiere,
  se vuelve a extraer y se revisa que el script de 1.2 parta de esa versión).
- [x] 1.2 `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3` de
  `db-scripts/reasignar_articulos/pendientes/proc-gene-ordenes-serv-sep-autoriza.sql` (misma firma): lee
  `ESTACIONES_PROCESO_EJECUTA.AUTORIZA_AUTOMATICO` del usuario para el proceso inicial y la sucursal del
  servicio; con la marca, graba `COD_USUARIO_AUTORIZO`/`FECHA_HORA_AUTORIZO` en cada renglón y registra en
  `CIRCUITO_PROCESO_HISTORIAL` el paso siguiente si es `ES_PROCESO_AUTORIZACION = 1`. Se verifica con
  `extract_ddl` (aparecen las variables `AUTORIZA_AUTOMATICO`/`COD_PROCESO_AUTORIZA` y las columnas en el
  `INSERT` de renglones) y con `SELECT * FROM JKMT_DONDE_SE_USA('PROC_GENE_ORDENES_SERV_SEP_JK3', NULL, NULL, NULL)`
  (solo `Insertar_Orden_Serv_Sep` como consumidor).

## 2. Verificación integrada (DESARROLLO)

> **Pendiente (2026-12-04, archivado sin estas pruebas por decisión del desarrollador):** 2.1–2.3 quedan
> para analizar más adelante con datos nuevos (órdenes generadas desde `reasignar_articulos` después del
> despliegue del SP). En Plenitud ya se corrieron los datos: las 270 OC del circuito 27 quedaron autorizadas.

- [ ] 2.1 Con un usuario que tenga `AUTORIZA_AUTOMATICO = 1` en el proceso inicial de un circuito sin paso
  de autorización y la sucursal del servicio, generar una orden desde `reasignar_articulos` (Guardar Cambios)
  y verificar con
  `SELECT D.COD_USUARIO_AUTORIZO, D.FECHA_HORA_AUTORIZO FROM DET_COMPROBANTES_PROVEEDORES D WHERE D.COD_COMPROBANTE_PROVEEDOR = <nuevo>`
  que todos los renglones quedan autorizados por ese usuario, y que el historial tiene solo el paso inicial.
  Si en DESARROLLO no existe un circuito así, se arma con los datos de prueba que confirme el desarrollador.
- [ ] 2.2 Con un circuito cuyo paso siguiente es de autorización (como el 37 de Plenitud: 30 → 31 → 32) y
  el mismo usuario con la marca, verificar que `CIRCUITO_PROCESO_HISTORIAL` de la orden tiene el paso inicial
  y el de autorización, ambos con su `COD_USUARIO`.
- [ ] 2.3 Con un usuario sin la marca (o con `AUTORIZA_AUTOMATICO = 0`), verificar que los renglones quedan
  con `COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO` nulos y el historial solo con el paso inicial.

## Testing automatizado (Playwright)

- `reasignar_articulos` ya está en `playwright/formularios.json`: el smoke genérico confirma que el
  formulario sigue abriendo (`npm test -- -g "reasignar_articulos"`). No hace falta un spec puntual: el
  formulario no cambia, y la autorización de los renglones queda cubierta por 2.1–2.3.

## Workflow follow-up

- Desplegar el SP en Plenitud por el circuito habitual y volver a correr
  `docs/despliegues/plenitud/dm-ticket-75611-autorizar-oc-servicios-sepelio.sql` para las órdenes generadas
  antes del despliegue (es idempotente).
- Confirmar con el cliente que en el circuito 37 está bien que las órdenes de sepelio queden autorizadas
  solas para quienes tienen la autorización automática en el proceso 30.
