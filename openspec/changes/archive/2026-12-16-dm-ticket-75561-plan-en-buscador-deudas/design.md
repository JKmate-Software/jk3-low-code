## Context

Ver proposal.md (Why). En `PROC_GET_DEUDAS_X_CLIE`, las tres ramas de `CUOTAS_PERIODICAS` (por configuración, cliente y
propuesta) leen `CR.DESCRIPCION` dos veces: una va a `DESCRIPCION` y la otra a `DESCRIPCION_CONTRATO`. En las ramas de
`CUOTAS`, `DESCRIPCION_CONTRATO` trae la descripción de `CONTRATOS`. El plan de un carnet de servicios sociales no
está en la cabecera (`CONFIG_CUOTAS_PERIODICAS`) sino en cada integrante: `CONFIG_CUOTA_PER_CLIENTES.COD_PLAN_SERVICIO`,
que graba `PROC_GUARDAR_CUOPER_DE_TEMPO` desde la generación de servicios sociales (111161007).

Restricciones:
- La versión vigente en DESARROLLO es la del script central 94 (macro `ESTREACORI`); hay que conservarla.
- El formulario `abm/imputyfacturacion` está tomado por otro desarrollador: el cambio no puede depender de tocarlo.
- `DESCRIPCION_CONTRATO` es `VARCHAR(50)` y `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` es `VARCHAR(80)`.

## Goals / Non-Goals

**Goals:**
- Que la columna que ya muestra el browser identifique el plan, sin tocar el formulario ni el browser.

**Non-Goals:**
- Cambiar `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION`, crear plantillas o corregir datos existentes.
- Mostrar el plan en otras pantallas (consulta de mostrador, generación de servicios sociales, comprobantes).
- Distinguir dos carnets del mismo plan de un mismo cliente: se siguen distinguiendo por el número de legajo.

## Decisions

**1. Reusar `DESCRIPCION_CONTRATO` en vez de agregar una columna "Plan".** Para los carnets de servicios sociales la
columna repite "Descripcion" y no aporta nada. Reusarla cambia solo la lógica interna (misma firma, riesgo MEDIO) y no
necesita tomar el browser ni el formulario. Alternativa: sumar un campo de salida `PLAN` y una columna en el browser
(riesgo BAJO en el SP, pero hay que tomar y modificar `getDeudasXClie`). Se descarta porque agrega una columna más a
una grilla que ya tiene una que sobra.

**2. Planes de los integrantes vigentes, sin repetir.** Subconsulta correlacionada por `CR.COD_CONFIGURACION`:
`LIST(DISTINCT TRIM(P.DESCRIPCION), ', ')` sobre `CONFIG_CUOTA_PER_CLIENTES CC` + `PLAN_SERVICIOS_SOCIALES P`, con
`CC.COD_PLAN_SERVICIO IS NOT NULL` y `(CC.FECHA_SALIDA IS NULL OR CC.FECHA_SALIDA > CURRENT_DATE)`. La vigencia sale del
campo explícito `FECHA_SALIDA`, que es el que marca la salida del integrante; no se infiere por otro criterio.
Alternativa: el plan del titular (`ORDEN` más bajo). Se descarta porque no hay un campo que marque el titular sin
ambigüedad, y la lista cubre el caso de un solo plan, que es el habitual.

**3. Recorte y respaldo.** `LIST` devuelve un BLOB de texto: se recorta con `SUBSTRING(... FROM 1 FOR 50)` y se
convierte con `CAST(... AS VARCHAR(50))`, para que una lista larga no dé error de truncamiento al asignarla. Sin
integrantes vigentes con plan, el agregado da `NULL` y `COALESCE(..., CR.DESCRIPCION)` conserva el comportamiento
anterior. Así, las cuotas periódicas que no son de servicios sociales, o las de otros clientes sin planes cargados, no
cambian.

**4. Convenciones (`firebird-conventions`).** Se actualiza el encabezado (`Nombre` / `Descripcion` / `Ultima
modificacion`). No se agrega contrato `RESULTADO`/`MENSAJE_ERROR` (es un SP de browser existente y cambiaría la firma),
ni cláusulas `WHEN`.

## Risks / Trade-offs

- [El procedimiento es compartido por todos los clientes] -> El respaldo con `COALESCE` deja igual lo que no tiene
  plan; para los carnets con plan, la columna pasa a mostrar información en vez de un duplicado.
- [Rendimiento: una subconsulta por fila] -> El browser trae pocas filas por cliente o propuesta y se filtra por
  `COD_CONFIGURACION`, que es parte de la clave de `CONFIG_CUOTA_PER_CLIENTES`. Se verifica el tiempo en la task de
  verificación.
- [Las bases de los clientes pueden tener otra versión] -> OMSA de prueba tiene la previa al script 94. Desplegar esta
  versión lleva también ese cambio, que sin `ESTREACORI` no altera nada. Antes de desplegar se compara el hash del
  fuente en la base destino.

## Migration Plan

1. Guardar el estado previo de DESARROLLO en `db-scripts/imputyfacturacion/rollback/`.
2. Aplicar `db-scripts/imputyfacturacion/pendientes/01-PROC_GET_DEUDAS_X_CLIE-plan-carnet.sql` en DESARROLLO (con
   confirmación, en `jkmate-apply`).
3. Al archivar, subir el DDL al repositorio central de migraciones.
4. Rollback: aplicar el script de `rollback/`, que es la versión del script 94.
