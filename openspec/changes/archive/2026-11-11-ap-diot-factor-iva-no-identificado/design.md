# Design

## Context

Ver proposal.md (Why). Estado actual en la base `tepic`:

- `PROC_EXPORTAR_DIOT(P_MES, P_ANIO)` agrupa por proveedor los renglones de
  `PROC_EXPORTAR_DIOT_BORRADOR` y suma todo el IVA en `V_IVA_ACREDITABLE`. Después delega el armado
  del renglón en `PRV_FORMATEAR_RENGLON_DIOT`, que pone `P_COL_22 = TRUNC(IVA)` solo si
  `P_COL_12 > 0`, y deja `P_COL_23` y `P_COL_36` en 0. Todas esas columnas son `INTEGER`.
- `PROC_EXPORTAR_DIOT_BORRADOR` devuelve `TIPO_IVA` = `CUENTAS_FONDOS.DESCRIPCION` de la cuenta de
  traslado. En tepic hay solo dos valores: `IVA IDENTIFICADO ACREDITABLE` (cuenta 13750) e
  `IVA NO IDENTIFICADO ACREDITABLE` (cuenta 13748). `TIPO_IVA` puede venir nulo si el renglón no
  tiene cuenta de traslado.
- Los 4 SP de DIOT no existen en DESARROLLO. `PRV_FORMATEAR_RENGLON_DIOT` solo lo usa
  `PROC_EXPORTAR_DIOT`.

## Goals / Non-Goals

**Goals:**
- Separar el IVA identificado del no identificado por proveedor y repartir el no identificado con
  `P_FACTOR`, con 2 decimales y sin perder centavos en el reparto.

**Non-Goals:**
- Tocar `PROC_EXPORTAR_DIOT_BORRADOR` ni los `PRV_*`.
- Cambiar otras columnas (12, 48, 50, 52) que siguen truncadas a entero.
- Pasar el cambio a tepic-prod.

## Decisions

**D1. Base destino: tepic local, por excepción.** Lo pidió el desarrollador porque los SP no existen
en DESARROLLO. El script vive en `db-scripts/exportar_diot/` como cualquier otro, pero `jkmate-apply`
no lo ejecuta con `firebird-desarrollo`. Hay dos caminos: lo corre el desarrollador a mano en
`E:\Bases\JARDINESTEPIC20261013.fdb`, o lo corre el agente con `firebird-clientes` (`base: "tepic"`)
**con el ok explícito del desarrollador sobre el script mostrado**. En ambos casos el encabezado del
aplicado dice `Base: tepic`. La migración al repositorio central (`jkmate-archive`) no aplica: el
DDL no pasó por DESARROLLO. Alternativa descartada: traer los 4 SP a DESARROLLO primero (más trabajo,
y el desarrollador lo descartó).

**D2. El reparto se calcula en `PROC_EXPORTAR_DIOT`, no en `PRV_FORMATEAR_RENGLON_DIOT`.** El FOR
agrupado suma dos acumuladores en lugar de uno:
- `V_IVA_IDENTIFICADO = SUM(IIF(TIPO_IVA IS DISTINCT FROM 'IVA NO IDENTIFICADO ACREDITABLE', IMPORTE_IVA, 0))`
  (con la misma condición `IMPORTE_IVA <> 0` de hoy);
- `V_IVA_NO_IDENTIFICADO = SUM(IIF(TIPO_IVA = 'IVA NO IDENTIFICADO ACREDITABLE', IMPORTE_IVA, 0))`.

El SP sigue llamando a `PRV_FORMATEAR_RENGLON_DIOT` igual que hoy (con `P_IVA_ACREDITABLE` = el
identificado) y después pisa `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` con los valores de 2
decimales. Alternativa descartada: cambiar la firma de `PRV_FORMATEAR_RENGLON_DIOT`, que hoy es igual
en tepic y tepic-prod. Sumaría un segundo objeto modificado, y sus columnas `INTEGER` obligarían a
cambiarle también los tipos.

**D3. Redondeo sin pérdida.** `P_COL_23 = ROUND(N * P_FACTOR, 2)` y `P_COL_36 = ROUND(N, 2) - P_COL_23`.
Se calcula la diferencia en vez de redondear `N * (1 - P_FACTOR)` por separado, para que 23 + 36
coincida siempre con el IVA redondeado.

**D4. Se mantiene la condición `VALOR_TOTAL_ACTOS_16 > 0`.** Hoy la columna 22 vale 0 si la columna 12
es 0, y se extiende igual a 23 y 36. Esta columna 12 suma la base de los dos tipos de IVA.

**D5. IVA con `TIPO_IVA` nulo o de otro valor → columna 22.** Mantiene el comportamiento actual (todo
el IVA iba a la 22). Solo lo que diga exactamente `IVA NO IDENTIFICADO ACREDITABLE` se reparte. Esto
es un supuesto, no una regla confirmada por el cliente: si el contador espera otra cosa, se corrige
en `jkmate-update`.

**D6. Validación de `P_FACTOR`.** Es un SP de dataset que llama un webservice, así que el contrato
`RESULTADO`/`MENSAJE_ERROR` no aplica (firebird-conventions). Se valida con la excepción nueva
`EX_DIOT_FACTOR_INVALIDO` ('El factor de IVA no identificado debe estar entre 0 y 1'): un factor nulo
o fuera de [0, 1] daría una columna 36 negativa o vacía. En tepic no hay excepciones genéricas `EX_*`
de negocio para reutilizar.

**D7. Tipos.** `P_FACTOR NUMERIC(18,4)` y salidas `NUMERIC(18,2)`, a pedido del usuario, en lugar del
`DECIMAL(18,3)` que sugiere la convención para montos: la DIOT usa 2 decimales.

**D8. Webservice.** `jk3-DESARROLLO` no puede tocar tepic. El desarrollador modifica el webservice
111741881 en el IDE JK3 (o Jk3App) conectado a tepic: parámetro `P_FACTOR` tipo `Numeric` y SSQL
`SELECT * FROM PROC_EXPORTAR_DIOT(@P_MES, @P_ANIO, @P_FACTOR)`. No se escribe con `INSERT`/`UPDATE`
directo sobre `METODOS_WEBSERVICES`/`PARAMS_METODOS_WEBSERV` porque los códigos y el versionado
(`COD_MODIFICACION`) los maneja el IDE.

## Risks / Trade-offs

- [Consumidores fuera de la base que esperan enteros o 2 parámetros] → Riesgo ALTO; no se encontró
  ninguno en tepic. Se verifica el webservice end-to-end (task 3.2).
- [`CREATE OR ALTER PROCEDURE` con cambio de tipo de salida] → Firebird lo permite porque ningún
  objeto depende de `PROC_EXPORTAR_DIOT` (verificado en `RDB$DEPENDENCIES`).
- [Comparación por texto de `TIPO_IVA`] → Si renombran la cuenta 13748, el IVA no identificado pasa a
  la columna 22 sin aviso. Se acepta por ahora porque `PROC_EXPORTAR_DIOT_BORRADOR` ya expone la
  descripción y no el código. Queda como mejora posible comparar por `COD_CUENTA`.
- [Divergencia con tepic-prod] → En prod el SP tiene otra versión. El pase a producción requiere este
  script más el webservice. Queda como seguimiento.

## Migration Plan

1. Respaldo del DDL actual (task 1.1).
2. Script en tepic (excepción + SP), según D1.
3. Webservice en el IDE.
4. Rollback: correr `rollback/proc_exportar_diot_factor_iva-rollback.sql` y volver el webservice a 2
   parámetros. La excepción nueva puede quedar, porque no molesta.
