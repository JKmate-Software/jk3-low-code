# Tasks

## 1. Base de datos (DESARROLLO)

Scripts en `db-scripts/estados_deudas/pendientes/`, aplicados en este orden con la confirmación de
`jkmate-apply` (un ok para el grupo).

- [x] 1.1 Verificar con `firebird-desarrollo` que `ESTADOS_DEUDAS` sigue sin `DIAS_VENCIDOS_DESDE`/`DIAS_VENCIDOS_HASTA` (`RDB$RELATION_FIELDS`) y que el respaldo `rollback/fl-72649-01-estados-deudas-rango-columnas-rollback.sql` describe ese estado; actualizarlo si cambió
- [x] 1.2 Aplicar `fl-72649-01-estados-deudas-rango-columnas.sql`; verificar que las dos columnas existen como `INTEGER` nullable y que las filas existentes quedaron con ambas en `NULL`
- [x] 1.3 Aplicar `fl-72649-02-ex-estado-deuda-rango-invalido.sql`; verificar `EX_ESTADO_DEUDA_RANGO_INVALIDO` en `RDB$EXCEPTIONS`
- [x] 1.4 Aplicar `fl-72649-03-estados-deudas-biu-rango.sql`; verificar `ESTADOS_DEUDAS_BIU_RANGO` activo en `RDB$TRIGGERS` con `POSITION` mayor que `CRE_ESTADOS_DEUDAS`
- [x] 1.5 Aplicar `fl-72649-04-prv-act-est-deu-config-dias.sql`; verificar que compila (`RDB$PROCEDURES`, `validBlr`)
- [x] 1.6 Aplicar `fl-72649-05-proc-act-est-deu-x-dias.sql`; verificar que compila y que `EXECUTE PROCEDURE PROC_ACT_EST_DEU_X_DIAS` en DESARROLLO sin rangos cargados devuelve `RESULTADO = 1`, `CANT_ACTUALIZADAS = 0`

## 2. Pruebas de la lógica en DESARROLLO

Fixture: `db-scripts/estados_deudas/datos-prueba/fl-72649-estados-deuda-prueba.sql` (descartable, con
limpieza al final del archivo).

- [x] 2.1 Cargar el fixture; verificar con la consulta "Ver las solicitudes de prueba" del archivo que hay 4 estados `PRUEBA 72649 ...` con rango y 3 solicitudes en `PRUEBA 72649 AL DIA` (0 días, 31-90 y más de 90)
- [x] 2.2 Validaciones del trigger (escenarios de "Validación del rango al guardar"), cada una con un `UPDATE` sobre un estado `PRUEBA 72649` que debe fallar con `EX_ESTADO_DEUDA_RANGO_INVALIDO` y su mensaje: HASTA sin DESDE, DESDE negativo, DESDE > HASTA, rango 25-60 solapado con `PRUEBA 72649 1 MES` (el mensaje lo nombra) y rango 120-150 solapado con `PRUEBA 72649 MOROSO` (sin tope); y un rango válido que se guarda. Verificar que ningún `UPDATE` rechazado quedó grabado
- [x] 2.3 Ejecutar `PROC_ACT_EST_DEU_X_DIAS` y medir el tiempo; verificar que `CANT_ACTUALIZADAS = 2`, que cada solicitud quedó en el estado de su rango (0 días sigue en AL DIA, 31-90 en `2 A 3 MESES`, más de 90 en `MOROSO`) y que ninguna solicitud fuera de las 3 cambió (conteo por `COD_ESTADO_DEUDA` antes y después)
- [x] 2.4 Volver a ejecutar `PROC_ACT_EST_DEU_X_DIAS`; verificar `CANT_ACTUALIZADAS = 0` (estado sin cambios no se reescribe)
- [x] 2.5 Estado manual: pasar una solicitud de prueba con atraso a ANULADO (2), ejecutar `PRV_ACT_EST_DEU_CONFIG_DIAS` con su código y verificar `ACTUALIZADA = 0` y estado sin cambiar; devolverla a `PRUEBA 72649 AL DIA`
- [x] 2.6 Hueco de rango: dejar `PRUEBA 72649 MOROSO` con rango 91-100, ejecutar `PRV_ACT_EST_DEU_CONFIG_DIAS` sobre la solicitud de más de 100 días (si tiene) y verificar que no cambia; restaurar 91 sin tope
- [x] 2.7 Vuelta a al día: pasar a `PRUEBA 72649 1 MES` la solicitud sin atraso, ejecutar el batch y verificar que vuelve a `PRUEBA 72649 AL DIA`

## 3. ABM `abm/estados_deudas` (COD_PROCESO_SISTEMA 1111111479)

- [x] 3.1 Tomar el formulario con `jkmate-form-checkout` (no está montado en esta instancia) y leer su `AGENTS.md`; verificar que aparece la carpeta en `JK3-ADA/Forms/`
- [x] 3.2 Antes de crear, consultar en BD los controles del proceso (incluidos inactivos) por si ya existe alguno con `CAMPO` `DIAS_VENCIDOS_DESDE`/`HASTA`; verificar que no hay duplicados
- [x] 3.3 `crear_control` x2: INPUT INT sin clase numérica, `CAMPO` `DIAS_VENCIDOS_DESDE` (etiqueta "Días vencidos desde") y `DIAS_VENCIDOS_HASTA` (etiqueta "Días vencidos hasta"), `RESPONSIVE` `col-md-3`, no obligatorios, en el contenedor de los demás campos del estado; renumerar `ORDEN` 1..n del contenedor con `modificar_control`
- [x] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando los IDs nuevos: `CAMPO`, tipo, `RESPONSIVE` y `ORDEN` correctos
- [x] 3.5 Prueba en el ABM (con el fixture cargado): abrir `PRUEBA 72649 2 A 3 MESES` y ver 31/90; cambiar a 25/60 y guardar: verificar que no guarda y qué mensaje muestra. Si muestra un error genérico en vez del texto de `EX_ESTADO_DEUDA_RANGO_INVALIDO`, parar y replanificar con `jkmate-update` (riesgo de design.md)
- [x] 3.6 Limpiar el fixture con el bloque LIMPIEZA del archivo; verificar que no quedan estados `PRUEBA 72649` ni solicitudes en ellos

## 4. Despliegue Zunda (documentación, sin ejecutar)

- [x] 4.1 Revisar `docs/despliegues/zunda/fl-72649-01-estados-deuda-zunda.sql` y `fl-72649-README.md` contra lo aplicado en DESARROLLO (nombres de objetos, columnas de `ESTADOS_DEUDAS` en Zunda, consulta previa); verificar contra la copia local de Zunda con `firebird-zunda` (solo `SELECT`) que la consulta previa del paso 3 del README corre y que `ESTADOS_DEUDAS` tiene las columnas que usa el INSERT

## 5. Testing automatizado (Playwright)

- [x] 5.1 `abm/estados_deudas` ya está en `playwright/formularios.json` (proceso `estados_deudas`): correr `npm test -- -g "estados_deudas"` desde la carpeta real y verificar que el smoke pasa con los controles nuevos

## Verificación manual

- [x] V.1 Desarrollador: en `abm/estados_deudas`, los dos campos se ven alineados con el resto y el mensaje de rango solapado es entendible (captura o descripción)
  - 2026-12-17, verificado por el agente a pedido del desarrollador (spec temporal de Playwright en PLENITEST, 1920 px): DESDE/HASTA quedan en la primera fila junto a `Estado`, a la misma altura y con el mismo alto de input. Rango 31-90 en el estado `2` (2007) guarda bien; 25-60 en el estado `5` (2009) no guarda y muestra "EX_ESTADO_DEUDA_RANGO_INVALIDO El rango de días vencidos se solapa con el del estado 2.", seguido del rastro de Firebird (`At trigger ... At procedure 'SIS_ACTJK3_REGISTRO' ...`) que agrega la plataforma. Rangos de prueba removidos (ninguna fila de `ESTADOS_DEUDAS` con rango).

## Workflow follow-up

- En Zunda (desarrollador): migración, envío de `abm/estados_deudas`, script de configuración y tarea programada según `docs/despliegues/zunda/fl-72649-README.md`.
- Mensaje de cierre del ticket: avisar que unas 124 solicitudes van a dejar de figurar AL DIA en la primera corrida (dato de la copia local) y qué significa cada estado nuevo.
- Archivar con `jkmate-archive` (sube los DDL al repositorio central de migraciones).
