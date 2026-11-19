# Design

## Context

Ver proposal.md (Why). Circuito actual del formulario `abm/traslados_iva_compras` (proceso 111741547),
relevado el 2026-11-17:

```
Listar   -> PROC_GEN_SEMI_MOVIMIENTOS_TRAS (llena SEMI_MOVIMIENTOS_TRAS: un renglon por pago x comprobante)
Generar  -> PROC_INS_SEMI_MOVIMIENTOS_TRAS -> PROC_GEN_MOVI_FONDOS_IVA_TRAS (por pago seleccionado)
              -> PROC_GET_CUENTAS_A_TRASLADAR (IVA de TODAS las cuotas del pago sin traslado)
              -> MERGE: marca COD_MOVIMIENTO_TRAS_IVA en las cuotas del pago con CP.IVA > 0
```

- El filtro `TC.TRASLADA_IVA` / `GENERA_SEGUNDO_ASIENTO` de `PROC_GEN_SEMI_MOVIMIENTOS_TRAS` es sobre el
  tipo del **movimiento de pago**, no de la factura.
- El traslado se arma por pago. Un pago puede cancelar varias facturas: en DESARROLLO, el 718337 cancela
  22606 y 22607. Por eso no alcanza con filtrar el listado: `PROC_GET_CUENTAS_A_TRASLADAR` y el `MERGE`
  recorren todas las cuotas del pago.
- Los tres SP son iguales en DESARROLLO y en tepic-prod (misma longitud y `HASH` del fuente).

## Goals / Non-Goals

**Goals:**
- Excluir en los tres puntos del circuito los comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1, sin
  cambiar la firma.

**Non-Goals:**
- Revertir traslados ya generados: hoy ningún tipo tiene la marca, así que no hay ninguno.
- La DIOT y el tipo de comprobante (change `apt-tarea-6831-diot-comprobante-construccion`).
- Restringir la marca a tipos de compras en el ABM: el checkbox se muestra para cualquier tipo.

## Decisions

### D1. Filtro por el tipo de la factura en los tres SP
Se agrega `INNER JOIN TIPOS_COMPROBANTES TCP ON TCP.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE` y
`COALESCE(TCP.IVA_NO_COMPUTABLE, 0) = 0` en:

- el `INSERT ... SELECT` de `PROC_GEN_SEMI_MOVIMIENTOS_TRAS`;
- el cursor de comprobantes de `PROC_GET_CUENTAS_A_TRASLADAR`;
- el `USING` del `MERGE` de `PROC_GEN_MOVI_FONDOS_IVA_TRAS`.

Alternativa descartada: filtrar solo en el listado. Un pago mixto igual trasladaría el IVA de la factura
de construcción y marcaría su cuota. Otra alternativa descartada: no discriminar el IVA en esos
comprobantes. La DIOT necesita el IVA en el detalle (columna 38).

### D2. Base y migración
El change sigue el flujo normal: scripts en `db-scripts/traslados_iva_compras/pendientes/`, aplicados en
DESARROLLO por `firebird-desarrollo`, y a tepic-prod por el repositorio de migraciones al archivar. Va
separado del change de la DIOT, que se aplica directo en tepic-prod, para que la migración de este no
arrastre las versiones intermedias de los SP de la DIOT.

### D3. Prueba en DESARROLLO con datos descartables
En DESARROLLO ningún tipo tiene la marca. `datos-prueba/traslado_iva_no_computable_pago_mixto.sql` crea un
tipo de prueba 'TFCN' (copia de 10432 con la marca) y se lo asigna a 22607, del pago 718337. Así se
prueba el pago mixto sin tocar tipos reales. La limpieza lo deja como estaba.

### D4. Checkbox en `abm/tipos_de_comprobantes`
`TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` ya existe en DESARROLLO (`SMALLINT`, admite nulos, sin default),
pero el formulario 100841006 no la muestra: la marca solo se podía cargar por SQL. Se agrega un control:

- `COD_TIPO_CONTROL` 2 (checkbox), `CAMPO` `IVA_NO_COMPUTABLE`, `TITULO` "IVA no computable";
- padre `CONTROL_FORM_10084112` (DIV de opciones, junto a `IVA_COMPRAS` y `LIBRO_HONORARIOS`),
  `RESPONSIVE` `col-md-6 no-label no-br`, `ORDEN` 14.

El formulario está ligado a la tabla, así que no hacen falta eventos. Un nulo equivale a 0 (los SP usan
`COALESCE`). A tepic-prod llega subiéndolo al repositorio de formularios y descargándolo en producción.

## Risks / Trade-offs

- **[Llega tarde a tepic-prod]** Si se corrigen los comprobantes de construcción antes de que este change
  esté en tepic-prod, aparecen como pendientes de traslado de octubre. -> La task 3.1 del change de la
  DIOT bloquea la corrección hasta confirmarlo.
- **[Pago con solo facturas marcadas]** No aparece en el listado, así que no se puede generar un traslado
  vacío desde el formulario. -> Es el comportamiento buscado.
