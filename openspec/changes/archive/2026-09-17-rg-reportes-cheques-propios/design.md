## Context

Ver `proposal.md` - Why. Los dos reportes Delphi de referencia
(`ReporteFormatoChequesCortes`/`ReporteFormatoChequesCortesSinNro`) comparten prácticamente todo
el layout y arman el dataset con tres queries encadenadas (cabecera de cheque, movimiento de fondo
principal/asociado, detalle de cuentas por movimiento). El procedure `PROC_GET_DATOS_CHEQUE`
(ya existente, sin cambios) resuelve el equivalente de esas tres queries en una sola llamada,
devolviendo una fila por línea de detalle contable (`ITEM`) con los campos de cabecera repetidos.

## Goals / Non-Goals

**Goals:**
- Confirmar que la fuente de datos (`PROC_GET_DATOS_CHEQUE`) cubre ambos layouts, y cerrar el único
  hueco encontrado (campo `USUARIO`) con el mínimo cambio posible sobre el SP existente.
- Dejar tanto el `ALTER PROCEDURE` como el alta en `FORMATOS_IMPRESION` como scripts SQL revisables
  antes de ejecutarse.

**Non-Goals:**
- El diseño visual de los dos Reportes Web (bandas Stimulsoft, mapeo campo a campo) queda a cargo
  del desarrollador, que los crea manualmente en el IDE JK3 -- las notas de referencia de la
  sección Decisions se dejan como guía, no como tareas de este change.
- No se diseña ningún cambio al ABM de chequeras ni a la resolución de formato por chequera
  (`PROC_GET_FORMATO_IMP_X_CHEQUERA`), que ya funcionan como se necesita.
- No se replican en JK3 los datos de comprobantes de proveedor pagados que
  `PROC_GET_DATOS_CHEQUE` también devuelve (`COMPROBANTE_DETALLE`, `CUIT_PROVEEDOR`, etc.) -- los
  reportes Delphi de referencia no los usan en este layout, así que el reporte JK3 tampoco.

## Decisions

**Agregar `USUARIO` a `PROC_GET_DATOS_CHEQUE` con `ALTER PROCEDURE`, no un SP nuevo.** Ambos
reportes Delphi imprimen el alias del usuario que emitió el cheque (`QRDBUSUARIO`, resuelto con
`SELECT U.ALIAS FROM MOVIMIENTOS_FONDOS MM INNER JOIN USUARIOS U ON U.COD_USUARIO=MM.COD_USUARIO_CREO
WHERE MM.COD_MOVIMIENTO_FONDO=CH.COD_MOVIMIENTO`), campo que `PROC_GET_DATOS_CHEQUE` no devuelve.
Alternativa descartada: reusar `PROC_GET_CHEQUESPROPIOS`, que sí trae un `USUARIO_EMITIO`
equivalente, pero es un listado con ~19 parámetros de filtro pensado para grilla -- no sirve como
fuente de datos de un reporte por `COD_CHEQUE` puntual. Agregar la columna a
`PROC_GET_DATOS_CHEQUE` es agregar un campo de salida (riesgo BAJO por convención propia,
confirmado con `JKMT_DONDE_SE_USA` -- ver proposal.md Impact): no rompe a los 2 consumidores
existentes (`CR_DatosCheques`, `reporteFormatoMexico`).

**Notas de referencia para el desarrollador (no son tareas de este change): diseño de los dos
Reportes Web.** Se documentan acá porque ya se investigaron, para que el desarrollador no tenga
que rehacer el análisis al crear los reportes manualmente:

- *Dos reportes JK3 independientes, no un único reporte parametrizado.* El IDE JK3 no tiene un
  mecanismo estándar relevado para condicionar la visibilidad de un campo de un Reporte Web vía
  parámetro de entrada del lado del template Stimulsoft (a diferencia del `TablaCheques` opcional
  de Delphi, que es una join opcional, no una condición de layout). Clonar el reporte "con número"
  y quitar el campo `NRO_CHEQUE` del cuerpo superior en la copia "sin número" es más simple que
  introducir lógica condicional en el JSON del reporte.
- *Webservice único sobre `PROC_GET_DATOS_CHEQUE` (ya existe, `COD_METODO_WEBSERVICE` 100801089)
  compartido por ambos reportes* -- una vez aplicado el `ALTER PROCEDURE`, alcanza con confirmar
  que el webservice sigue resolviendo bien el nuevo campo de salida (o regenerarlo si hiciera
  falta), sin necesidad de un webservice nuevo.

**Alta de `COD_FORMATO_IMPRESION` sin generador: `SELECT MAX(...) + 1`.** `search_objects`/
`extract_ddl` sobre `FORMATOS_IMPRESION` no mostró ningún `GENERATOR` ni trigger `BEFORE INSERT`
que autoasigne la PK (el trigger detectado, `CRE_FORMATOS_IMPRESION`, no se inspeccionó a fondo,
pero el patrón de altas en tablas de catálogo sin generador de este repo es calcular
`MAX(COD_FORMATO_IMPRESION) + 1` dentro del propio script de alta). El script de
`db-scripts/formatos_impresion/pendientes/` debe calcular explícitamente los dos códigos nuevos
(consecutivos) en vez de hardcodear un número, para evitar colisión si se aplica más tarde que
otro alta concurrente.

## Risks / Trade-offs

- [Riesgo] Clonar el reporte en vez de parametrizar duplica el mantenimiento futuro: un ajuste de
  layout pedido después (ej. mover el importe en letras) requiere tocar los dos reportes.
  → Mitigación: documentar en la descripción de ambos Reportes Web que son variantes gemelas y
  que todo cambio de layout no relacionado al número de cheque debe replicarse en el otro.
- [Riesgo] Calcular `MAX(COD_FORMATO_IMPRESION) + 1` a mano en el script tiene una ventana de
  colisión si otro desarrollador aplica un alta a la misma tabla entre que se redacta el script y
  se ejecuta. → Mitigación: el script se ejecuta recién con confirmación explícita del
  desarrollador (no automático), que puede re-verificar el máximo vigente en ese momento.
- [Riesgo] `PROC_GET_DATOS_CHEQUE` devuelve una fila por línea de detalle contable (no una fila por
  cheque) -- si el reporte no agrupa correctamente por `COD_CHEQUE`/banda maestro-detalle, se
  duplicarían el encabezado o el importe en letras. → Mitigación: replicar en Stimulsoft el mismo
  patrón maestro-detalle que Delphi resuelve con `DetailBand1BeforePrint` (banda de detalle repetida
  para cuenta/debe/haber, banda de cabecera fija para beneficiario/importe/fecha).
