## Context

- `ReporteCobranzasRealizar` (1002032) obtiene sus datos del webservice `getDeudaXCliente` (10020692,
  `DATASET_SQL`): `SELECT * FROM PROC_DEUDA_X_CLIENTES(@FILTRO_CLIENTE, @FECHA_HASTA)`. El SP ordena
  por `COB.DESCRIPCION, CTE.COD_CLIENTE, CTE.COD_TALONARIO, CTE.NRO_COMPROBANTE`, igual en sus dos
  ramas (con y sin cliente).
- En el JSON del reporte (copia en `workspace/ReporteCobranzasRealizar.json`, Stimulsoft 2020.2.1):
  - `GroupHeaderBand1` agrupa por `{getDeudaXCliente.COD_CLIENTE}` y no serializa `SortDirection`,
    así que toma el valor por defecto, Ascending.
  - La `StiDataBand` `Data` no tiene `Sort`.
  - Al agrupar, el motor reordena por `COD_CLIENTE`. Dentro de un cliente todas las filas tienen la
    misma clave y el orden del SP se pierde: la mezcla del PDF del ticket (3780, 3316, 3668, 3661…)
    es la de un ordenamiento inestable.
- Todas las columnas del datasource están tipadas `System.String`.
- El reporte existe solo en la base de Flores. El agente la tiene en solo lectura, así que la edición
  es manual.

## Goals / Non-Goals

**Goals:**
- Orden determinístico dentro de cada cliente, con el criterio del SP.
- Que funcione igual con y sin filtro de cliente.

**Non-Goals:**
- Ordenar por fecha o mostrar la cobertura en el reporte. Si Rosa lo pide al ver el resultado, va en
  un change nuevo.
- Tocar `PROC_DEUDA_X_CLIENTES` o `getDeudaXCliente`.
- Traer el reporte a DESARROLLO.

## Decisions

1. **Ordenar en la banda `Data` por `COD_CLIENTE`, `COBERTURA`, `COD_TALONARIO` y `NRO_COMPROBANTE`,
   todos ASC.**
   - Talonario más número identifica cada comprobante, así que no quedan empates y la estabilidad
     del algoritmo deja de importar.
   - `COD_CLIENTE` va primero para que coincida con la condición del grupo.
   - Alternativas descartadas:
     - `SortDirection: None` en el grupo, para conservar el orden del SP: sin filtro de cliente, el
       SP ordena primero por cobertura, así que un cliente con varias coberturas saldría partido en
       varios grupos con totales parciales.
     - Cambiar el `ORDER BY` del SP: el reporte vuelve a ordenar y lo perdería igual, y además se
       toca un objeto compartido.
2. **Usar el criterio del SP y no la fecha.** Lo decidió el desarrollador para no depender de una
   consulta a la clienta. Además `FECHA` es `System.String` en el datasource, y ordenarla como texto
   puede no ser cronológico según el formato.
   - Las columnas por las que sí se ordena funcionan bien como texto:
     - `COD_TALONARIO`: códigos del mismo largo.
     - `NRO_COMPROBANTE`: largo fijo, con ceros a la izquierda.
     - `COD_CLIENTE`: como texto ordena raro entre clientes de distinto largo (ej. "10" antes que
       "9"), pero eso no rompe el agrupamiento ni el orden interno de cada cliente.
3. **Editar en el diseñador, no a mano en el JSON.**
   - En el diseñador: banda `Data`, pestaña Ordenar.
   - El formato serializado de `Sort` en esta versión no está verificado, así que el JSON que genera
     el diseñador se compara después contra la copia de `workspace/`.

## Risks / Trade-offs

- [La causa es una hipótesis: no hubo vista previa en DESARROLLO] → la prueba en `flores-test` de
  tasks.md la confirma o la descarta. Si el desorden sigue, se para y se vuelve a explorar.
- [Una factura más vieja puede salir después de otras más nuevas si es de otra cobertura] → es el
  criterio elegido. Se le explica a la clienta al cerrar el ticket.
- [El pase a producción del cliente es manual] → se repite la misma edición en producción y se
  guarda el JSON anterior como respaldo antes de editar.

## Migration Plan

1. Respaldar el JSON actual del reporte. Ya hay una copia en
   `workspace/ReporteCobranzasRealizar.json`.
2. Editar y probar en `flores-test`.
3. Repetir el cambio en producción de Flores.
4. Rollback: volver a cargar el JSON respaldado (sin `Sort` en `Data`).
