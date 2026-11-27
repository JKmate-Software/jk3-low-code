## Context

`PROC_ACT_CLIENTES_PRE_CONFIG (COD_CONFIGURACION INTEGER)` recorre los integrantes de `PRE_CONFIG_CLIENTE` de una solicitud y, según `COD_CLIENTE_EXISTENTE`, da de alta (`INSERT INTO CLIENTES`) o actualiza (`UPDATE CLIENTES`) el cliente, creando siempre un `DOMICILIOS` principal y uno laboral nuevos. Lo invoca solo `PROC_CONFIR_VENTA_PRE_CONFIG`, dentro de su transacción.

- `CLIENTES.NOMBRE` lo arma el trigger `TR_CLIENTES_NOMBRES` (BEFORE INSERT OR UPDATE) con `APELLIDO_SOLO`, `APELLIDO_MATERNO_SOLO`, `NOMBRE_SOLO` y `NOMBRE_SOLO_DOS`: lo que el SP asigna a `NOMBRE` se pisa. El fix del ticket es grabar las partes, no la concatenación.
- Versiones comparadas: DESARROLLO (vigente) y plenitud-test-viejo (ver proposal.md). Las diferencias y la decisión tomada en cada una se detallan abajo.
- Largos relevantes en DESARROLLO: `CLIENTES.APELLIDO_SOLO` 40, `NOMBRE_SOLO_DOS` 60, `APELLIDO_MATERNO_SOLO` 35; `DOMICILIOS.OBSERVACIONES` 35, `DIRECCION` 100, `PISO_DEPARTAMENTO` 20; campos de calle iguales en `PRE_CONFIG_CLIENTE` y `DOMICILIOS` (50/40/40/4/4/10/10).

## Goals / Non-Goals

**Goals:** una sola versión del SP con lo de ambas bases y el fix del ticket, misma firma, aplicable con `CREATE OR ALTER`.

**Non-Goals:** corregir datos históricos; tocar `TR_CLIENTES_NOMBRES`, `PROC_CONFIR_VENTA_PRE_CONFIG` o formularios; reescribir el SP con el patrón proxy por precompilador.

## Decisions

1. **Base DESARROLLO + bloques de Plenitud.** Se parte del fuente de DESARROLLO y se insertan: declaración y lectura de los 7 campos de calle (en ambas ramas), su grabado en `DOMICILIOS` y la división con o sin barrio del domicilio principal. Alternativa descartada: partir de Plenitud, que perdía el domicilio laboral y `PROC_GUARDAR_MENSCLI_AGREGADO`.

2. **Formato de `DIRECCION` de DESARROLLO** (decisión del desarrollador). En la rama de actualización sin barrio, que hoy inserta `:DIRECCION` sin asignar (NULL), se usa el mismo formato que con barrio.
   - **Texto del domicilio en la actualización:** se usa `COALESCE(NULLIF(TRIM(:DOMICILIO), ''), :OBSERVACIONES)`, tanto en `DOMICILIOS.OBSERVACIONES` como en `DIRECCION` (decisión del desarrollador, tras revisar los datos). DESARROLLO usaba `:OBSERVACIONES`, pero en `PRE_CONFIG_CLIENTE` esa columna casi nunca se carga (171 de 37330 filas en DESARROLLO, 0 de 386839 en plenitud-test-viejo) o trae basura ("0"). La dirección real viene en `DOMICILIO`, que es lo que ya usan el alta y la versión de Plenitud. `OBSERVACIONES` queda solo como respaldo si `DOMICILIO` viene vacío.

3. **Localidad.** Con barrio: localidad del barrio (como hoy). Sin barrio: `LOCALIDADES` por `COD_LOCALIDAD` (de Plenitud), en ambas ramas.

4. **Domicilio laboral por datos y no por macro** (opción A). Variable `TIENE_DATOS_LABORALES` calculada sobre los 5 campos, con `COALESCE(x,0) <> 0` para los enteros y `TRIM(COALESCE(x,'')) <> ''` para los textos. `TELEFONO_LABORAL` no cuenta: se graba en `CLIENTES`, no en `DOMICILIOS`. Alternativas descartadas: leer `CRMPIDELAB` con `PROC_GET_CONFIG_GENERAL_X_MACRO`. El SP no conoce la aplicación JK3 (en DESARROLLO la macro existe solo para la app 10) y no todos los flujos consultan la macro. El GEN de `GEN_DOMICILIOS` para el laboral se pide solo si hay datos.
   - Actualización: `COD_DOMICILIO_LABORAL = COALESCE(:COD_DOMICILIO_LABORAL, CLIENTES.COD_DOMICILIO_LABORAL)`, mismo criterio que los datos de mascota.
   - La rama de actualización pasa a leer los 5 campos laborales de `PRE_CONFIG_CLIENTE`. Hoy no los lee y arrastra los de la iteración anterior.

5. **Reinicio de variables por integrante.** Antes de cada `SELECT ... INTO` de lookups (`CALLE`, `BARRIO`, `LOCALIDAD` y sus pares laborales) se asigna NULL. En Firebird un `SELECT INTO` sin filas no modifica la variable, y hoy un integrante sin calle o barrio puede heredar los del anterior. Se reinician también `SEGUNDO_NOMBRE`/`SEGUNDO_APELLIDO` vía el propio SELECT de la fila (siempre devuelve una fila).

6. **Recortes defensivos.** `APELLIDO_SOLO = LEFT(:APELLIDO, 40)` en el alta (antes 20). `DOMICILIOS.OBSERVACIONES = LEFT(..., 35)` en los inserts donde se carga `DOMICILIO`/`OBSERVACIONES` (VARCHAR(100) en origen), así un texto largo no aborta la confirmación con "string truncation". `NOMBRE_SOLO_DOS` y `APELLIDO_MATERNO_SOLO` tienen el mismo largo en origen y destino.

7. **Convenciones.** Se agrega el encabezado `Nombre / Descripción / Última modificación`. No aplica el contrato `RESULTADO/MENSAJE_ERROR` porque lo invoca otro SP en la misma transacción. No se agrega `WHEN ANY` (convención de la casa). El script no lleva caracteres fuera de ISO8859_1 (`DDL_AUDITAR_DB`).

8. **Fuera: bloque `BAJA = 1` de Plenitud** (decisión del desarrollador). En Plenitud es código muerto (`:BAJA` nunca se carga) y no se reactiva.

## Risks / Trade-offs

- [Los flujos que confirman sin pedir datos laborales dejan de generar un domicilio laboral vacío y `CLIENTES.COD_DOMICILIO_LABORAL` queda NULL] → Revisar que las consultas que hacen JOIN a ese domicilio usen LEFT JOIN. Si aparece alguno con INNER JOIN, se trata aparte.
- [Cambio de comportamiento para todos los precompiladores (6 formularios consumidores)] → Riesgo MEDIO: la firma es igual y la verificación cubre alta, actualización y con o sin datos laborales.
- [En Plenitud no existe la categoría `1073741858` de `CAT_MENSAJE`: un integrante con `MENSAJE` hace fallar la confirmación por `FK_MENSAJES_CLIENTES2`] → Se apaga la macro `CRMOBSVEND` en Plenitud (app 10), que es lo único que habilita cargar `PRE_CONFIG_CLIENTE.MENSAJE` (`setObservacionesVendedor` en `modificarcontratos`). Si en el futuro se habilita, primero hay que cargar la categoría.
- [Plenitud no tiene `PROC_GUARDAR_MENSCLI_AGREGADO` y su `TR_CLIENTES_NOMBRES` es la versión anterior] → Este SP no se despliega allá sin llevar esos dos objetos antes. Queda en Impact como prerrequisito.

## Migration Plan

1. Respaldo del fuente actual en `db-scripts/pre_config_cliente/rollback/proc_act_clientes_pre_config-rollback.sql`.
2. `CREATE OR ALTER` desde `pendientes/proc_act_clientes_pre_config.sql`, aplicado por `jkmate-apply` con confirmación.
3. Rollback: aplicar el respaldo (es un `CREATE OR ALTER` con el cuerpo anterior).
