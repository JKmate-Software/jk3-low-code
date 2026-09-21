## Context

Ver proposal.md - Why. Los datos fuente están en `HIST_ARTICULOS_ADQUIRIDOS`. Medido en la base real (query_database, 115.877 filas): `COD_PROPUESTA` está 100% NULL, `COD_PROPUESTA_USO` solo existe en bajas (17.378 de 33.336), y `OBSERVACION` es NULL en el 29% de las bajas. Estos tres hechos son los que fuerzan los desvíos respecto del Delphi documentados abajo.

Ya existen `PROC_SERV_ADQUIRIDOS`/`PROC_SERV_ADQUIRIDOS_UTIL` (webservices `servAdquiridos`/`servAdquiridosUtil`) sobre la misma tabla, compartidos por 3 consumidores (`abm/consultageneralxcliente`, `abm/frame_buscadorclientes`, `abm/emisionlistadocargos`), verificado con `JKMT_DONDE_SE_USA`. Se revisó su DDL: son procedures de solo consulta, sin contrato `RESULTADO`/`MENSAJE_ERROR`, con parámetros sin prefijo `P_` (`PROC_SERV_ADQUIRIDOS(COD_CLIENTE INTEGER)`).

## Goals / Non-Goals

**Goals:**
- Dos stored procedures nuevos, aislados, que no toquen ni tengan riesgo sobre los 3 consumidores existentes.
- Mismo estilo de contrato que los SP hermanos ya existentes sobre la misma tabla (consistencia dentro de la familia de objetos de "servicios adquiridos").

**Non-Goals:**
- No se busca generalizar ni parametrizar los SP existentes para cubrir este caso nuevo (ver proposal.md - Impact: se crean SP dedicados, precisamente para no tocarlos).
- No se busca deduplicar filas cuando un mismo consumo aparece en ambas ramas del UNION de "utilizados" — se prioriza la fidelidad al comportamiento del Delphi.

## Decisions

**Sin contrato RESULTADO/MENSAJE_ERROR, parámetros sin prefijo `P_`.** La convención general de `firebird-conventions` pide ese contrato para SPs invocados directamente por la app externa, y prefijo `P_` en parámetros. Se decide no aplicarlo acá y seguir en cambio el patrón real ya usado por `PROC_SERV_ADQUIRIDOS`/`PROC_SERV_ADQUIRIDOS_UTIL` (mismo dominio de datos, mismo tipo de consumo: webservice `DATASET_SQL` que alimenta una grilla de solo lectura, sin operación de negocio que pueda fallar más allá de un error de SQL). Alternativa considerada: aplicar el contrato estándar igual, por apego a la convención general — se descarta porque introduciría una inconsistencia de estilo entre dos pares de SP que conviven en el mismo formulario y leen la misma tabla, sin ningún beneficio (no hay "éxito/error de negocio" que señalizar en una consulta de solo lectura).

**Grilla "disponibles" solo rama cliente, sin parámetro de propuesta.** `COD_PROPUESTA` está NULL en el 100% de las filas de la base real, así que una rama UNION por propuesta (como hace el Delphi) no devolvería nunca una fila y solo agregaría complejidad sin comportamiento observable. Alternativa considerada: replicar igual el UNION del Delphi por fidelidad estructural — se descarta porque especificar un `RETURNS`/UNION que jamás aporta filas no es testeable ni tiene valor.

**`COALESCE(HA.OBSERVACION, '')` en `RESERVADO_A` de la grilla "utilizados".** El Delphi concatena `'OBS: ' || HA.OBSERVACION || ' CLI: ' || P.NOMBRE` sin COALESCE; en Firebird cualquier concatenación con NULL da NULL, así que el 29% de las bajas (`OBSERVACION` NULL) mostrarían la columna completamente vacía, perdiendo también el nombre del cliente que sí está disponible. Se antepone el dato disponible (`CLI:`/`PROP:`) y se envuelve solo `OBSERVACION` en COALESCE, para no perder información que la base sí tiene. Alternativa considerada: replicar el Delphi tal cual (fidelidad total) — se descarta porque reproduciría un defecto de datos vacíos evitable con un cambio mínimo y sin efecto sobre ningún consumidor existente (el SP es nuevo).

**UNION con dos filas cuando el mismo consumo cae en ambas ramas (no deduplicar).** Fidelidad al comportamiento del Delphi: un servicio comprado por el cliente X y consumido en la propuesta Y, consultado con X y Y, debe listarse una vez como `CLI:` y otra como `PROP:`, porque son dos perspectivas distintas del mismo dato (ver spec `consultageneralcliente/servicios-utilizados-cliente` - Requirement "Consulta de servicios utilizados por cliente y propuesta").

**SP nuevos y dedicados en vez de extender los existentes.** `PROC_SERV_ADQUIRIDOS`/`PROC_SERV_ADQUIRIDOS_UTIL` tienen 3 consumidores verificados con `JKMT_DONDE_SE_USA`. Modificarlos (agregar parámetro de propuesta, cambiar columnas) sería riesgo ALTO para esos 3 consumidores según la matriz de riesgo del flujo de propuesta. Crear SP dedicados es riesgo cero porque no hay consumidores previos.

**`ALTER TABLE HIST_ARTICULOS_ADQUIRIDOS ADD COD_PROPUESTA_USO INTEGER` (descubierto durante la implementación).** Las mediciones de este documento (`COD_PROPUESTA_USO` en 17.378 de 33.336 bajas) se hicieron contra la base de otro cliente; en esta instancia (futuronuevo64) la columna no existe todavía — confirmado con `RDB$RELATION_FIELDS`/`query_database` y con el desarrollador, que aportó el `CREATE TABLE` de una base donde sí existe (tipo `T_CLAVE_UNICA`, equivalente a `INTEGER` acá, igual que `COD_PROPUESTA` en la misma tabla). Sin esta columna, `PROC_GET_SERV_UTIL_X_CLI_PROP` no puede resolver la rama de propuesta que pide el Requirement "Consulta de servicios utilizados por cliente y propuesta". Se agrega como `ALTER TABLE` aditivo (no toca ninguna columna existente) con FK a `PROPUESTA(COD_PROPUESTA)`, mismo patrón que la FK ya existente de `COD_PROPUESTA` (`FK_HIST_ARTICULOS_ADQUI_182`), en el mismo script pendiente de la task 1.1. Confirmado explícitamente con el desarrollador antes de escribirlo.

## Risks / Trade-offs

- [La grilla de "disponibles" nunca va a mostrar la rama de propuesta que sí tiene el Delphi, porque `COD_PROPUESTA` no está poblado en la base] → Comunicar explícitamente al usuario funcional antes de cerrar la tarea (ver proposal.md - riesgo ya señalado en la tarea JKmate #6044 original); no es un bug de esta implementación, es una limitación de los datos existentes.
- [Bug preexistente de `PROC_SERV_ADQUIRIDOS` (columnas `INTO` cruzadas) podría confundirse con un problema de los SP nuevos si se comparan visualmente] → Fuera de alcance (ver proposal.md - Impact), documentado acá para que quede explícito que los SP nuevos no lo heredan (son código nuevo, no reusan el `SELECT` existente).
