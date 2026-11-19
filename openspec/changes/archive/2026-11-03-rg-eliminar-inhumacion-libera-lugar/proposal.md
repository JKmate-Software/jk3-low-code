**Ticket JKmate:** #75236 -- Error en eliminación de inhumados

## Why

Al eliminar una inhumación desde `abm/eliminar_inhumacion`, los lugares que ocupaba siguen en OCUPADA y no
se pueden volver a usar. En Mater Terra (Diolary S. A.), `PROC_ELIMINAR_INHUMACION` tiene comentado el
`UPDATE LUGAR` porque lo hacía la pantalla de escritorio `TFormEliminacionInhumacion`, y en la web nadie lo
hace. La cliente frenó las bajas pendientes por este motivo. DESARROLLO tiene una versión más nueva del SP
que libera los lugares, pero no contempla los lugares que conservan otra inhumación, cuenta mal las
inhumaciones de la parcela, no deja historial y, ante una macro faltante, sale sin devolver filas.

## What Changes

- `PROC_ELIMINAR_INHUMACION` (misma firma) parte de la versión de DESARROLLO y se ajusta:
  - Cada lugar de la inhumación vuelve a **vendido desocupado** (`ESTLUGVENT`), siempre que no conserve
    otra inhumación vigente (`EXHUMO <> 1`) y que su estado actual sea "con fallecido"
    (`ESTADOS_LUGARES.CON_FALLECIDO = 1`).
  - Cada parcela de la inhumación sin otra inhumación vigente, en un estado "con fallecido", vuelve a
    `ESTPARVENT`, con registro en `HIST_ESTADOS_PARCELAS`.
  - Ante una macro faltante o una inhumación inexistente devuelve `RESULTADO = 0` con `MENSAJE`
    (`SUSPEND` antes de `EXIT`).
  - Se quitan las ramas `IF (:EXISTE = 1)` idénticas, y se mantienen la desvinculación del servicio de
    sepelio y el pase de escaneos a `CLIENTES_ESCANEOS`.
- Sin cambios en el formulario ni en el webservice.

## Capabilities

### New Capabilities
- `eliminar_inhumacion/eliminacion-inhumacion-libera-lugar`: estado en que quedan los lugares y la parcela
  al eliminar una inhumación, y respuesta ante errores de configuración.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario**: ninguno. `abm/eliminar_inhumacion` (COD_PROCESO_SISTEMA 111161038,
  `BTN_ELIMINAR`) sigue llamando igual al webservice `PROC_ELIMINAR_INHUMACION`.
- **Tools MCP para cambio estructural**: ninguna.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_ELIMINAR_INHUMACION`, sin cambios de esquema.
  - `db-scripts/eliminar_inhumacion/pendientes/proc-eliminar-inhumacion.sql`
  - `db-scripts/eliminar_inhumacion/rollback/proc-eliminar-inhumacion-rollback.sql`
  - `db-scripts/eliminar_inhumacion/datos-prueba/macros-estados-venta.sql` (macros `ESTLUGVENT` y
    `ESTPARVENT` en DESARROLLO)
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/eliminar_inhumacion` → `BTN_ELIMINAR_CLICK` (control `BTN_ELIMINAR`), vía el webservice
    `PROC_ELIMINAR_INHUMACION`. **Riesgo MEDIO**: cambia solo la lógica interna, con la misma firma.
  - `TFormEliminacionInhumacion` (escritorio) lo cita en un comentario y no aparece en
    `JKMT_DONDE_SE_USA`. Si llama al SP después de borrar `LUGAR_INHUMACION` por su cuenta, el SP no
    encuentra lugares y no cambia estados (queda como hoy).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Publicación en clientes**: queda fuera del flujo de `db-scripts/`. Va primero en la base de testing de
  Mater Terra (prueba de la cliente) y después en producción.
