## Purpose

Renombra la etiqueta que usa `PROC_GET_SALIDAS_FUN_DIA` para las salidas retiradas desde sala, de
"Traslado" a "Destino Final", sin introducir todavía una distinción real entre destino intermedio
y destino final -- esa categorización queda pospuesta para un change futuro.

## ADDED Requirements

### Requirement: Etiqueta "Destino Final" para salidas retiradas desde sala
`PROC_GET_SALIDAS_FUN_DIA`, en el branch de salidas retiradas desde sala (`SE.COD_CREMACION IS
NULL AND SE.COD_INHUMACION IS NULL`), SHALL devolver `TIPO_SALIDA = 'Destino Final'` para toda fila
de ese branch, sin ninguna condición sobre el destino de la salida (reemplaza el valor literal
`'Traslado'` que devolvía antes).

#### Scenario: Cualquier salida retirada desde sala
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` procesa una salida retirada desde sala (sin cremación ni
  inhumación asociada)
- **THEN** la fila devuelta tiene `TIPO_SALIDA = 'Destino Final'`, sin importar cuál sea la entidad
  de `COD_ENTIDAD_DESTINO`
