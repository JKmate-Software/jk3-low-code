**Tarea JKmate:** #6571 -- JK3 - Corregir autocompletado del número en filtro Nro. Comprobante (Ver Comprobante Proveedor)

# Proposal

## Why

En `ver_comprobantes_proveedores`, el filtro Número (`comprobante_desde` / `comprobante_hasta`) no
completa con ceros a la izquierda las cajas de letra/establecimiento, punto y número al salir de cada
una. `FILTRAR_CLICK` arma el número con `getNroComprobante()` (las tres cajas unidas con guiones) y
`PROC_GET_COMP_PROVEEDORES_FIL` lo compara como texto (`CP.NRO_COMPROBANTE >= / <=`) contra lo grabado
en `COMPROBANTES_PROVEEDORES` (`L-PPPP-NNNNNNNN`, o `EEE-PPP-NNNNNNN` en Paraguay/Ecuador). Si el usuario
tipea `A`/`1`/`123`, se busca `A-1-123` y el filtro no encuentra comprobantes que existen. Además, al
cargar "Desde" el "Hasta" queda vacío y hay que tipear el mismo número dos veces para buscar un
comprobante puntual.

## What Changes

- Al perder el foco, cada caja de `comprobante_desde` y `comprobante_hasta` se completa con ceros a la
  izquierda hasta el largo del formato del país, solo si contiene únicamente dígitos y no supera ese
  largo:
  - Genérico: letra 1, punto 4, número 8 (`L-PPPP-NNNNNNNN`).
  - `PRJ_PARAGUAY` / `PRJ_ECUADOR`: establecimiento 3, punto 3, número 7 (`EEE-PPP-NNNNNNN`).
  - La caja de letra en el formato genérico se pasa a mayúscula (las letras grabadas son `A`, `M`, `N`,
    `O`, ...).
- Al perder el foco una caja de "Desde", su valor ya completado se copia a la misma caja de "Hasta" si
  esa caja está vacía o todavía tiene el valor que "Desde" tenía antes (el usuario no la editó a mano).
- Valores vacíos o con caracteres no numéricos (fuera de la letra) se dejan como están.
- No cambia el armado del número en `FILTRAR_CLICK`, ni el SP, ni el motor (`site.js`).
- Honduras (`EEEPPP0NNNNNNNN`, sin guiones) queda fuera de alcance: el filtro arma el número con
  guiones y no lo encontraría igual; requiere su propio change si se pide.

## Capabilities

### New Capabilities
- `ver_comprobantes_proveedores/filtro-nro-comprobante`: cómo se completan y sincronizan las cajas del
  filtro por rango de número de comprobante del formulario.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/` — evento
  existente `eventos/1002011707-FORM_SCRIPTS.js` (funciones auxiliares nuevas y manejadores `focus`/`blur`
  de las cajas `NRO_COMPROBANTE_EMPRESA_`/`PUNTO_`/`VALOR_` de `comprobante_desde` y `comprobante_hasta`).
  El formulario hoy no está montado en esta instancia: hay que tomarlo antes de editar.
  `CHECK_NUMERO_CHANGE` y `FILTRAR_CLICK` no cambian.
- **Tools MCP para el cambio estructural:** ninguna; solo se edita un evento existente (`.js`), luego
  `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema ni de SPs (`PROC_GET_COMP_PROVEEDORES_FIL` no se toca).
- **Dependencias nuevas en `dependencias.json`:** ninguna.
