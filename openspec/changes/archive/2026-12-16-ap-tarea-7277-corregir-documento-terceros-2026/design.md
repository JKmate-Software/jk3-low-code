# Design

## Context

Ver el motivo y el alcance en proposal.md. Lo que condiciona la solución:

- El documento está copiado en cada línea: `DET_ASIENTOS.NRO_DOCUMENTO_CALC` y `DET_MOVIMIENTOS_FONDOS.NRO_DOCUMENTO`, con el
  nombre en `TERCERO`. El de la factura está en `COMPROBANTES.NRO_DOCUMENTO` y `COMPROBANTES.CLIENTE`.
- La factura llega a su asiento por `ASIENTOS_MODULOS`. El recibo llega a la factura por `CUOTAS_PERIODICAS` o `CUOTAS`.
- El XML enviado a la DIAN no se guarda. `COMPROBANTES.NRO_DOCUMENTO` es la mejor referencia disponible.
- `DET_ASIENTOS` no tiene triggers activos de modificación. El de `DET_MOVIMIENTOS_FONDOS` solo actúa si se vacía el
  cliente, proveedor o empleado, que no se tocan.
- plenitud-prod admite escritura directa hasta el 31/12/2026. Cada ejecución requiere igual el ok del desarrollador.

## Goals / Non-Goals

**Goals:**

- Que se pueda revisar línea por línea qué va a cambiar antes de escribir.
- Que se aplique todo o nada, y que se pueda revertir.

**Non-Goals:**

- Un proceso reutilizable. Los scripts son para esta única corrección.

## Decisions

### D1. Plan en una tabla, aplicado en un solo bloque

`TMP_75757_DOC_CORR` guarda por línea el valor anterior y el nuevo. El script 03 recorre esa tabla en un `EXECUTE BLOCK` y
falla si la cantidad no es la revisada (652) o si una línea cambió desde la carga. Al fallar, Firebird deshace todo el bloque.

Alternativa descartada: `UPDATE` directos con las reglas en el `WHERE`. No dejan revisar antes, y al ser una transacción por
sentencia podrían quedar aplicados a medias.

### D2. Solo las líneas con el mismo documento equivocado que la 13050501

En cada asiento se cambian las líneas cuyo documento es el mismo que el equivocado de la 13050501, en cuentas que llevan
tercero. Así se corrigen ingresos e IVA, y no se tocan bancos (sin documento) ni 13802002, que lleva el de la entidad
recaudadora. En el movimiento de fondos se aplica la misma regla.

Alternativa descartada: cambiar solo la 13050501. El ingreso de la factura quedaría con un tercero distinto al informado.

### D3. Exclusiones por regla, no por lista

El script 02 excluye por condición: fecha del asiento 01/01/2026, recibo que paga algún comprobante de 2025 y documento que no
sea un número de 4 o más dígitos. La única excepción por número es M-0012-00526857. Si se decide incluir un caso, se cambia la
condición y se actualizan las cantidades esperadas.

La regla no contempló los recibos que pagan facturas de documentos distintos: en 3 casos reemplazó un documento correcto. Se
revirtieron con el script 06, y el plan aplicado quedó en 643 líneas.

### D4. El documento se copia tal como está en la factura

Sin agregar ni quitar el dígito de verificación. Es lo que pidió la contadora.

### D5. Corte fijo al 16/12/2026

Es la fecha de los datos que revisó la contadora. Lo posterior no está revisado y necesita otra corrida.

## Risks / Trade-offs

- **[En 37 facturas de 13 clientes, el documento de la factura es distinto del que usa Cuentas por Cobrar]** Cuentas por
  Cobrar y el control toman el documento del maestro de clientes (`COALESCE(CUIT, NRO_DOCUMENTO)`). Al corregir el asiento, la
  parte que siga con saldo aparece como diferencia en la conciliación: hasta 11 documentos, 22.661.700 en total. Son
  diferencias de formato (dígito de verificación), CUIT vacío en el maestro o terceros distintos. → Se listan en la task 3.3
  para que la contadora decida si se corrige el maestro. No se cambia acá.
- **[Reimportar un asiento o recalcular terceros deshace la corrección]** `PROC_ACT_NRO_DOC_3RO_ASIENTO` y
  `PROC_ACT_TERCERO_MOV` vuelven a tomar el documento del cliente. → No correrlos sobre estos comprobantes. La solución de
  fondo es corregir el origen, en otro change.
- **[Alguien modifica una línea entre la carga y la aplicación]** → El script 03 compara contra el valor guardado y se detiene.
- **[Se borra la tabla del plan]** → Se pierde el rollback. Se borra recién al cerrar la conciliación.
- **[El filtro del servidor rechaza una sentencia]** → No se reescribe. La corre el desarrollador a mano.

## Migration Plan

1. Crear las tablas (01), cargar el plan (02) y controlarlo (04, C1 a C5).
2. Mostrar el plan y pedir el ok para escribir. Aplicar (03).
3. Controlar (04, C5 a C8) y comparar el control de informes antes y después.
4. Revertir los 3 recibos compartidos (06).
5. Para revertir el resto: 05 (espera 643 líneas), mientras exista `TMP_75757_DOC_CORR`.
