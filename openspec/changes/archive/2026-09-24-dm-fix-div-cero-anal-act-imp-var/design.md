## Context

Ver `proposal.md` (Why). Dentro del `FOR ... DO` de `PROC_GET_ANAL_ACT_IMP_VAR`, cada rama del
`IF (:TIPO_DESCUENTO = 'Importe')` calcula `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC` y luego
`PORC_VARIACION_GRAL` con una división sin protección. `PROC_ACT_PORC_IMP_TEMP` ya resuelve el mismo
problema para `PORC_VARIACION` (bruto) con la convención `0 / 1000 / -1000`.

## Goals / Non-Goals

**Goals:**
- Eliminar la única división sin protección del procedure, sin cambiar su firma.
- Mantener coherencia con la convención de `PORC_VARIACION` que el usuario ya ve en la grilla.

**Non-Goals:**
- Refactorizar el resto del procedure (`FECHA_DESDE` sin uso, triple llamada a `PROC_GET_DESC_CONFIG`).
- Tocar `PROC_ACT_PORC_IMP_TEMP`.

## Decisions

1. **Convención `0 / 1000 / -1000` en vez de NULL.** NULL sería lo matemáticamente honesto, pero
   `PORC_VARIACION` ya usa esa convención en la misma grilla. Si `PORC_VARIACION_GRAL` usara otra,
   dos columnas contiguas mostrarían cosas distintas para el mismo caso. Alternativa descartada: NULL.
2. **Decidir solo por el denominador (`IMPORTE_CON_DESC = 0`) y el signo del numerador.** Copiar tal
   cual las condiciones de `PROC_ACT_PORC_IMP_TEMP` (`nuevo = 0 AND anterior = 0`, `nuevo > 0 AND
   anterior = 0`, ...) deja sin cubrir el caso "anterior = 0, nuevo < 0", que con descuento de tipo
   `'Importe'` es alcanzable y volvería a dividir por cero. Mirar el denominador cubre todas las
   combinaciones.
3. **Calcular `PORC_VARIACION_GRAL` una sola vez, después del `IF`.** Las dos ramas usan la fórmula
   idéntica. Sacarla del `IF` evita duplicar la protección y el riesgo de corregir una rama y
   olvidar la otra. Las ramas quedan calculando solo los importes de descuento.
4. **NULL se propaga igual que hoy.** La comparación `= 0` con NULL no es verdadera, así que la
   protección no se activa y la división con NULL da NULL, sin error.

## Risks / Trade-offs

- [Un usuario puede leer `1000`/`-1000` como una variación real] → Es la misma convención que ya
  tiene `PORC_VARIACION`; se documenta en el spec.
- [Denominador muy cercano a 0 pero no 0 (DOUBLE PRECISION)] → Devuelve porcentajes enormes pero no
  da error; mismo comportamiento de hoy para esos casos, fuera de alcance.

## Migration Plan

- Script `CREATE OR ALTER PROCEDURE` en `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/`.
  Se aplica en DESARROLLO tras confirmación, se valida, y luego se despliega al cliente.
- Rollback: re-aplicar el DDL actual del procedure (se guarda como comentario/copia en el mismo
  script antes de modificar).
