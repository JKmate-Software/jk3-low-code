## Context

`GRID_SALDO_FAVOR` se llena en `cargarSaldosFavor()` (`eventos/1002011519-FORM_SCRIPTS.js`) con
`Get_Saldos_aFavor_Consulta` (DATASET_SQL, COD 100395277). El SSQL vigente es:

```sql
SELECT P.TALONARIO, P.NRO_COMPROBANTE, P.FECHA, P.SALDO
FROM PROC_GET_SALDOS_A_FAVOR(@COD_CLIENTE) P
ORDER BY FECHA DESC
```

`PROC_GET_SALDOS_A_FAVOR` es un wrapper de `PROC_GET_SALDOS_A_FAVOR_PARAM(cliente, 0)`. Ese SP ya
devuelve `NRO_COMPROBANTE_SALDO = COALESCE(NRO_COMPROBANTE, NRO_COMPROBANTE_MOV_FONDO)`, donde
`NRO_COMPROBANTE_MOV_FONDO = COALESCE(M.NRO_COMPROBANTE, M.NRO_COMPROBANTE_FONDO)` de `MOVIMIENTOS_FONDOS`
(verificado con `extract_ddl` en DESARROLLO, 2026-11-11). El dato está disponible, pero el webservice
no lo selecciona.

## Goals / Non-Goals

**Goals:**
- Resolver el requisito de la spec con un cambio en un solo objeto, sin tocar la grilla ni el JS.

**Non-Goals:**
- Normalizar el formato del número en el SP. Si en Honduras el número del recibo sale sin prefijo,
  se trata como hallazgo de la verificación previa (tarea 1), no como parte de este diseño.

## Decisions

1. **Cambiar solo el SSQL y mantener el nombre del campo con un alias**
   (`P.NRO_COMPROBANTE_SALDO AS NRO_COMPROBANTE`).
   - La columna de `GRID_SALDO_FAVOR` y `cargarSaldosFavor()` siguen leyendo `NRO_COMPROBANTE`, así
     que no hace falta `modificar_columna_grilla` ni editar eventos ni recompilar estructura.
   - Alternativa descartada: devolver `NRO_COMPROBANTE_SALDO` con su nombre y rebindear la columna.
     Implica más piezas (columna + compilación) y no aporta nada visible.
   - Alternativa descartada: cambiar `PROC_GET_SALDOS_A_FAVOR`. Está fuera de alcance según la tarea,
     y el SP puede tener otros consumidores.
2. **Reusar el criterio del SP** (`NRO_COMPROBANTE_SALDO`) en vez de armar un JOIN propio a
   `MOVIMIENTOS_FONDOS` en el SSQL. La lógica de "documento de origen" queda en un solo lugar.

## Risks / Trade-offs

- [Las bases de clientes pueden tener una versión distinta de `PROC_GET_SALDOS_A_FAVOR(_PARAM)`, sin
  `NRO_COMPROBANTE_SALDO`, y el webservice fallaría al ejecutarse] → antes de implementar, comparar
  `RDB$PROCEDURE_SOURCE` de ambos SPs entre DESARROLLO y Honduras (tarea 1.1).
- [Cuando `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` está vacío, el SP usa `NRO_COMPROBANTE_FONDO`. Pagos
  Clientes (`PROC_GET_COBROS_CLI`) muestra `NRO_COMPROBANTE`, así que en ese caso los números pueden no
  coincidir entre pestañas (caso real en DESARROLLO: cliente 470589)] → se acepta: es mejor mostrar un
  número que dejar la celda vacía. Queda documentado en la spec. Si el cliente lo objeta, va en otra tarea.
- [`modificar_webservice` podría dejar en NULL las propiedades que no se le pasan, como pasa con
  `modificar_control` y los datasets] → después de modificar, releer el webservice con
  `consultar_webservice_por_codigo` y confirmar que NOMBRE, TIPO, REQUIERE_TOKEN y categoría no
  cambiaron (tarea 2.2).

## Migration Plan

- Despliegue: el SSQL del webservice viaja como cualquier cambio de webservice del IDE JK3. No hay DDL.
- Rollback: volver a dejar el SSQL vigente, citado en Context, con `modificar_webservice`.
