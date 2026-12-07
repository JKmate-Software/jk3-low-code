## Context

Ver `proposal.md` (Why) y `specs/libroivacompras/impresion-y-exportacion/spec.md`.

- El botón Imprimir (`CONTROL_FORM_10080841_CLICK`) invoca `SR_Libro_IVA_Compra_ARG` (11174183) para
  `PRJ_ARGENTINA` **y** `PRJ_CHILE`. El reporte tiene una sola `StiDataBand` (`Data`, 0,4 cm de alto,
  17 textos) ligada a `LIST_LIBRO_IVA_COMPRA_ARG_FMT`; títulos, subtotales, transportes y total son
  filas del SP que se distinguen por `TIPO_BANDA` y se estilan con `Conditions` en cada texto.
- La paginación la hace el SP: cada `TAM_PAGINA` filas emite "Subtotal", título y "Transporte
  anterior:". Hoy `TAM_PAGINA1 = TAM_PAGINA_OTRAS = 41`, que sale de la hoja: 21,01 − 3,0 de márgenes
  − 1,4 del encabezado = 16,61 cm ÷ 0,4 = 41,5.
- La hoja A4 apaisada ya está llena: las columnas llegan a 27,6 de los 27,69 cm útiles.
- SQL base: los dos SPs que armó Carolina Guerra sobre la base de Cepar. `PROC_GET_IVA_COMPRAS_GRAL`
  en DESARROLLO es idéntico al de `aires-paz-test`. `LIST_LIBRO_IVA_COMPRA_ARG_FMT` de DESARROLLO
  tiene además el cambio del ticket 75270 (título de páginas siguientes con `PROC_GET_TIPO_DOC_PRJ`)
  que la versión de Carolina no trae.
- Mockup con datos reales: `workspace/75491/mockup-libro-iva-compras-neto-alicuota.html` (y `.png`).

## Goals / Non-Goals

**Goals:** neto por alícuota en el PDF argentino sin cambiar de tamaño de hoja; PDF de Chile idéntico
al actual; un solo SP de listado para los dos países.

**Non-Goals:** formato del Excel (títulos legibles, quitar columnas vacías); selector de formato;
prorratear el neto cuando una misma línea tiene dos alícuotas de IVA; el redondeo de otros libros.

## Decisions

### D1. Dos renglones por fila dentro de la misma banda (opción A)

Banda `Data` de 0,8 cm. Por cada columna de alícuota `n`:
- Texto nuevo `NETO_ALICUOTAn` en `X` de su impuesto, `Y = 0`, 1,4 × 0,4, copia de `Text32`
  (alineación derecha, letra 7, condiciones por `TIPO_BANDA`).
- `MONTO_ALICUOTAn` (Text32–35, Text1, Text2) baja a `Y = 0,4`.

Los 11 textos fijos (Text20–31: fecha, código, número, razón social, sigla, documento, neto, no
gravado, exento, otros, total) pasan a alto 0,8 con `VertAlignment = Top`, para quedar en la línea del
neto. Posiciones X y anchos sin cambios:

| n | X | Neto (Y 0) | Impuesto (Y 0,4) |
|---|---|---|---|
| 1 | 16,0 | `TextNeto1` nuevo | Text32 |
| 2 | 17,4 | `TextNeto2` nuevo | Text33 |
| 3 | 18,8 | `TextNeto3` nuevo | Text34 |
| 4 | 20,2 | `TextNeto4` nuevo | Text35 |
| 5 | 21,6 | `TextNeto5` nuevo | Text1 |
| 6 | 23,0 | `TextNeto6` nuevo | Text2 |

Bordes (condiciones):
- Título y encabezados (`TIPO_BANDA` 7 y 2–3): borde inferior solo en los impuestos y en los fijos
  (alto 0,8). En los netos `BorderSides = None`, para que no se dibuje una raya entre "Neto IVA 21" e
  "IVA 21".
- Subtotal, transporte y total (`TIPO_BANDA` 4–5): borde superior solo en los netos y en los fijos.
  En los impuestos `None`.

En los 12 textos de alícuota (netos e impuestos) se activa `ShrinkFontToFit`. Así los importes de 7
dígitos y los títulos largos ("PERCEPCION DE IVA") achican la letra en vez de cortarse, que es lo que
pasa hoy.

Diccionario: `NETO_ALICUOTA1..6` (`System.String`) en el data source `LIST_LIBRO_IVA_COMPRA_ARG_FMT`.

*Alternativas:* papel oficio en un renglón (letra 6, importes de 1,2 cm al límite, columnas vacías
de neto ocupando lugar); sacar columnas (requiere aprobación contable). Se descartan: la opción A
mantiene la hoja y la letra.

### D2. Formato genérico con reporte propio, clonado antes de modificar

`SR_Libro_IVA_Compra` se crea con `crear_reporte(codReporteWebPlantilla = 11174183)` **antes** de
tocar el JSON de `SR_Libro_IVA_Compra_ARG`, así nace con el diseño actual. Si el clon no copia los
datasets, se asignan `PROC_ENCAB_REPORT_CONTABLE` (112463) y `LIST_LIBRO_IVA_COMPRA_ARG_FMT`
(111741599) con `agregar_webservice_reporte`, y se linkea al formulario con
`linkear_reporte_formulario`. El JSON de respaldo
(`db-scripts/LibroIVACompras/rollback/20261207-SR_Libro_IVA_Compra_ARG-11174183-backup.json`) sirve
de referencia para verificar que el clon es idéntico.

El nombre no lleva país: es el formato de toda base sin `PRJ_ARGENTINA` (hoy Chile; mañana, un país
nuevo sin formato propio). El de Argentina conserva el sufijo `_ARG`. Se descartó el nombre con sufijo `_CHI`.

*Alternativa:* dejar el reporte actual para Chile y crear uno nuevo para Argentina. Se descarta: el
desarrollador pidió modificar `SR_Libro_IVA_Compra_ARG`, y su nombre ya dice ARG.

### D3. Tamaño de página por país en el SP

`LIST_LIBRO_IVA_COMPRA_ARG_FMT` decide `TAM_PAGINA1`/`TAM_PAGINA_OTRAS` con
`TABLA_PRECOMPILADORES`, igual que `PROC_GET_TIPO_DOC_PRJ`: 20 si existe `PRJ_ARGENTINA` (16,61 ÷ 0,8
= 20,8), 41 en el resto. No se agrega un parámetro de entrada: así no cambian el webservice ni las
llamadas.

*Alternativa:* parámetro `FILAS_POR_PAGINA` que envíe el reporte. Se descarta: cambia la firma
(riesgo ALTO) y los dos reportes la tendrían que mandar.

### D4. Fusión de los SPs de Carolina

- `PROC_GET_IVA_COMPRAS_GRAL`: el script de Carolina tal cual, más el encabezado
  Nombre/Descripción/Última modificación.
- `LIST_LIBRO_IVA_COMPRA_ARG_FMT`: el script de Carolina, más:
  - el título de las páginas siguientes con `SELECT P.TIPO_DOCUMENTO FROM PROC_GET_TIPO_DOC_PRJ P
    INTO :CUIT;` en lugar de `CUIT = 'CUIT';` (75270, task 4.4);
  - D3;
  - encabezado de comentario.

Primero se aplica `PROC_GET_IVA_COMPRAS_GRAL`, porque `LIST_...` lee sus columnas nuevas.

### D5. Evento Imprimir

En `CONTROL_FORM_10080841_CLICK` se separa la rama `PRJ_ARGENTINA || PRJ_CHILE`. Se elige el nombre
del reporte con `existePrecompilador("PRJ_ARGENTINA") ? 'SR_Libro_IVA_Compra_ARG' :
'SR_Libro_IVA_Compra'`, y se mantienen `NOMBRE_REPORT` y el resto de los parámetros.

## Risks / Trade-offs

- [Una línea con dos alícuotas de IVA suma su neto en las dos columnas] → En `aires-paz-test` hay 2
  casos históricos (2017 y 2021) y 0 en 2026; en DESARROLLO, 2 de prueba. Se documenta; no se
  prorratea.
- [Una alícuota no IVA marcada `ES_IVA = 1`, p. ej. "RETENCION GANANCIAS" en 2017, genera una columna
  "Neto ..."] → Es un dato mal cargado. Solo aparece si el período lo incluye.
- [El reporte o el SP cambiados por separado: transporte desfasado] → En DESARROLLO se aplican en
  la misma tanda. En la migración a clientes se suben juntos.
- [El doble de hojas en Argentina] → Lo aceptó el desarrollador al elegir la opción A.
- [`ShrinkFontToFit` puede dejar letra muy chica con importes de 9 dígitos] → Se verifica con datos
  reales. Si no se lee, se pasa a dos renglones de título o se angosta otra columna.
- [El Excel argentino suma 15 columnas técnicas] → Está fuera de alcance por decisión. Queda en el
  spec y en el mensaje al cliente.

## Migration Plan

1. Respaldo del JSON (hecho) y de los dos SPs en `rollback/`.
2. Clon `SR_Libro_IVA_Compra`.
3. SPs en DESARROLLO (con ok, `jkmate-apply`).
4. JSON de `SR_Libro_IVA_Compra_ARG`.
5. Evento Imprimir.
6. Pruebas en DESARROLLO (Argentina) y en VU testing (Chile).

**Rollback:**
- Reponer el JSON de respaldo con `modificar_json_reporte`.
- Correr los scripts de `rollback/`.
- Volver el evento a su versión anterior (`PROCESOS_SIS_CONTROL_EVENTOS` guarda las versiones).
- `SR_Libro_IVA_Compra` puede quedar sin uso.
