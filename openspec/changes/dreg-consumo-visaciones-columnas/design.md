## Context

Ver `proposal.md`. Las columnas están en `DET_PROCESOS_SIST_CONTROLES` (control 100801122) con `OCULTA = 1` y la definición se emite en el JS compilado (`GrillasColumnas["100801122"]`). El JS del formulario no oculta ninguna (`BuscarTazaUso()`, `GRILLA_TAZA_USO_ONPINTARCELDA` solo llenan y formatean).

## Goals / Non-Goals

- Goals: mostrar las 3 columnas siempre y en todos los proyectos.
- Non-Goals: tocar JS, SP o filtros; reordenar la grilla.

## Decisions

1. **Cambiar el dato de la columna (`OCULTA = 0`) con `modificar_columna_grilla`**, no JS. Es la causa real y evita lógica duplicada. Alternativa descartada: mostrarlas por JS con `existePrecompilador` (solo si se quisiera limitar a un proyecto; el pedido es para todos).

## Risks / Trade-offs

- [Los SP no devuelven alguno de los campos] → revisar `PROC_GET_ART_VISACIONES` y `_SIMPLE` con `extract_ddl` antes de aplicar; si faltan, se abre otro change (no es parte de este).
- [Grilla muy ancha en AMSA] → probar en la vista previa con precompilador AMSA y otro proyecto.
- [Síntoma "se ven al entrar y se ocultan al listar" no reproducido] → reproducir antes y después del cambio.

## Migration Plan

Sin BD de esquema. Rollback: volver `OCULTA = 1` en las 3 columnas.
