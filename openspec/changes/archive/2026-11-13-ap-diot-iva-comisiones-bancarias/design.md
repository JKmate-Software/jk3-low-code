# Design

## Context

Ver proposal.md (Why). Estado actual en tepic (local y prod tienen el mismo `PROC_EXPORTAR_DIOT_BORRADOR`;
difieren solo en espacios):

- `PROC_EXPORTAR_DIOT_BORRADOR(P_MES, P_ANIO)` tiene dos bloques, contado y crédito. Los dos parten de
  `COMPROBANTES_PROVEEDORES` con tipo 'Factura' y `PASAJE_CONTABLE` = 1. Devuelve 33 columnas, sin
  `COD_PROVEEDOR`.
- `PROC_EXPORTAR_DIOT` (versión del change `ap-diot-factor-iva-no-identificado`) hace `INNER JOIN
  COMPROBANTES_PROVEEDORES` sobre `B.COD_COMPROBANTE_PROVEEDOR` para agrupar por proveedor y excluir
  `VENDEDOR`. Es el único dependiente del borrador (`RDB$DEPENDENCIES`).
- Los movimientos de comisiones (relevados en tepic-prod, de enero a noviembre de 2026) tienen siempre
  el mismo asiento. Al debe van la cuenta 14413 (comisión) y la 13748 (IVA no identificado); al haber,
  una sola cuenta de fondos, que es el banco: 14516 BANORTE, 13617 SANTANDER, 13616 BBVA o 14523
  BANORTE INVERSION. No tienen `COD_PROVEEDOR` en el movimiento, en el detalle ni en el asiento.
- La cadena al proveedor es `CUENTAS_FONDOS.COD_BANCO` → `BANCOS.COD_BANCO` (FK a
  `ENTIDADES.COD_ENTIDAD`) → `ENTIDADES.COD_PROVEEDOR` (FK a `PROVEEDORES`). Hoy
  `ENTIDADES.COD_PROVEEDOR` está vacío en los tres bancos, y la 14523 no tiene `COD_BANCO`. Ya existen
  los proveedores Banorte 13673, Santander 11274 y BBVA 13674, con RFC.

## Goals / Non-Goals

**Goals:**
- Llevar al borrador y a la DIOT exactamente los movimientos de la planilla del contador, con el banco
  como proveedor.

**Non-Goals:**
- Cargar `ENTIDADES.COD_PROVEEDOR` ni el `COD_BANCO` de la 14523 en la base del cliente. Es
  configuración de Tepic: el desarrollador confirmó que siempre va a estar cargado.
- Parametrizar los códigos 10701, 13748 y 14413 (ver D2).
- Centro de costo, artículo o subgrupo para los renglones de comisión.
- Pasar el cambio a tepic-prod.

## Decisions

**D1. Base destino: DESARROLLO primero, después tepic local para validar con datos.**
(Revisado el 2026-11-13: el desarrollador actualizó DESARROLLO con los SP de DIOT, codScript 2 y 8 del
repositorio central, pero DESARROLLO no tiene datos de Tepic.)
- DESARROLLO: el agente aplica los dos scripts con `firebird-desarrollo` y `change`, con ok explícito
  sobre el grupo (flujo normal de `db-scripts/`). Los encabezados de `aplicados/` dicen
  `Base: desarrollo`, y al archivar se adoptan y suben como migración.
- tepic local: el desarrollador corre a mano los mismos scripts (desde `aplicados/`), para las
  validaciones numéricas. Esa corrida no mueve archivos. Los respaldos de tepic quedan en
  `rollback/tepic-*`.
- DESARROLLO tiene `PROC_EXPORTAR_DIOT` del codScript 8 ("se incluyen los proveedores vendedores", sin
  filtro `VENDEDOR`). El script 02 respeta esa versión: no excluye vendedores (decisión del
  desarrollador). En tepic, que no tiene el codScript 8, eso suma al proveedor 10575 (vendedor) en la
  DIOT de septiembre.
- DESARROLLO no tenía `ENTIDADES.COD_PROVEEDOR` (tepic sí). El script `00-entidades_cod_proveedor.sql`
  la crea igual que en tepic (`T_CLAVE_UNICA`, `FK_ENTIDADES_PROV` a `PROVEEDORES`, `ON UPDATE
  CASCADE`). Solo se corre en DESARROLLO.

**D2. Criterio de identificación con códigos fijos, declarados como constantes al inicio del bloque.**
El criterio es tipo 10701, cuenta 13748 al debe y cuenta 14413 presente. Con eso salen exactamente los
31 movimientos y los $10,538.37 de octubre. Sacando la 14413, también salen 31: ese mes no hay otros
movimientos varios a la 305. Igual se exige, para que un movimiento vario futuro a la 305 por otro
motivo no se cuele. Sin el filtro de tipo de comprobante saldrían 112 movimientos, porque entrarían
los traslados de IVA de facturas, que ya están en el borrador.
Se descartaron dos alternativas:
- Comparar por descripción o por `CUENTAS_FONDOS.CODIGO`: es igual de propio del cliente y más
  frágil.
- Parametrizar con una tabla o un precompilador: no hay otro cliente que use este SP (es exclusivo de
  Tepic).
Los códigos van en variables con un comentario que dice qué son.

**D3. Proveedor por `INNER JOIN` a la contracuenta bancaria.**
El bloque toma el detalle con `HABER` > 0 y le hace `INNER JOIN` a `CUENTAS_FONDOS` (con `COD_BANCO`
no nulo), a `ENTIDADES` (`COD_ENTIDAD` = `COD_BANCO`) y a `PROVEEDORES` (`COD_PROVEEDOR` de la
entidad). Lo pidió el desarrollador: el dato se va a cargar siempre. Mientras falte, el movimiento no
sale.
Se descartó `CUENTAS_FONDOS.COD_PROVEEDOR_X_DEF`, porque asigna proveedor por defecto en cualquier
movimiento que use esa cuenta. También se descartó un mapeo fijo en el SP.
Si un movimiento llegara a tener dos detalles al haber con banco (hoy no pasa), saldría dos veces. Para
evitarlo, se toma `FIRST 1` del detalle al haber dentro del FOR por movimiento.

**D4. Un renglón por movimiento, no por detalle.**
El FOR recorre los movimientos que cumplen el criterio. Por cada uno:
- Suma el debe de la 13748 (IVA) y de la 14413 (base) con subconsultas.
- Busca el proveedor (D3).
- Antes de cada `SUSPEND`, limpia las salidas que no aplican: retenciones, traslado, XML,
  `CENTRO_COSTO`, `ARTICULO`, `DESCRIPCION`, `SUBGRUPO`. Las variables de salida conservan el valor
  del renglón anterior de otro bloque.
`FECHA` es `DATE` y `MOVIMIENTOS_FONDOS.FECHA` es `TIMESTAMP`: se usa `CAST(M.FECHA AS DATE)`, y el
filtro del período va con `EXTRACT`, igual que los otros bloques.

**D5. `TIPO_IVA` desde la cuenta 13748, no fijo.**
`TIPO_IVA` = `CUENTAS_FONDOS.DESCRIPCION` de la cuenta 13748, que hoy dice 'IVA NO IDENTIFICADO
ACREDITABLE'. Así `PROC_EXPORTAR_DIOT` reparte las comisiones entre la 23 y la 36 sin tocar su lógica
de reparto, con el mismo criterio que usan las facturas.

**D6. `COD_PROVEEDOR` como columna nueva al final del borrador.**
Va al final para no correr las posiciones de las 33 existentes (riesgo BAJO). En los bloques de
facturas se carga con `CP.COD_PROVEEDOR`. `PROC_EXPORTAR_DIOT` deja el `INNER JOIN
COMPROBANTES_PROVEEDORES` y agrupa por `B.COD_PROVEEDOR`, sin filtro de `VENDEDOR` (D1,
codScript 8). Para las facturas da el mismo resultado, porque `B.COD_PROVEEDOR` =
`C.COD_PROVEEDOR`.
Alternativa descartada: en `PROC_EXPORTAR_DIOT`, `LEFT JOIN` + `COALESCE` con una subconsulta al banco.
Duplicaría el criterio del proveedor en dos SP.

**D7. Orden de aplicación.**
Primero el borrador (agrega la columna) y después `PROC_EXPORTAR_DIOT` (la usa). Firebird permite el
`CREATE OR ALTER` del borrador con dependiente, porque no se quita ni se cambia ninguna salida que
`PROC_EXPORTAR_DIOT` use. Si fallara por dependencias, se aplica en el orden inverso del rollback.

**D8. Tipos.** Se mantienen los del SP (`NUMERIC(18,3)` para montos, `INTEGER` para el código) para
no desentonar con las otras salidas. El contrato `RESULTADO`/`MENSAJE_ERROR` no aplica: es un SP de
dataset que llama otro SP o un webservice (firebird-conventions).

## Risks / Trade-offs

- [Mientras Tepic no cargue `ENTIDADES.COD_PROVEEDOR`, las comisiones no salen] → Se avisa en el
  ticket. La prueba local usa `datos-prueba/` para cargarlo.
- [La cuenta 14523 sin `COD_BANCO` deja afuera las comisiones de Banorte Inversión] → Se avisa al
  cliente que asigne el banco a esa cuenta.
- [Los bancos aparecen como proveedores nuevos en la DIOT] → Es el objetivo. Riesgo MEDIO para quien
  compare con DIOT anteriores.
- [Códigos fijos 10701/13748/14413] → Si Tepic cambia la cuenta de comisiones o el tipo de
  comprobante, hay que actualizar el SP. Queda documentado en el encabezado.
- [Divergencia con tepic-prod] → El pase requiere los dos scripts más el change anterior. Queda como
  seguimiento.

## Migration Plan

1. Respaldo del DDL actual de los dos SP, de DESARROLLO (`rollback/0*`) y de tepic
   (`rollback/tepic-0*`), y línea base de tepic (tasks 1.1 y 1.2).
2. Scripts en DESARROLLO: el borrador y después `PROC_EXPORTAR_DIOT` (D7).
3. Los mismos scripts en tepic local, a mano, y datos de prueba para validar.
4. Rollback: correr los dos respaldos de la base en orden inverso (primero `PROC_EXPORTAR_DIOT`,
   después el borrador) y, en tepic, revertir los datos de prueba con el inverso de su encabezado.
