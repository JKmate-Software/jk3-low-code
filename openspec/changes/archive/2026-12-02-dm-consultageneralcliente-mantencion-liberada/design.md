## Context

Motivación en `proposal.md`. Estado actual (relevado el 2026-12-02 en DESARROLLO):

- `GRILLAHOJA2` (control 10020269, SELGRID) de `consultageneralcliente` se llena en
  `cargarContratosClientes(CodCliente, cod_propuesta)` de `FORM_SCRIPTS` (versión vigente, evento
  172789) con `contratosClientesPar` → `PROC_CONTRATOS_CLIENTES_PAR(COD_CLIENTE_ENT, COD_PROPUESTA_ENT,
  COD_PARCELA_ING)`. Las fechas se formatean en el `forEach` previo a `llenarGrilla` (patrón de
  `FECHA_BAJA` y `FECHA_FALLECIMIENTO`). La grilla es de solo lectura.
- `PROC_CONTRATOS_CLIENTES_PAR` tiene 4 bloques `FOR SELECT ... INTO ... DO` casi idénticos, uno por
  vía de búsqueda, cada uno con su `SUSPEND`. Su `RETURNS` vigente termina en `ESTADO_OTORGAMIENTO`:
  no tiene `FECHA_FALLECIMIENTO`, aunque la columna 32 de `GRILLAHOJA2` ("Fallecimiento") y el JS la
  esperan.
- `PROC_GRABAR_PROPUESTA` (y `PROC_GRABAR_PROPUESTA_MOV`) graba `CONTRATOS.COD_CONFIGURACION_RELA` con
  la cuota que da de baja al aprobar una venta liberadora (`FECHA_BAJA = FECHA_CONTRATO`, estado
  `EDOBAJALIB`). En DESARROLLO hay un solo caso: contrato 36613 → cuota 605790.
- `CAT_CUOTAS_PERIODICAS.CATEGORIA` es `VARCHAR(50)`.

## Goals / Non-Goals

**Goals:**
- Exponer la cuota liberada y su fecha de baja por contrato, en las 4 vías de búsqueda del SP.
- Restaurar `FECHA_FALLECIMIENTO` en la misma reescritura del SP.
- Mostrar las dos columnas nuevas en `GRILLAHOJA2` de `consultageneralcliente`.

**Non-Goals:**
- Mostrarlas en otros consumidores del SP.
- Reconstruir vínculos de contratos históricos sin `COD_CONFIGURACION_RELA`.

## Decisions

**1. Ampliar el SP compartido en vez de un SP nuevo.** Las salidas nuevas van al final de `RETURNS`
y la firma de entrada no cambia: es un cambio aditivo (riesgo BAJO para todos los consumidores, que
leen por nombre). Un SP y un webservice aparte obligarían a cruzar resultados en el JS por
`COD_CONTRATO_H` y a una segunda llamada. Mismo criterio que el change
`consultageneralcliente-titular-fallecido`. Decidido con el desarrollador.

**2. Las tres salidas se calculan en un bloque común antes de cada `SUSPEND`, no en el `SELECT`
principal.** Las 4 ramas tienen listas de columnas e `INTO` distintos en orden (la de propuesta trae
`COD_CONTRATO` primero). Un bloque idéntico, con `COD_CONTRATO` y `COD_CLIENTE` ya resueltos, se pega
igual en las 4 ramas y es fácil de verificar por diferencia. Se inicializan en `NULL` antes de cada
búsqueda, porque un `SELECT ... INTO` sin filas no pisa el valor de la fila anterior:

```sql
FECHA_FALLECIMIENTO = NULL;
MANTENCION_LIBERADA = NULL;
FECHA_LIBERACION = NULL;

SELECT CX.FECHA_FALLECIMIENTO
FROM CLIENTES CX
WHERE CX.COD_CLIENTE = :COD_CLIENTE
INTO :FECHA_FALLECIMIENTO;

SELECT F.COD_CONFIGURACION || COALESCE(' - ' || CCP.CATEGORIA, ''), F.FECHA_BAJA
FROM CONTRATOS CR
INNER JOIN CONFIG_CUOTAS_PERIODICAS F ON F.COD_CONFIGURACION = CR.COD_CONFIGURACION_RELA
LEFT JOIN CAT_CUOTAS_PERIODICAS CCP ON CCP.COD_CAT_CUOTA_PERIODICA = F.COD_CAT_CUOTA_PERIODICA
WHERE CR.COD_CONTRATO = :COD_CONTRATO
INTO :MANTENCION_LIBERADA, :FECHA_LIBERACION;
```

**3. Formato "código - categoría".** Elegido por el desarrollador: el código ubica la cuota en la
grilla de créditos y cuotas de la misma ficha; la categoría es uniforme (la `DESCRIPCION` de la cuota es
texto libre). `VARCHAR(70)` alcanza para un `INTEGER` (11), el separador (3) y la categoría (50).

**4. Se muestra siempre que haya `COD_CONFIGURACION_RELA`, sin chequear `ES_LIBERADOR_MANTENCION`.**
Solo los circuitos liberadores graban ese campo; filtrar por la marca actual del tipo de contrato
haría desaparecer el dato si después se destilda el tipo.

**5. Formateo en `cargarContratosClientes()`.** La grilla es de solo lectura y ya formatea ahí
`FECHA_BAJA` y `FECHA_FALLECIMIENTO` (excepción de `preferencias-formularios.md` para grillas de solo
lectura): `FECHA_LIBERACION` con el mismo patrón `(v == null) ? "" : moment(v).format("DD/MM/YYYY")` y
`MANTENCION_LIBERADA` con `formatearTexto`, como el resto de los textos.

**6. Nombres de salida.** `MANTENCION_LIBERADA` (19) y `FECHA_LIBERACION` (16) respetan el límite de
31 caracteres y no son palabras reservadas. `FECHA_FALLECIMIENTO` mantiene el nombre del change que la
creó.

**7. Ampliación (2026-12-02): liberación en `GRILLA4` vía `PROC_CONS_CRED_CUOPER_PAR`.** Pedido del
desarrollador: en "Mantenimientos, afiliaciones y créditos" la cuota liberada solo se distinguía por el
estado "PERPETUA", que también tienen las bajas manuales. Mismo criterio que las decisiones 1 y 2: dos
salidas nuevas al final de `RETURNS` (`LIBERADA_POR INTEGER`, `FECHA_LIBERACION DATE`) y un bloque
idéntico antes de cada uno de los 3 `SUSPEND`, que solo consulta en filas de cuotas:

```sql
LIBERADA_POR = NULL;
FECHA_LIBERACION = NULL;

IF (:TABLA = 'CONFIG_CUOTAS_PERIODICAS') THEN
  SELECT FIRST 1 CR.COD_CONTRATO, F.FECHA_BAJA
  FROM CONTRATOS CR
  INNER JOIN CONFIG_CUOTAS_PERIODICAS F ON F.COD_CONFIGURACION = CR.COD_CONFIGURACION_RELA
  WHERE CR.COD_CONFIGURACION_RELA = :CODIGO
  ORDER BY CR.COD_CONTRATO
  INTO :LIBERADA_POR, :FECHA_LIBERACION;
```

- `FIRST 1 ... ORDER BY`: el circuito liberador apunta una cuota desde un solo contrato; si hubiera más
  de uno (dato anómalo), se muestra el primero en vez de fallar.
- "Fecha liberación" sale solo si hay contrato: así una baja por venta liberadora se distingue de una
  baja manual, que queda vacía aunque tenga `FECHA_BAJA`.
- La búsqueda usa el índice existente `FK_CONTRATOS_CFG_RELA` (en DESARROLLO y en Valles Unidos).
- JS: en `cargarCredCuoperPar()`, `LIBERADA_POR` con `formatearTexto` y `FECHA_LIBERACION` con
  `formatearFecha`, el mismo patrón que `FECHA_INICIO` en esa grilla.
- El nombre `FECHA_LIBERACION` coincide con el de `PROC_CONTRATOS_CLIENTES_PAR` a propósito: es el
  mismo dato visto desde la cuota.

## Risks / Trade-offs

- **4 bloques a editar en paralelo** → una rama sin el bloque devolvería las columnas vacías solo por
  esa vía. Mitigación: verificación de las 3 vías de búsqueda (cliente, propuesta, parcela) en tasks.
- **El SP ya fue pisado una vez** → si alguien vuelve a compilar una versión vieja, se pierden las
  tres salidas. Mitigación: el script lleva encabezado con el change y el rollback queda en
  `db-scripts/consultageneralcliente/rollback/`; al archivar se sube la migración al repositorio
  central.
- **Costo**: dos `SELECT` puntuales por fila (por PK/FK). Aceptable: la grilla lista los contratos de
  un cliente o una propuesta.
