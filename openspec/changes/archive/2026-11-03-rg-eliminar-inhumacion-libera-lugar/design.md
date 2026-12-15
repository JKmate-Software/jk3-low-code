## Context

Ver `proposal.md` (Why) y `docs/explorations/75236-eliminacion-inhumados-estado-lugar-validacion.md`.

- `LUGAR_INHUMACION` se borra en cascada al borrar `INHUMACION` (`FK_LUGAR_INHUMACION1`). Por eso los
  lugares se leen **antes** del `DELETE`.
- No hay triggers de borrado en `INHUMACION`, `LUGAR` ni `LUGAR_INHUMACION`. El estado del lugar depende
  solo del SP.
- Un lugar puede tener hasta 4 inhumaciones (3.526 lugares con más de una en Mater Terra), y una
  inhumación puede ocupar varios lugares (el caso de prueba ocupa 2).
- Macros de `CONFIGURACION_GENERAL`:

  | Macro | Mater Terra | DESARROLLO |
  |---|---|---|
  | `ESTLUGVENT` | 2 | NULL |
  | `ESTPARVENT` | 2 | NULL |
  | `ESTLUGINHU` | 3 | 3 |
  | `ESTPARINHU` | 3 | 3 |

## Goals / Non-Goals

**Goals:** corregir el estado de lugar y parcela al eliminar, sin tocar el formulario ni la firma.

**Non-Goals:**
- Mostrar `MENSAJE` en el formulario cuando `RESULTADO = 0`. Hoy el JS no lo muestra; queda para cuando se
  pueda tomar el formulario.
- Corregir los lugares OCUPADA sin inhumación que ya existen (5.952 en Mater Terra).
- Bajas de contrato o propuesta (eso es de la exhumación o la baja de contrato).
- Publicar en las bases del cliente (manual y fuera de `db-scripts/`).

## Decisions

1. **El lugar vuelve siempre a `ESTLUGVENT`**, decidido por el desarrollador: "se supone que está vendido
   en una propuesta pero desocupado al eliminar el inhumado". Alternativas descartadas:
   - criterio de `PROC_EXHUMAR_INHUMADO` (LIBRE si es alquiler);
   - según `CONTRATOS_LUGAR`: el 56% de las inhumaciones vigentes no tiene uno activo, y esos lugares
     quedarían libres para la venta.
2. **Solo se cambian lugares y parcelas en estado con fallecido** (`CON_FALLECIDO = 1` en
   `ESTADOS_LUGARES` / `ESTADOS_PARCELA`), y no los que ya están en el estado destino. Así no se pisan
   estados puestos a mano (A CORREGIR, RESERVADA, etc.). Se usa la marca de la tabla de estados en vez de
   `ESTLUGINHU`/`ESTPARINHU`, porque cubre todos los estados con fallecido (ARRIENDO OCUPADO, PRM -
   PROPIEDAD OCUPADO, etc.) y no suma macros obligatorias. Como en DESARROLLO "VEND DESOCUPADA" (2) tiene
   `CON_FALLECIDO = 1`, se excluye explícitamente el estado destino.
3. **Otra inhumación vigente** = otra fila en `LUGAR_INHUMACION` (lugar) o en `INHUMACION.COD_PARCELA` /
   `LUGAR_INHUMACION` (parcela), con `COALESCE(EXHUMO, 0) <> 1`. Reemplaza al `COUNT(*) = 1` de la
   versión de DESARROLLO, que usaba el `COD_PARCELA` del último lugar del `FOR`.
4. **Historial de parcela**: un `INSERT` en `HIST_ESTADOS_PARCELAS` con las mismas columnas que
   `PROC_EXHUMAR_INHUMADO`. No se limpian persona, vendedor ni contacto, porque la parcela sigue vendida.
5. **Errores**: `SUSPEND` antes de cada `EXIT`. Sin la fila, el JS rompe en `resultados[0].RESULTADO`. Se
   mantiene el nombre `MENSAJE` y no se renombra a `MENSAJE_ERROR` (convención), porque cambiar la firma
   sería riesgo ALTO.
6. **Parámetros sin uso** (`PCOD_ESTADO_LUGAR`, `PCOD_PROPUESTA`, `PFORMULARIO`) se mantienen.
   `PCOD_ESTADO_LUGAR` lo manda el formulario desde el primer lugar de la parcela, así que no es confiable.
7. **Acceso directo a tablas dentro del SP**: es el propio SP de negocio, así que no aplica la regla de
   "acceso vía SP".

## Risks / Trade-offs

- [La pantalla de escritorio (`TFormEliminacionInhumacion`) borra `LUGAR_INHUMACION` antes de llamar al SP] →
  El SP no encuentra lugares y no cambia nada: el comportamiento queda igual que hoy.
- [Se ejecuta en una base sin las macros] → Devuelve `RESULTADO = 0` con un mensaje, y el formulario
  actual no lo muestra (el botón no hace nada). En Mater Terra están configuradas.
- [Los escaneos con `COD_CLIENTE` nulo] → Se mantiene el comportamiento actual (fuera de alcance).

## Migration Plan

1. Rollback a `rollback/`, script en `pendientes/`, datos de prueba de las macros en DESARROLLO.
2. Aplicar en DESARROLLO (`jkmate-apply`) y probar con una inhumación de prueba.
3. El desarrollador publica a mano en la base de testing de Mater Terra, y la cliente elimina la
   inhumación 11272 (B-09-09).
4. Producción de Mater Terra a mano. Rollback: `rollback/proc-eliminar-inhumacion-rollback.sql`.
