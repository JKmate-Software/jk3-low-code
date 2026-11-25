## Context

`reporteConfigListadoRetenciones` (1117490) es un JSON Stimulsoft 2020, A4 vertical, 18 cm útiles. Estructura
actual (DESARROLLO = flores-test):

```
ReportTitle       Text8 {INFO_REPORTE.DESCRIPCION} [4.31,1.6,9.4,0.6] f12 Bold → se corta
GroupHeaderBand1  cond {CODIGO_PROVEEDOR} → títulos de columna (Text3..Text16)
 GroupHeaderBand2 cond {REGIMEN}          → "Regimen: {REGIMEN}"
  Data            Prov 0.2/1.8 | Cuit 2.4/1.8 | Fecha 4.6/1.4 | Comp 6.4/2.4 | CompPago 9.2/3.0
                  | Total 12.6/1.4 | Base 14.4/1.4 | Ret 16.2/1.6          (X/ancho, f7 Bold)
 GroupFooterBand1 "Total Proveedor:" + Sum(Base), Sum(Ret)   ← empareja con REGIMEN
GroupFooterBand2  "Total Regimen:"   + Sum(Base), Sum(Ret)   ← empareja con PROVEEDOR
Footer            "General:"         + Sum(Base), Sum(Ret)
```

Stimulsoft empareja los pies de grupo en orden inverso al de las cabeceras: el primer pie después de los
datos cierra el grupo más interno. Por eso las etiquetas actuales están invertidas.

## Goals / Non-Goals

**Goals:** cambios solo de diseño en el JSON del reporte (posición, tamaño y texto de componentes existentes,
más los nuevos de la cabecera de proveedor).

**Non-Goals:** tocar `PROC_LIST_RETENCIONES`, `wsListRetenciones`, `datosReporteConfigListadoRetenciones`, el
formulario 111741409 o el orden de los grupos; pasar a hoja horizontal; cambiar fuentes.

## Decisions

1. **Proveedor en la cabecera del grupo externo** (decisión del desarrollador, opción A). La cabecera ya se
   repite por proveedor y ya lleva los títulos de columna. Se agrega una línea superior:
   `Proveedor: {wsListRetenciones.CODIGO_PROVEEDOR} - {wsListRetenciones.RAZON_SOCIAL}` (≈ X 0.2, ancho 12.4,
   f9 Bold) y `CUIT: {wsListRetenciones.CUIT}` (≈ X 12.8, ancho 5.0, alineado a la derecha). La banda pasa
   de 0.8 a ≈ 1.4 cm y los títulos de columna bajan a la segunda línea.
   Descartadas: columna ancha por fila (B), que no deja lugar para ensanchar importes, y hoja horizontal (C).
2. **Columnas nuevas del detalle** (sin Proveedor ni Cuit), mismas X en títulos y totales:

   | Columna | X | Ancho | Alineación |
   |---|---|---|---|
   | Fecha | 0.2 | 1.6 | izq. |
   | Comprobante | 2.0 | 3.0 | izq. |
   | Comprobante Pago | 5.2 | 3.0 | izq. |
   | Total P. | 8.6 | 2.8 | der. |
   | Base | 11.8 | 2.8 | der. |
   | Impuesto Retenido | 15.0 | 2.8 | der. |

   2,8 cm alcanzan holgados para 14 caracteres en f7 Bold (≈ 2,0 cm). Las sumas de los pies (Text26/27,
   Text29/30, Text32/33) toman la X y el ancho de Base y de Impuesto Retenido.
3. **Título**: Text8 pasa a ocupar el ancho entre las líneas verticales del recuadro (≈ X 1.1, ancho 16.0),
   centrado, misma fuente.
4. **Etiquetas de los pies**: solo se intercambian los textos (Text17 → "Total Regimen:", Text28 →
   "Total Proveedor:"), sin mover las bandas, así cada suma sigue en el grupo que ya totalizaba. Sin tildes,
   igual que el "Regimen:" existente, para no arriesgar problemas de codificación.
5. **Edición**: `obtener_json_reporte` → editar el JSON → `modificar_json_reporte`, siguiendo
   `skills/editar_json_reporte.md` (cualquier formulario montado la trae). Backup del JSON original en el
   scratchpad antes de modificar.

## Risks / Trade-offs

- [DESARROLLO tiene una sola retención (Gananciales, 29/01/2025)] → la vista previa valida el diseño con un
  proveedor. Varios proveedores o regímenes y los importes grandes se revisan por medidas en el JSON y se
  confirman con la impresión real en Flores al instalar.
- [Cambio visible para todos los clientes del reporte estándar] → es aditivo: no quita información (código y
  CUIT siguen, en la cabecera) y no cambia parámetros.
- [Edición manual de un JSON de ~55 KB] → modificar solo los componentes nombrados y comparar el JSON antes
  y después (diff de componentes) antes de `modificar_json_reporte`.

## Migration Plan

Se publica con la versión. Rollback: volver a cargar con `modificar_json_reporte` el JSON original guardado.
