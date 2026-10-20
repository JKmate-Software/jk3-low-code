## Context

Ver `proposal.md` - Why. `PROC_GET_SALIDAS_FUN_DIA_INST` es de uso exclusivo de
`abm/salidasFunerariaInstalacion` (confirmado con `JKMT_DONDE_SE_USA`, ver `proposal.md` - Impact).

## Goals / Non-Goals

**Goals:**
- Que la columna de observaciones del listado use `SERVICIO_SEPELIO.OBSERVA_INST_SERV` en vez de
  `OBSERVACIONES_DEST_FINAL`, en ambos branches del `UNION ALL`.

**Non-Goals:**
- No se cambia el nombre de la columna de salida del procedure ni la firma del webservice.
- No se compone el valor con otros campos (coronas/minibus), a diferencia de
  `PROC_GET_SALIDAS_FUN_DIA`.
- No se toca `PROC_GET_SALIDAS_FUN_DIA` ni el formulario `abm/salidasFuneraria`.

## Decisions

- Cambiar únicamente `S.OBSERVACIONES_DEST_FINAL` por `S.OBSERVA_INST_SERV` en las dos referencias
  del `UNION ALL`, manteniendo el alias de columna `OBSERVACIONES_DEST_FINAL` en el `RETURNS` del
  procedure. Alternativa descartada: renombrar la columna de salida a `OBSERVACIONES_INSTALACION` -
  fuera de alcance de la tarea 6056 y evitable, ya que no hay otros consumidores del webservice que
  dependan del nombre actual.

## Risks / Trade-offs

- [El nombre de columna `OBSERVACIONES_DEST_FINAL` en el `RETURNS` del procedure queda desalineado
  con su contenido real (observaciones de instalación)] → Mitigación: documentado explícitamente en
  la spec de la capability y en el comentario de la tarea de BD; no se ataca en este change porque
  requeriría tocar el webservice/dependencias sin necesidad funcional.
