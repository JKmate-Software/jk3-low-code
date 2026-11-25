# Reporte ISR al 31/12/2025: informe de avance

**Para:** Ana Patricia (Contabilidad) y Lic. Mireya (Soporte IT)
**Fecha:** 20/11/2026
**Tema:** comparación del reporte de cobros de JakeMate contra el archivo de Intelisis
"ISR INTELSIS AL 31 DIC 2025.xlsx"

## Resumen

- **Primera etapa terminada:** el reporte de cobros de JakeMate y el archivo de Intelisis tienen
  ahora **exactamente los mismos contratos: 14.585**.
- Al empezar había **810 contratos que no coincidían**. Se resolvieron en cuatro pasadas, con las
  respuestas de Contabilidad para los últimos 15.
- **Próxima etapa:** comparar los **importes** de cada contrato (precio, IVA, abonos, saldos). Los
  datos de esta comparación quedan preparados en la base para hacerla.
- El reporte oficial de JakeMate todavía **no** tiene estos ajustes: se trabajó sobre una copia de
  prueba. Los ajustes se van a pasar al reporte oficial después de la comparación de importes, todos
  juntos.

## Cómo se trabajó

1. Se cargó el Excel de Intelisis (21.382 filas, 14.585 contratos) en una tabla de trabajo de la base
   de producción.
2. Se generó el reporte de JakeMate para el mismo período: ventas del 01/01/2021 al 31/12/2025, con
   corte del año anterior al 31/12/2024.
3. Se compararon contrato por contrato. Cada diferencia se investigó en los datos, se corrigió y se
   volvió a generar el reporte para comprobar que se había resuelto.

| Pasada | Contratos que coinciden | Solo en Intelisis | Solo en JakeMate |
|---|---|---|---|
| 1 (inicial) | 14.558 | 27 | 783 |
| 2 | 14.561 | 24 | 9 |
| 3 | 14.578 | 7 | 8 |
| 4 (final) | **14.585** | **0** | **0** |

## Qué se encontró y cómo se resolvió

| # | Qué pasaba | Contratos | Cómo se resolvió |
|---|---|---|---|
| 1 | Las **Facturas JDSJ** migradas no forman parte del reporte de Intelisis, pero JakeMate las incluía | 601 | El reporte deja de incluirlas en ventas hasta el 31/12/2025 |
| 2 | Las **ventas de contado** migradas no van en el reporte de ISR, pero JakeMate las incluía | 173 | El reporte deja de incluirlas en ventas hasta el 31/12/2025 |
| 3 | Contratos migrados **sin estado** cargado, que el reporte no podía mostrar | 24 | Se les asignó el estado "Vigente" |
| 4 | Un contrato (MA9593) migrado **sin su número de contrato de Intelisis** | 1 | Se completó con el dato del Excel |
| 5 | Ventas de **Necesidad Inmediata** que Intelisis incluyó por error, pero con el impuesto ya pagado (CEN6859, CEN6866, CEN6894, CEN6946, PVA2426) | 5 | Respuesta de Contabilidad: deben figurar. El reporte las incluye; los contratos no se modificaron |
| 6 | Dos créditos a **1 mes** que se migraron como contado (PVA900, PVA1275) | 2 | Respuesta de Contabilidad: no son contado. Se les cambió la condición de venta a "1 Mes" |
| 7 | Créditos que **Intelisis omitió** por error, pero que ya se informaron al gobierno sin ellos (MA5459, MA5748, MA5828, CEN4518, PVA1438, MA7947, MA9401, CEN6404) | 8 | Respuesta de Contabilidad: deben omitirse. El reporte los omite |

Los ajustes 1, 2, 5, 6 y 7 se aplican **solo a ventas hasta el 31/12/2025**, que son las migradas
de Intelisis. Las ventas desde el 01/01/2026 se hacen en JakeMate y no deberían necesitarlos.

## Para Contabilidad (Ana Patricia)

- Gracias por las respuestas sobre los 15 casos: con ellas se cerró la diferencia.
- Las excepciones de los puntos 5 y 7 (5 ventas incluidas y 8 omitidas) quedan **fijas** en el
  reporte. Si en el futuro se rectifica la declaración y alguno de esos contratos tiene que cambiar,
  hay que avisarnos.
- En la próxima etapa vamos a comparar los importes de cada contrato y vamos a necesitar de nuevo tu
  criterio para las diferencias que no tengan una explicación en los datos.

## Para Soporte IT (Lic. Mireya)

### Cambios hechos en la base de producción

Todos con autorización previa y con su script para volver atrás guardado.

| Cambio | Registros | Tablas |
|---|---|---|
| Estado "Vigente" a 24 contratos que no tenían estado | 24 | `CONTRATOS` |
| Número de contrato de Intelisis completado en MA9593 | 1 | `MIG_CONTRATO` |
| Condición de venta "1 Mes" (antes "MIGRACION") en PVA900 y PVA1275 | 4 + 4 | `CONTRATOS`, `CREDITOS` |

### Objetos de trabajo en la base de producción

Siguen creados porque se usan en la próxima etapa. Todos empiezan con `TMP_`: no los usa ningún
formulario ni reporte del sistema, y se van a eliminar al terminar la comparación de importes.

| Objeto | Para qué es | Filas |
|---|---|---|
| `TMP_ISR_INTELSIS` | El Excel de Intelisis cargado | 21.382 |
| `TMP_COBROS_ACT_RES` | El último reporte generado | 21.363 |
| `TMP_CRUCE_ISR_CORRIDAS`, `TMP_CRUCE_ISR_HIST` | Historial de las pasadas | 4 y 858 |
| `TMP_CRUCE_ISR`, `TMP_REGENERAR_COBROS_ACT` | Procedimientos de comparación y regeneración | — |
| `TMP_PROC_COBROS_ACT` | Copia de prueba del reporte de cobros con los ajustes | — |

- `TMP_ISR_INTELSIS` contiene datos de clientes (código y nombre), como el propio Excel. No se copió a
  ningún otro lado.
- Cada regeneración del reporte tarda **cerca de 1 minuto y medio** y se corre en horario de bajo
  uso.
- El reporte oficial (`PROC_COBROS_ACT`) **no se modificó**. Sus ajustes se van a instalar con el
  procedimiento habitual de actualización, después de la comparación de importes. Les avisaremos
  antes.

## Próximos pasos

1. **Comparación de importes:** contrato por contrato y factura por factura, contra el Excel de
   Intelisis.
2. Consultar a Contabilidad las diferencias que no tengan explicación en los datos.
3. **Instalar en el reporte oficial** todos los ajustes de las dos etapas.
4. **Eliminar** los objetos de trabajo `TMP_` de la base de producción.
