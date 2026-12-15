# Despliegue fl-tarea-7099-punitorio-gastos-en-cuota en Organización Martínez S.A.

Tarea JKmate #7099, ticket #75522. Lo aplica el desarrollador a mano en la base del cliente: estos scripts no pasan
por `db-scripts/` ni por `jkmate-apply`.

## Archivos

| Archivo | Qué es |
|---|---|
| `fl-7099-00-verificacion-previa.sql` | Solo `SELECT`. Firmas de los SP que se usan, excepción, quién llama a los SP del paquete, configuración de perfiles, macro `AGRCUOT` y uso de gastos de cobranza |
| `fl-7099-01a-dependencias-6768.sql` | Lo que `GENNC` necesita de la tarea #6768 y el cliente no tiene: excepción `EX_NC_DESC_SIN_CONCEPTOS`, `PRV_INS_DET_NC_DESC_PRORR` y `PROC_PROCESAR_PAGOS_YF_NCCUOTA` (10 entradas). Va antes del paquete |
| `fl-7099-01-paquete.sql` | `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_PROCESAR_PAGOS_YF_GENNC` y `PROC_PROCESAR_PAGOS_YF`, en ese orden, tal como están en DESARROLLO (PLENITEST) al 2026-12-03 |

## Pasos

1. Correr `fl-7099-00-verificacion-previa.sql` en la base del cliente.
   - Consulta 1: todas las filas en `OK`. Si alguna da `FALTA` o `DIFIERE`, no seguir: falta traer ese objeto
     (probablemente de las migraciones 32 o 38 de la tarea #6768) y hay que revisarlo antes.
   - Consulta 2: una fila (`EX_NC_DESC_SIN_CONCEPTOS`). Si no está, no seguir.
   - Consulta 3: solo `PROC_PROCESAR_PAGOS_YF` llamando a `DET_COMP` y a `GENNC`. Si aparece otro objeto, revisarlo:
     queda con la firma vieja.
   - Consulta 4: el perfil que usan para cobrar tiene que tener `GASTOS_MORATORIO > 0` (o el cajero elige "Cat.
     Cliente Moratorio" en pantalla). Si cobran gastos de cobranza (consulta 6), también `COD_ARTICULO_GASTOS_COBRANZA`;
     ese campo no se ve en la pantalla web de perfiles, se carga como dato.
   - Consulta 5: si `AGRCUOT` vale 1, avisar: el modo agrupado no se probó en PLENITEST.
2. Respaldar en el cliente los tres SP actuales (extraer el DDL de `PROC_PROCESAR_PAGOS_YF_DET_COMP`,
   `PROC_PROCESAR_PAGOS_YF_GENNC` y `PROC_PROCESAR_PAGOS_YF`) y guardarlos acá como
   `fl-7099-rollback-<SP>.sql`.
3. Correr `fl-7099-01a-dependencias-6768.sql` y después `fl-7099-01-paquete.sql`, cada uno completo (llevan su
   `SET TERM`). El primer intento sin el `01a` falló en `GENNC` con "Input parameter mismatch for procedure
   PROC_PROCESAR_PAGOS_YF_NCCUOTA": el cliente tenía la versión de `NCCUOTA` anterior a la #6768.
4. Probar un cobro de una cuota sin factura con punitorio: la cuota queda con `PUNITORIO` y la factura con la línea
   del gasto de moratorio.

## Rollback

Correr los tres respaldos del paso 2 en el orden inverso al paquete: YF, GENNC, DET_COMP.

## Qué no incluye

- La rama de nota de débito (`PROC_PROCESAR_PAGOS_YF_GENND`, `GENNDCOM`, interés prorrateado de Tepic): no cambia.
- Reportes de factura y recibo.
