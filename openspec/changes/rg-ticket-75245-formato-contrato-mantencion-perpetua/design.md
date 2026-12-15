## Context

Ver proposal.md (Why). Estado actual del JSON de `contratoMantencionPerpetuaVU` (Stimulsoft 2020,
~1 MB, casi todo imágenes en base64):

- 5 `StiPage` A4 (21 × 29,7 cm), márgenes 1 cm; unidad: centímetros.
- Maquetación fija: cada hoja tiene su `HeaderBand` (hoja 1: `HeaderBand6`, 19 cm de alto,
  `CanGrow: false`) con las cláusulas en posiciones absolutas y un `DataBand` vacío; pie en
  `PageFooterBand*` con logo e "Valles Unidos SpA - Lo Echevers 4900...".
- Cláusulas como `StiText` con `AllowHtmlTags` (`<div align="justify">`), 9 pt en la hoja 1 y 11 pt en
  las hojas 2-4; títulos de cláusula en 11 pt negrita; grilla de la hoja 1 (~60 `StiText` sin fuente,
  es decir 8 pt por defecto, filas de 0,4 cm) dibujada con ~50 líneas y 3 rectángulos.
- Ningún componente define familia de fuente (default Arial).
- La versión vigente en `valles-unidos-test` (COD_MODIFICACION 3) tiene el mismo largo
  (1.042.053 caracteres) que la de DESARROLLO (COD_MODIFICACION 1, copiada el 2026-11-04).

Área útil: pasa de 19 × 27,7 cm a 16,59 × 22,94 cm; con 12 pt e interlineado 1,5 el texto ocupa ~3×
más alto. Estimado: de 5 a ~8 hojas.

## Goals / Non-Goals

**Goals:**
- Cumplir el estándar de formato en todo el reporte (ver spec).
- Que el texto fluya entre páginas solo, para que un cambio futuro de redacción no obligue a rearmar
  hojas.

**Non-Goals:**
- Cambiar la redacción de las cláusulas, los datos o los datasources.
- Los reportes de sepulturas y descanso de cenizas (otras etapas del ticket).
- Pasar el reporte a la base del cliente (se hace por el circuito habitual de pase, fuera del change).

## Decisions

1. **Editar el JSON fuera de línea y subirlo entero con `modificar_json_reporte`** (no en el
   diseñador web). El volumen de componentes (≈130 textos, ≈80 primitivas) hace que un script de
   transformación sobre la copia de trabajo sea reproducible y revisable; los ajustes finos de
   posiciones de la grilla se terminan en el diseñador (`abrir_vista_previa_reporte`) si hace falta.
   Alternativa descartada: rehacer todo a mano en el diseñador (lento, no reproducible).
2. **Archivos**:
   - Respaldo intocable: `db-scripts/contrato_mantencion_perpetua_vu/rollback/contratoMantencionPerpetuaVU-rollback.json`
     (salida de `obtener_json_reporte`, COD_MODIFICACION vigente).
   - Copia de trabajo: `db-scripts/contrato_mantencion_perpetua_vu/trabajo/contratoMantencionPerpetuaVU-formato-carta.json`.
   El rollback es volver a subir el respaldo con `modificar_json_reporte`.
3. **Una sola página que fluye en lugar de 5 hojas fijas**: un `ReportTitleBand` (logo, título,
   N.° y fecha de contrato), la grilla de datos en su propia banda, y cada cláusula como un `StiText`
   con `CanGrow: true` dentro de bandas `CanGrow`/`CanBreak: true` apiladas en el orden actual de las
   hojas 1→5; `PageFooterBand` único con el pie. Las firmas (hoja 4/5) van en una banda final con
   `KeepTogether` para que no se separen. Alternativa descartada: redistribuir en ~8 hojas fijas (se
   rompe con cualquier dato o texto más largo).
4. **Formato**: `PageWidth` 21,59, `PageHeight` 27,94, `Margins` {Left 3, Right 2, Top 2,5,
   Bottom 2,5}; `Font` explícito `Arial;12;;` en cuerpo y `Arial;14;Bold;` en títulos;
   `LineSpacing: 1.5` en los textos de cuerpo; en los HTML, `<div align="justify">` en todas las
   cláusulas. Si `LineSpacing` no se respeta con `AllowHtmlTags`, usar `<line-height=1.5>` en el HTML.
5. **Grilla de datos**: filas de 0,4 → ~0,65 cm, anchos reescalados al ancho útil de 16,59 cm; las
   líneas y rectángulos se reposicionan con la misma escala. Si una etiqueta + valor no entra en una
   fila, el valor pasa a la fila siguiente (preferible a achicar la fuente).

## Risks / Trade-offs

- [El reporte del cliente difiere del de DESARROLLO] → task 1.1 compara ambos antes de empezar; si
  difieren, se parte del del cliente y se avisa.
- [`LineSpacing` y HTML en Stimulsoft 2020 renderizan distinto en el visor web que en el PDF] →
  validar en PDF exportado, no solo en el visor.
- [Valores largos (domicilio, e-mail) en 12 pt desbordan la celda] → `CanGrow`/`WordWrap` en los
  valores y prueba con el contrato de datos más largos disponible.
- [Más hojas al imprimir (5 → ~8)] → es consecuencia directa del formato pedido; se avisa al cliente.

## Migration Plan

1. Respaldo → copia de trabajo → transformación → `modificar_json_reporte` en DESARROLLO.
2. Validación visual y comparación de contenido (spec).
3. Pase al cliente por el circuito habitual. Rollback: subir el respaldo.

## Open Questions

- Qué formulario o proceso invoca el reporte en el cliente (`JKMT_DONDE_SE_USA` no lo encuentra en
  DESARROLLO). No cambia el diseño porque el nombre y los parámetros se mantienen.
