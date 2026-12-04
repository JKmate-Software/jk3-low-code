## Context

Ver `proposal.md` (Why) y `docs/explorations/75270-libro-iva-compras-exento-excel-validacion.md`.

- `LIST_LIBRO_IVA_COMPRA_ARG_FMT` acumula `T_EXENTO` y lo formatea en las bandas 5 (Subtotal /
  Transporte), pero en la banda 4 (Total General) limpia `EXENTO = NULL` y no lo vuelve a asignar.
- La versión de DESARROLLO difiere de la del VCS (= VU/PF) solo en el formato de fecha del detalle
  (`'DDMMAA'` en DESARROLLO, `'DDMMAAAA'` en el VCS y en VU/PF; 20.305 vs 20.307 caracteres). El
  desarrollador confirmó que la del VCS es la última versión: DESARROLLO quedó atrasada.
- `BTN_EXPORTAR_CLICK` (evento `click` de `BTN_EXPORTAR`, `COD_PROC_SIST_CTRL_EVENTO` 355933 en
  DESARROLLO, idéntico al de VU/PF) arma `parametros` sin `ES_LIBRO_HONORARIOS`; "Imprimir"
  (`CONTROL_FORM_10080841`) y "Cargar grilla" (`CONTROL_FORM_10080839`) sí lo envían.
- DESARROLLO tiene `PRJ_FUTURO` y `PRJ_ARGENTINA`: el PDF usa la rama ARGENTINA
  (`SR_Libro_IVA_Compra_ARG`) y la exportación la rama FUTURO. La rama por defecto (Chile) del
  botón Exportar no se puede ejercitar en DESARROLLO.

## Goals / Non-Goals

**Goals:**
- Cambio mínimo en cada objeto: una sentencia en el SP, un `if` en el evento.

**Non-Goals:**
- Corregir las variables implícitas (`data`, `filtroComprobante`) ni los `alert()` del evento: es
  código existente fuera del pedido; tocarlo agranda el riesgo sin beneficio para el ticket.
- El formato del Excel y la granularidad por comprobante (ver proposal, fuera de alcance).

## Decisions

1. **Script desde la versión del VCS (`'DDMMAAAA'`).** Es la última versión del SP y la que tienen
   VU/PF: el único cambio respecto de lo desplegado es el total de Exento. Al aplicarlo, DESARROLLO
   también se pone al día con la fecha. Alternativa descartada: partir de DESARROLLO (`'DDMMAA'`), que
   al desplegarse empeoraba la fecha en VU/PF sin que nadie lo pidiera.
2. **Asignar `EXENTO` en la banda 4 con el mismo `SELECT ... FORMATO_IMPORTES_CON_SEP(:T_EXENTO ...)`**
   que ya usan las bandas 5, ubicado entre `NO_GRAVADO` y `TOTAL`. No hace falta tocar el reporte
   Stimulsoft: el campo ya está en la banda de totales y hoy recibe NULL.
3. **El flag en el JS se condiciona a no-`PRJ_FUTURO`.** La convención JK3 prohíbe enviar parámetros
   no declarados, y `PROC_GET_LIBRO_IVA_COMPRAS_FUT` no lo declara. Se reutiliza el mismo selector
   que los otros botones: `$('#rbLibroHonorario').is(':checked')`. Se envía `1` o se omite (nulo como
   omisión, no `null`).
4. **Encabezado de comentario en el SP** (`Nombre` / `Descripción` / `Última modificación`), que la
   convención Firebird exige y el SP no tenía. No cambia la firma ni el comportamiento.

## Risks / Trade-offs

- [En DESARROLLO la fecha del detalle pasa de `dd/mm/aa` a `dd/mm/aaaa`] → alinea DESARROLLO con el
  VCS; el rollback conserva la versión anterior.
- [Argentina también pasa a ver el total de Exento] → es la corrección del mismo error; consumidor
  único `SR_Libro_IVA_Compra_ARG` (riesgo MEDIO, misma firma).
- [La rama Chile del botón Exportar no se ejercita en DESARROLLO] → verificar el SP con
  `ES_LIBRO_HONORARIOS = 1` en DESARROLLO (empresa 23, jul-2026, 2 comprobantes de honorarios) y la
  rama JS en una instancia con `PRJ_CHILE` antes de cerrar.

## Migration Plan

1. Rollback: `db-scripts/LibroIVACompras/rollback/LIST_LIBRO_IVA_COMPRA_ARG_FMT-total-exento-rollback.sql`
   (DDL actual de DESARROLLO) antes de aplicar.
2. Aplicar el script en DESARROLLO (`jkmate-apply`, con ok explícito).
3. Evento JS, compilar y probar.
4. Llevarlo a VU/PF por el circuito habitual de actualización (migraciones + envío del formulario).
