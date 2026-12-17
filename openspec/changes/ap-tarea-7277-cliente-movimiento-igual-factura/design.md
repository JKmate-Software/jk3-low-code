# Design

## Context

Ver el motivo y el alcance en proposal.md. Lo que condiciona la solución:

- Las líneas de los 5 recibos (`DET_ASIENTOS` y `DET_MOVIMIENTOS_FONDOS`) ya tienen el documento y el nombre de la factura. Solo
  difiere `COD_CLIENTE` en las cabeceras.
- En esas líneas `COD_CLIENTE` está vacío. Por eso `PROC_ACT_NRO_DOC_3RO_ASIENTO` y `PROC_ACT_TERCERO_MOV` toman el cliente de la
  cabecera: hoy, correrlos desharía la corrección anterior.
- Los triggers activos de `MOVIMIENTOS_FONDOS` y `ASIENTOS` no reaccionan a un cambio de cliente.
- Cada recibo tiene un solo asiento, no compartido, una sola factura, y no está revertido ni tiene saldo a favor ni créditos.
- plenitud-prod admite escritura directa hasta el 31/12/2026, con ok del desarrollador en cada ejecución.

## Goals / Non-Goals

**Goals:**

- Que factura, recibo y asiento tengan el mismo cliente, documento y tercero, también después de un recálculo.
- Que se aplique todo o nada y se pueda revertir.

**Non-Goals:**

- Un proceso reutilizable o una validación que impida casos nuevos.

## Decisions

### D1. Cambiar también el cliente del asiento

El pedido nombra el movimiento. `ASIENTOS.COD_CLIENTE` se incluye porque el recálculo de terceros del asiento usa ese campo.
Alternativa descartada: cambiar solo el movimiento. El asiento volvería al documento viejo en el próximo recálculo.

### D2. Lista fija en el script, sin tabla de plan

Son 5 recibos. El script lleva el cliente anterior y el nuevo de cada uno, y ese es también el respaldo. Falla y deshace todo si
alguna fila cambió. Alternativa descartada: otra tabla `TMP_75757_*`, innecesaria para 10 filas.

### D3. Titular de la solicitud

El responsable de pago es `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`, el dato que muestra Consulta Mostrador Servicios Sociales
(`CONS_CERTIFICADO_EXT`). El titular es el integrante de `CONFIG_CUOTA_PER_CLIENTES` con categoría 23 (TITULAR): el activo o, si no
hay, el último con fecha de salida. Alternativa descartada: solo titulares activos. Daba 45 solicitudes y omitía los casos en que el
titular salió y paga otra persona, como la 594042.

## Risks / Trade-offs

- **[El documento de la factura R-0022-00074953 parece mal escrito, con un dígito de más]** → El recibo pasa igual a ese cliente,
  porque el criterio es el de la factura. Queda señalado en el Excel para que Plenitud lo revise.
- **[En la solicitud 594042 el responsable de pago actual no es el cliente de la factura]** → El recibo sigue a la factura. La
  solicitud no se toca, y está en la segunda hoja.
- **[Cuentas por Cobrar lee movimientos de fondos]** → Sin efecto: `PROC_CUENTAS_X_COBRAR_PLENITUD` usa el cliente del movimiento
  solo en los saldos a favor, y estos 5 recibos no tienen.
- **[Alguien modifica un recibo antes de aplicar]** → El script se detiene sin escribir.
- **[El filtro del servidor rechaza el bloque, como ya hizo con otra consulta con `UNION`]** → No se reescribe: lo corre el
  desarrollador a mano.

## Migration Plan

1. Correr los controles (08) y guardar el resultado.
2. Con el ok del desarrollador, aplicar 07 y repetir 08.
3. Para revertir: 09.
