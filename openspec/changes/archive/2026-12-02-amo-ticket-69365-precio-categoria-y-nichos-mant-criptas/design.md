## Context

- `PROC_INS_MANT_CRIPTAS_MASIVO` v4 (aplicado el 2026-10-13) graba `USAR_PRECIOS_CATEGORIA = 0`. Fue
  la Decisión 5 del change `2026-10-13-amo-alta-masiva-mantenimiento-criptas`: la fuente del precio
  tenía que ser la lista de precios en el primer cargo y en las cuotas siguientes. El riesgo "Precio
  congelado en la configuración" quedó aceptado y la actualización, fuera de alcance.
- Según ese design, el proceso anual (`GENERAR_CUOTAS_PERIODICAS`):
  - con `USAR_PRECIOS_CATEGORIA = 1`, cobra `SUM(CAT_CUOTAS_SERVICIOS.IMPORTE)` vigente a la fecha
    de la cuota;
  - con 0, cobra `CONFIG_CUOTAS_PER_FECHAIMPORTE` vigente y, si no hay, `IMPORTE`.
- Datos de `tepic-or-test` (capturas del desarrollador, 2026-11-25):
  - todas las configuraciones activas de la categoría "Mantenimiento" de ALAMO, LA FE y los MODULO
    tienen `USAR_PRECIOS_CATEGORIA = 1`;
  - la categoría tiene un solo artículo, `SERVADD-0030`, con `CAT_CUOTAS_SERVICIOS.IMPORTE` = 1575
    y precio en la lista 3 = 1575;
  - el alta masiva generó 2 configuraciones activas con `USAR_PRECIOS_CATEGORIA = 0`.
- En DESARROLLO, el único SP que actualiza importes de forma masiva (`ACTUALIZAR_IMPORTE_CUOTA_PER`)
  tiene todos sus `UPDATE`/`INSERT` comentados. Hoy nada actualiza el precio de una configuración
  con `USAR_PRECIOS_CATEGORIA = 0`.
- Nichos (`tepic-or-test`, consulta 10): las parcelas de 30 × 30 (MODULO I a XXI y III a XVIII)
  tienen todas obra finalizada, el 90 % ya tiene mantenimiento de la misma categoría y la cuota
  anual máxima de 2026 es 1575. `PRV_GET_CRIPTA_INI_MANT` no filtra por tipo de parcela.

## Goals / Non-Goals

**Goals:**
- Que las cuotas de los años siguientes del alta masiva se cobren igual que las del alta
  individual, para que un aumento del mantenimiento les llegue a todas.
- Corregir las configuraciones ya generadas.
- Que la pantalla y sus mensajes hablen de criptas y nichos.

**Non-Goals:**
- Cambiar el origen del primer cargo proporcional: sigue saliendo de la lista de precios.
- Modificar el proceso anual, el alta individual, `ACTUALIZAR_IMPORTE_CUOTA_PER` o la forma en que
  Tepic sube precios.
- Filtrar o distinguir criptas de nichos: no hay un campo de tipo y no hace falta, porque los dos
  tipos pagan lo mismo con la misma plantilla.
- Renombrar el proceso, los IDs de controles (`PANEL_CRIPTAS`, `GRILLA_CRIPTAS`), las funciones
  `MANT_CRIPTAS_*` o los SP.
- Cambiar el texto del aviso en `MENSAJES_CLIENTES`.

## Decisions

### Decisión 1: `USAR_PRECIOS_CATEGORIA = 1` en el alta masiva
Se graba 1, el valor de la plantilla y del alta individual, en vez de 0.
- **Por qué:** es lo que usan todos los mantenimientos existentes. Un aumento del importe de la
  categoría, el mecanismo que ya cubre a los unos 3000 existentes, alcanza también a los del alta
  masiva. Hoy el importe no cambia: la categoría y la lista dan 1575.
- **Alternativa descartada:** dejar 0 y sumar una herramienta que cargue filas nuevas en
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` en cada aumento. Es más desarrollo y deja dos formas de subir el
  precio para el mismo mantenimiento.
- **Alternativa descartada:** copiar el valor de `PLANTILLAS_CUOTAS_PERIODICAS.USAR_PRECIOS_CATEGORIA`.
  Hoy da lo mismo (1 en todas las de mantenimiento), pero el comportamiento quedaría atado a una
  configuración que el formulario no controla. Se graba el literal 1.

### Decisión 2: el resto de las escrituras no cambia
Siguen igual:
- el primer cargo, desde la lista de precios;
- `CUOTAS_PERIODICAS_SERVICIOS`, con el precio de lista;
- la fila de `CONFIG_CUOTAS_PER_FECHAIMPORTE`, como registro del precio del alta, igual que el alta
  individual (ALAMO tiene esas filas con `USAR_PRECIOS_CATEGORIA = 1`).

Cambiar solo el flag reduce el cambio a una línea de lógica y deja todo lo demás como en la v4.

### Decisión 3: corrección por `UPDATE` idempotente
`UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql` pasa a 1 las configuraciones que cumplen todo esto:
- no tienen `FECHA_BAJA`;
- tienen `USAR_PRECIOS_CATEGORIA = 0`;
- tienen su aviso del alta masiva en `MENSAJES_CLIENTES`
  ('Alta masiva de mantenimiento de cripta (configuracion N)'), el mismo criterio que
  `UPD_CONFIG_MANT_CRIPTAS_MASIVO.sql`.

Una segunda corrida no encuentra filas. El rollback vuelve a 0 las configuraciones del alta masiva
con 1: todas las versiones anteriores grababan 0, así que el inverso es exacto si se corre antes de
generar altas con la v5. Las configuraciones dadas de baja no se tocan, porque el proceso anual no
las cobra.

### Decisión 4: textos "cripta o nicho" sin tocar identificadores
Cambian solo textos visibles:
- los cuatro `MOTIVO` de `PRV_GET_CRIPTA_INI_MANT`;
- los mensajes de `BSAlert`/`BSConfirm` de `FORM_SCRIPTS`;
- el `TITULO` de `PANEL_CRIPTAS` y `GRILLA_CRIPTAS`.

El aviso de `MENSAJES_CLIENTES` queda igual, porque los scripts de corrección y sus rollbacks
identifican las altas masivas por ese texto exacto.

Los textos nuevos de los SP no pueden tener caracteres por encima de U+00FF (trigger
`DDL_AUDITAR_DB`). Se escriben sin acentos, como los motivos actuales.

### Decisión 5: `PROC_LIST_CRIPTAS_INI_MANT` ignora las fechas de construcción (2026-12-01)
En Tepic, por la pantalla, la búsqueda no trae nada: el formulario ya no manda
`P_FECHA_CONS_DESDE`/`HASTA` y el servidor de webservices les asigna una fecha en vez de `NULL`.
Verificado con 390 candidatas en JORDAN directo en la base y `Table` vacía en `wsmetodo`.
- **Se corrige en el SP**: la v5 deja de aplicar esos dos filtros y los parámetros quedan en la
  firma, así el webservice no cambia.
- **Alternativa descartada:** que el JS los mande explícitamente vacíos. No se sabe cómo convierte
  el servidor un parámetro vacío, y la pantalla ya no usa esos filtros. Aprobado por Andres Pelaez.

## Risks / Trade-offs

- **[Números de ubicación omitidos]** → Directo en la base, `P_UBIC_NRO_DESDE/HASTA = 0` también da
  0 candidatas. Si después de la v5 la búsqueda sin números tampoco trae nada, el servidor también
  convierte los enteros omitidos, y se evalúa el mismo tratamiento para `P_UBIC_NRO_*`.

- **[Supuesto no confirmado: Tepic sube el mantenimiento en el importe de la categoría]** → Lo
  respaldan los datos: todos los mantenimientos existentes cobran por categoría. Andres Pelaez no
  confirmó. Si Tepic subiera el precio solo en la lista 3, los mantenimientos existentes tampoco lo
  tomarían. Sería un problema general, ajeno a este change, y el alta masiva quedaría igual que el
  resto.
- **[Primer cargo y cuotas siguientes desde fuentes distintas]** → El primer cargo sale de la lista y
  las cuotas siguientes, de la categoría. Si algún día difieren, el proporcional se calcula sobre la
  lista. Hoy son iguales (1575). La tarea #6199 pedía la lista como fuente: se mantiene para el
  primer cargo.
- **[Texto del motivo como contrato]** → El formulario muestra `MENSAJE_ERROR` tal cual. No hay
  otro consumidor de `PRV_GET_CRIPTA_INI_MANT` fuera de este formulario.
- **[Tepic fuera de este flujo]** → Los scripts se aplican en DESARROLLO con `jkmate-apply`. En
  Tepic los corre el desarrollador a mano, en el orden de las tasks, sin moverlos a `aplicados/`.

## Migration Plan

1. Respaldar en `rollback/` el DDL actual de `PROC_INS_MANT_CRIPTAS_MASIVO` (v4) y
   `PRV_GET_CRIPTA_INI_MANT` (v2).
2. Aplicar `PRV_GET_CRIPTA_INI_MANT-v3.sql` y `PROC_INS_MANT_CRIPTAS_MASIVO-v5.sql`. Son
   independientes porque las firmas no cambian.
3. Aplicar `UPD_USAR_PRECIOS_CAT_MANT_MASIVO.sql`: control previo, `UPDATE` y control posterior.
4. Cambiar los títulos con `modificar_control`, editar `FORM_SCRIPTS` y llamar a
   `compilar_y_previsualizar`.

Rollback: restaurar los dos SP desde `rollback/` y correr el `UPDATE` inverso del encabezado del
script de corrección.

## Open Questions

- (Supuesto, ver Risks) ¿Tepic sube el mantenimiento en el importe de la categoría? Lo responde
  Andres Pelaez o el cliente. No bloquea: con cualquiera de las dos respuestas, alinear con el alta
  individual no empeora nada.
