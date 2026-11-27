## 1. Respaldo previo

- [x] 1.1 Extraer el fuente vigente de `PROC_ACT_CLIENTES_PRE_CONFIG` en DESARROLLO a `db-scripts/pre_config_cliente/rollback/proc_act_clientes_pre_config-rollback.sql` como `CREATE OR ALTER PROCEDURE ... (COD_CONFIGURACION INTEGER)` envuelto en `SET TERM ^ ;`, con el texto exacto de `RDB$PROCEDURE_SOURCE` (`SELECT` por `firebird-desarrollo`) o con `extract_ddl` de `jk3-DESARROLLO`. Verificar que el archivo contenga `PROC_GUARDAR_MENSCLI_AGREGADO` y `COD_DOMICILIO_LABORAL = GEN_ID` y que no haya caracteres por encima de U+00FF.

## 2. SP unificado

- [x] 2.1 Revisar `db-scripts/pre_config_cliente/pendientes/proc_act_clientes_pre_config.sql` contra los dos fuentes (DESARROLLO y plenitud-test-viejo): debe tener los campos de calle, el domicilio con o sin barrio, el domicilio laboral condicionado por `TIENE_DATOS_LABORALES`, `NOMBRE_SOLO_DOS`/`APELLIDO_MATERNO_SOLO` en el `INSERT INTO CLIENTES`, `LEFT(:APELLIDO,40)` y `PROC_GUARDAR_MENSCLI_AGREGADO`, y no debe tener `ALERTA VIGENCIA EXEPAZ`. Verificación: lectura en frío del archivo con esos puntos tildados.
- [x] 2.2 Aplicar el script en DESARROLLO (flujo de `jkmate-apply`, con confirmación del programador junto con el rollback de 1.1). Verificar que `RDB$PROCEDURE_SOURCE` contenga `TIENE_DATOS_LABORALES` y que `RDB$PROCEDURE_PARAMETERS` siga teniendo un único parámetro de entrada `COD_CONFIGURACION`.
- [x] 2.3 Ajuste: en la rama de actualización, el domicilio principal usa `COALESCE(NULLIF(TRIM(:DOMICILIO), ''), :OBSERVACIONES)` en lugar de `:OBSERVACIONES`. Respaldo previo (versión aplicada en 2.2) en `db-scripts/pre_config_cliente/rollback/proc_act_clientes_pre_config-domicilio-rollback.sql`; script en `db-scripts/pre_config_cliente/pendientes/proc_act_clientes_pre_config-domicilio.sql`, aplicado con confirmación del programador. Verificar que `RDB$PROCEDURE_SOURCE` contenga `NULLIF(TRIM(:DOMICILIO)` y que la firma siga siendo `COD_CONFIGURACION`.
- [x] 2.4 Migración: reaplicar `PROC_GUARDAR_MENSCLI_AGREGADO` sin cambios de lógica (`db-scripts/pre_config_cliente/pendientes/proc_guardar_menscli_agregado.sql`, respaldo idéntico en `rollback/`) para que tenga fila en `DB_AUDITORIA_CAMBIOS` y viaje en la migración junto con `PROC_ACT_CLIENTES_PRE_CONFIG`, que lo invoca (no tenía filas: es anterior al trigger de auditoría). Aplicado con confirmación; fuente verificado (936 caracteres, misma firma); fila 1528 adoptada.

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 Alta con las cuatro partes: confirmar desde `abm/crm_paso6` una solicitud con un integrante nuevo que tenga segundo nombre y apellido materno. Verificar con `SELECT NOMBRE, NOMBRE_SOLO, NOMBRE_SOLO_DOS, APELLIDO_SOLO, APELLIDO_MATERNO_SOLO FROM CLIENTES WHERE COD_CLIENTE = <nuevo>` que `NOMBRE` tenga las cuatro partes.
- [x] 3.2 Domicilio laboral: con la misma confirmación (sin datos laborales, macro `CRMPIDELAB` en 0 para la app), verificar que `CLIENTES.COD_DOMICILIO_LABORAL` quede NULL. Repetir con un integrante con datos laborales y verificar que se cree el `DOMICILIOS` laboral con esos datos.
- [x] 3.3 Actualización de cliente existente: confirmar desde `abm/modificarcontratos` un integrante existente sin barrio y sin datos laborales. Verificar que el nuevo `DOMICILIOS` principal tenga `COD_LOCALIDAD` y `DIRECCION` no nula, y que `CLIENTES.COD_DOMICILIO_LABORAL` conserve el valor previo.
- [x] 3.4 Campos de calle: con un integrante que traiga `TIPO_CALLE`/`CALLE_1`/`LETRA_CALLE_1` en `PRE_CONFIG_CLIENTE`, verificar esos valores en su `DOMICILIOS` principal.
- [x] 3.5 Regresión: verificar que un agregado con `PRE_CONFIG_CLIENTE.MENSAJE` siga generando el mensaje al titular y que una solicitud con mascota siga dejando `CLIENTES.ES_MASCOTA = 1`.

**Resultado de la verificación (2026-11-27):** se ejecutó `PROC_ACT_CLIENTES_PRE_CONFIG` (versión aplicada en 2.3, que el desarrollador aplicó a mano también en plenitud-test) sobre la solicitud 727782 de plenitud-test, dentro de `EXECUTE BLOCK` que termina con una excepción para revertir todo (verificado: no quedó nada grabado; solo avanzaron `GEN_CLIENTES` y `GEN_DOMICILIOS`).
- 3.1: `NOMBRE = 'LOPEZ PEREZ JORGE MARCOS'`, con las 4 partes.
- 3.2: sin datos laborales, `COD_DOMICILIO_LABORAL` NULL; con datos laborales, se crea el domicilio laboral con esos datos.
- 3.3: cliente existente 7530919 sin barrio: `COD_LOCALIDAD` cargado, `OBSERVACIONES`/`DIRECCION` toman `DOMICILIO` (y `OBSERVACIONES` como respaldo si viene vacío); conserva el domicilio laboral 4490467.
- 3.4: `TIPO_CALLE`/`CALLE_1`/`CALLE_2`/`LETRA_CALLE_1` copiados.
- 3.5: mascota OK (`ES_MASCOTA = 1`). Mensaje de agregado: en Plenitud falla la FK `FK_MENSAJES_CLIENTES2` porque no existe la categoría `1073741858` en `CAT_MENSAJE`. Decisión del desarrollador: apagar la macro `CRMOBSVEND` en Plenitud (app 10), único camino que graba `PRE_CONFIG_CLIENTE.MENSAJE` (`setObservacionesVendedor` desde `modificarcontratos`). En DESARROLLO la categoría existe.

## Testing automatizado (Playwright)

Formularios consumidores ya incluidos en `playwright/formularios.json`, cubiertos por el smoke genérico: `crm_paso6`, `vss_paso5`, `sf_paso6`, `cotizador_paso_4`, `modificarcontratos`, `AutorizarVentaTemporal`. Comando: `npm test -- -g "crm_paso6"` (idem para cada uno). No hace falta un spec nuevo: el cambio es solo de base y el smoke no ejercita la confirmación.

## Verificación manual

Los puntos 3.1 a 3.5 requieren confirmar una solicitud real contra DESARROLLO. Cada uno necesita la confirmación del desarrollador, con captura o con el resultado de las consultas indicadas.
