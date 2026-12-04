# Design

## Context

Ver `proposal.md` (Why). Datos relevados en tepic-prod el 2026-12-01 (Firebird 3.0.10):

- La venta de terreno se modela con un contrato `COD_TIPO_CONTRATO = 21` y una fila en
  `CONTRATOS_PARCELAS`. La PK de esa tabla es `COD_CONTRATO_PARCELA` (= `COD_CONTRATO`) y tiene FK a
  `CONTRATOS`, `PARCELA` y `LISTA_PRECIO`. Hay además una UK `(COD_PARCELA, COD_CONTRATO_PARCELA)`, así que
  varios contratos pueden apuntar a la misma parcela: pasa con la venta original y sus cesiones.
- `MIG_VICSFCONTRATOD` vincula cada renglón de Intelisis con su contrato JK por `COD_CONTRATO_JK`, y trae el
  artículo, el precio (`VICSFPRECIOCTE_JK`) y la cantidad de pagos (`VICSFNUMPAGOS`).
- Los 33 contratos tipo 21 de la carga inicial sobre parcelas en estado 44 tienen todos los mismos valores:
  - `COD_LISTA_PRECIO = 1322` (lista «MIGRACION»);
  - `CANTIDAD_LUGARES_HABILITA = 24`;
  - `COD_PARCELA` igual a `PROPUESTA.COD_PARCELA`.

  En los 8 que se compararon contra Intelisis, además, `IMPORTE_PARCELA` es igual a `VICSFPRECIOCTE_JK` y
  `CANTIDAD_CUOTAS` es igual a `VICSFNUMPAGOS`. El importe no coincide con `CONTRATOS.IMPORTE_CONTRATO`
  (difiere en 32 de los 33).
- Triggers: en `CONTRATOS` hay solo triggers de inserción (`CRE_CONTRATOS`, `TR_CONTRATOS_INS`,
  `TR_CONTRATOS_2`). En `CONTRATOS_PARCELAS`, `TR_CONTRATOS_PARCELAS_BI` actúa en el update y guarda
  historial cuando cambia la parcela.
- En tepic-prod, `WHERE EXISTS` correlacionado es muy lento: se usan joins. Cada recorrida del universo tarda
  entre 1 y 2 minutos.

## Goals / Non-Goals

**Goals:**
- Que cada contrato del universo quede igual que un tipo 21 migrado correctamente.
- Que la corrección se aplique de una vez (todo o nada), sea repetible sin duplicar y se pueda revertir.

**Non-Goals:**
- Recalcular cuotas, comprobantes, asientos o comisiones de los contratos corregidos.
- Corregir la regla de la carga inicial: la migración ya se hizo y no se vuelve a correr.
- Tocar el contrato de construcción (`ALOCAL-0001`) de las mismas propuestas.

## Decisions

### D1. El universo se calcula en el momento, con la misma consulta en todos los scripts

Las consultas U1/PRE-1 (script 01), el `EXECUTE BLOCK` (script 02) y POST-1 (script 03) usan el mismo
filtro: parcela en estado 44, `ANULADO = 0`, tipo en (18, 19) y artículo `ALOCAL-0002`.

- **Por qué no una lista literal de 226 contratos:** el universo puede cambiar entre la propuesta y la
  aplicación (por ejemplo, si una parcela sale del estado 44). Calcularlo al ejecutar evita corregir un
  contrato que ya no corresponde.
- **Control:** el script 02 recibe como parámetro la cantidad esperada, medida con U1 en la misma base. Si
  no coincide, no hace nada (D2).

### D2. Un solo `EXECUTE BLOCK` con cantidad esperada

- **Atomicidad:** con `firebird-clientes`, cada sentencia hace su propio commit. Un `UPDATE` y un `INSERT`
  sueltos podrían dejar contratos tipo 21 sin parcela si falla el segundo. Dentro del bloque, un error en
  cualquier fila revierte todo.
- **Guarda:** si el universo no coincide con el parámetro, el bloque devuelve `N_UPD = N_INS = -1` sin
  tocar nada. No hace falta crear una excepción nueva en prod.
- **Idempotencia:** el `UPDATE` filtra `COD_TIPO_CONTRATO IN (18, 19)` y el `INSERT` se saltea si ya hay
  fila con esa PK. Una segunda corrida encuentra universo 0.
- **Por qué no un SP temporal como en la #7013:** no hace falta lógica reutilizable ni varias llamadas, y
  un `EXECUTE BLOCK` no deja objetos en prod que después haya que limpiar.

### D3. Valores de `CONTRATOS_PARCELAS`: la regla de la carga inicial

| Campo | Valor | Fuente |
|---|---|---|
| `COD_CONTRATO_PARCELA` | `CONTRATOS.COD_CONTRATO` | PK |
| `COD_PARCELA` | `PROPUESTA.COD_PARCELA` | igual que los 33 tipo 21 |
| `IMPORTE_PARCELA` | `MIG_VICSFCONTRATOD.VICSFPRECIOCTE_JK` | igual que la muestra comparada |
| `CANTIDAD_CUOTAS` | `MIG_VICSFCONTRATOD.VICSFNUMPAGOS` | igual que la muestra comparada |
| `COD_LISTA_PRECIO` | 1322 «MIGRACION» | fijo en los 33 |
| `CANTIDAD_LUGARES_HABILITA` | 24 | fijo en los 33 (la lista dice 18; se respeta lo migrado) |

- **Alternativa descartada:** usar `IMPORTE_CONTRATO` como importe de la parcela. Rompería la coincidencia
  con los tipo 21 que ya están bien.

### D4. Prueba en tepic-test, controles y foto

- Primero se corre en **tepic-test**, con su propia cantidad esperada, y después en **tepic-prod**.
- En cada base, la foto U1 se toma justo antes de corregir y se guarda como CSV en `docs/explorations/`.
- Después de corregir, los controles POST de 03 verifican tres cosas:
  - el universo quedó vacío;
  - los valores de la nueva fila coinciden con la regla de D3;
  - el caso del pedido (propuesta 74176) quedó bien.

### D5. Rollback con la foto, sin tabla de traza

- El script 04 se completa con las listas de `COD_CONTRATO` de la foto, separadas por tipo anterior (18 o
  19). Borra las filas de `CONTRATOS_PARCELAS` y devuelve el tipo.
- **Por qué no una tabla de traza en prod (como `TEPIC_AJUSTES_NC_T7013`):** son 226 filas y dos datos por
  contrato (código y tipo anterior). El CSV versionado alcanza y no agrega DDL en prod.

### D6. Ejecución

- Escrituras (script 02 y, si hiciera falta, 04): las corre el agente por `firebird-clientes`, con ok
  explícito del desarrollador para cada base y con el parámetro `change`. Si `validateSql` rechaza el bloque,
  lo corre el desarrollador a mano y confirma. El script no se reescribe.
- Lecturas (01 y 03): sin `change`.

## Risks / Trade-offs

- [Contabilidad y el cruce ISR cambian de clasificación: 226 contratos pasan de servicio a terreno en
  `PROC_COBROS_ACT` y en los listados por tipo] → avisar a contabilidad antes de aplicar en prod (task 3.1).
  No se regeneran asientos ni comprobantes.
- [Se incluyen 20 contratos cancelados] → es lo que se pidió: entran todos los estados. Quedan identificados
  en la foto por si se decide revertirlos.
- [Venta original y cesión sobre la misma parcela: los dos contratos `ALOCAL-0002` quedan tipo 21 apuntando
  a la misma parcela, por ejemplo 16297 (MA29176P) y 99959 (CEN216) en JAZMIN-A-15] → es el mismo patrón
  que ya tienen las 738 propuestas de cesión con su tipo 21. La UK lo permite.
- [Una corrida lenta o bloqueada por otra transacción sobre `CONTRATOS`] → correr fuera del horario de
  carga. Como el bloque es atómico, si falla no deja nada a medias.
- [Que tepic-test no tenga el mismo universo que prod] → cada base usa su propia cantidad esperada. Si en
  tepic-test el universo es 0, se informa y la prueba se hace sobre los controles de lectura.

## Migration Plan

1. tepic-test: U1 + PRE (01) → foto → 02 con su cantidad → POST (03).
2. Aviso a contabilidad.
3. tepic-prod: U1 + PRE (01) → foto → completar 04 → 02 con su cantidad → POST (03).
4. Si hay que revertir: 04 con ok, y PRE-1 de 01 tiene que volver a dar la foto.
