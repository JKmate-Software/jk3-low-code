## 1. Respaldo (antes de cualquier cambio de BD)

- [ ] 1.1 Confirmar que `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-sync-plan-categoria-rollback.sql`
  sigue siendo la versión vigente de `PROC_SYNC_PRE_CONFIG_CUOTAS` en DESARROLLO: volver a extraerla
  con `extract_ddl` (jk3-DESARROLLO) y compararla con el archivo. Si cambió, regenerar el respaldo y
  rehacer el script de la task 2.1 sobre la versión nueva. Verificación: comparación sin diferencias
  en el cuerpo del SP.

## 2. Base de datos (DESARROLLO)

- [ ] 2.1 `PROC_SYNC_PRE_CONFIG_CUOTAS` (misma firma): el integrante nuevo se inserta en
  `CONFIG_CUOTA_PER_CLI_TEMP` con un plan de su `COD_CATEGORIA_AFILIADO` en
  `PLAN_SERV_SOC_CAT_AFILIADO` (primero los vigentes según `PLAN_SERVICIOS_SOCIALES`, si no uno
  vencido, desempate por `COD_PLAN_SERVICIO_SOCIAL`) y, si la categoría no tiene, con el plan por
  defecto; el plan por defecto se toma con `ORDER BY ORDEN`. Script:
  `db-scripts/100841137-modificarcontratos/pendientes/dm-ticket-72610-proc-sync-plan-categoria.sql`.
  Verificación: el SP compila y `RDB$PROCEDURE_SOURCE` contiene `PLAN_SERV_SOC_CAT_AFILIADO` y
  `COD_PLAN_INTEGRANTE` (consulta por `query_database` de jk3, ver memoria del filtro de firebird).

## 3. Verificación de datos en DESARROLLO (solo SELECT)

- [ ] 3.1 Después del caso 4.2, en la solicitud usada: la fila nueva del integrante de categoría 45
  MASCOTA en `CONFIG_CUOTA_PER_CLI_TEMP` tiene `COD_PLAN_SERVICIO` 26 (único plan de esa categoría
  en `PLAN_SERV_SOC_CAT_AFILIADO` de DESARROLLO, vencido: cubre el escenario "todos sus planes
  vencidos") y la del integrante humano agregado tiene el plan del integrante de `ORDEN` 1. Las
  filas que ya existían no cambiaron de plan ni de importe (comparar con un `SELECT` previo).
  El escenario "un plan vigente y otro vencido" se verificó en la propuesta con un `SELECT`
  equivalente al del SP (no hay en DESARROLLO una categoría con dos planes y no se agregan datos
  de configuración para probarlo).
- [ ] 3.2 Recotización: con ok del desarrollador, correr `JKMT_EVAL_CONFIG(<cod_configuracion>)` (en
  DESARROLLO `jkmtEvalConfigAgregado` es un stub por `PRJ_FUTURO`) y confirmar que el integrante
  mascota toma el importe de su plan y que `TOTAL_IMPORTE_CONFIG_TEMP` lo suma.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `modificarcontratos`, `crm_paso2` y `crm_cotizar_ss` ya
  están en `playwright/formularios.json`; el smoke genérico los cubre (no hay spec que escribir).
  Correr `npm test -- -g "modificarcontratos"`, `npm test -- -g "crm_paso2"` y
  `npm test -- -g "crm_cotizar_ss"` (toolchain externo, ver `playwright/README.md`; nunca
  `npm install` dentro de `playwright/`). Es smoke: no valida el plan ni el total.
- [ ] 4.2 Testing con Claude in Chrome (o manual del desarrollador): en `100841137-modificarcontratos`
  con una solicitud pre-auditoría de DESARROLLO (por ejemplo `?cod_configuracion=650968`), agregar
  con `btnGuardar` un integrante de parentesco Mascota (categoría 45) y otro humano (hijo o cónyuge).
  Confirmar el mensaje "Datos actualizados correctamente", que ambos aparecen en
  `GRILLABENEFICIARIOS` después del refresco y luego verificar los datos con 3.1 y 3.2. Darlos de baja
  al terminar y confirmar que se borran de `CONFIG_CUOTA_PER_CLI_TEMP`.
- [ ] 4.3 Testing con Claude in Chrome (o manual): en `1002011660-crm_paso2`, una cotización nueva
  con una mascota; después de `btnCotizar`, confirmar que los planes de todos los integrantes son los
  mismos que antes del cambio (la mascota con el plan de su categoría, desde el alta) y que el monto
  no cambia.
- [ ] 4.4 Verificación manual: el desarrollador migra el SP a plenitud-test y confirma (con captura)
  que, en una solicitud pre-auditoría de Modificar contratos (como la 727803 del cliente), una
  mascota PLENIPET agregada queda con plan 201 en `CONFIG_CUOTA_PER_CLI_TEMP`, con el importe de
  PLENIPET y no el de un humano, y que el total de la solicitud lo refleja.
