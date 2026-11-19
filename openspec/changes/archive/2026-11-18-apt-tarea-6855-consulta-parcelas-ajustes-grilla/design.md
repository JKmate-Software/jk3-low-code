# Design

## Context

- `BTN_BUSCAR_CLICK` (`eventos/111161051-111161095-BTN_BUSCAR_CLICK.js`) tiene dos ramas: con
  `PRJ_SANTA_ROSA` llama a `listarConsultaParcelaAse`, arma `ESTADOF` (HTML con fondo `COLOR_WEB`) y
  llena con `GrillasJKMT.llenarGrillaConPost`; sin el precompilador (TEPIC) llama a
  `listarConsultaParcela` y vuelca la respuesta directo con `FuncionesGrillas.llenarGrilla`, sin
  `ESTADOF`. Por eso la columna "Estado" sale vacía en TEPIC.
- El formulario no tiene evento `SCRIPTS` (cod 1030) ni `ONPINTARCELDA` en la grilla.
- `LIST_CONSULTA_PARCELAS` con costo ya está en DESARROLLO (reaplicado el 2026-11-18 con la etiqueta
  del change archivado `ap-ticket-75146-costo-parcela-consulta-parcelas`); tepic-prod tiene la versión
  sin costo.

## Goals / Non-Goals

**Goals:**
- Una sola preparación de resultados (estado y fechas) para ambas ramas.
- Que el SP con costo llegue a prod por el circuito de migraciones de este change.

**Non-Goals:**
- Cambiar la lógica de `LIST_CONSULTA_PARCELAS` o el criterio del filtro `tipo_estado`.
- Unificar las dos ramas de webservice (`listarConsultaParcelaAse` sigue exclusivo de Santa Rosa).

## Decisions

- **Función en `SCRIPTS`**: `prepararResultadosParcelas(resultados)` en un evento `SCRIPTS` nuevo
  (`crear_evento_formulario`, cod 1030); ambas ramas la llaman antes de llenar la grilla. Sigue la
  convención JK3 (funciones en `SCRIPTS`, eventos solo llaman). Alternativa descartada: duplicar el
  código en cada rama.
- **Formato de fechas** con el patrón pedido, protegido para vacíos:
  ```js
  let formatearFecha = function (valor) {
      return valor ? moment(valor).format("DD/MM/YYYY") : "";
  };
  resultados = resultados.map(objeto => ({
      ...objeto,
      FECHA_PEDIDO: formatearFecha(objeto.FECHA_PEDIDO),
      FECHA_COLOCACION: formatearFecha(objeto.FECHA_COLOCACION),
      FECHA_DESDE_COSTO: formatearFecha(objeto.FECHA_DESDE_COSTO)
  }));
  ```
  Sin guarda, `moment(null)` devuelve "Invalid date". Alternativa descartada: `ONPINTARCELDA` en la
  grilla (más eventos para el mismo resultado y el buscador de la grilla filtraría sobre el ISO).
- **`ESTADOF`**: se arma con la plantilla `<div style='...background-color:#[COLOR]'>[ESTADO]</div>`
  (patrón existente de la rama Santa Rosa, con `[MARCADOR]` + `.replace()`); sin `COLOR_WEB` se
  devuelve solo el texto. El estilo inline es de presentación de celda, no de ancho de layout.
  El `if` de "Anulado" de la rama Santa Rosa tiene ambas ramas iguales: se reemplaza por la función
  común (mismo resultado).
- **Columna "Color Web"**: `eliminar_columna_grilla` sobre `CONTROL_GRID_111161097_10` (decisión del
  desarrollador). `COLOR_WEB` sigue en la respuesta del SP.
- **SP a prod**: se reaplica en DESARROLLO el mismo `CREATE OR ALTER` con `change` =
  `apt-tarea-6855-consulta-parcelas-ajustes-grilla` para que `DB_AUDITORIA_CAMBIOS` lo asocie a este
  change y `jkmate-archive` lo suba a ClienteFlutterMigraciones. No cambia el comportamiento en
  DESARROLLO.
- **`alert(error)`** de los callbacks de error se reemplaza por `BSAlert` al reescribir el evento
  (convención; mismo mensaje).

## Risks / Trade-offs

- [El formato de fecha cambia el valor que ve el buscador de la grilla (`activarBuscador`)] → Es lo
  deseado: el usuario busca "07/03/2025" tal como lo ve.
- [`moment` interpreta el ISO sin zona como hora local] → Las fechas son `DATE` (medianoche), sin
  riesgo de correrse de día al formatear solo la fecha.
- [La migración del SP llega a prod antes que el formulario, o al revés] → Ambos son compatibles:
  las columnas de costo vacías no rompen la grilla, y el SP nuevo solo agrega campos.

## Migration Plan

1. DESARROLLO: reaplicar el script (task 1), cambios de formulario y compilar.
2. Al archivar: `jkmate-archive` adopta y sube el DDL a ClienteFlutterMigraciones; el pase del
   formulario a prod sigue el circuito habitual.
3. Rollback del SP: `db-scripts/consultaDeParcelas/rollback/20261029-alterar-list-consulta-parcelas-costo-rollback.sql`
   (versión sin costo, la que hoy tiene prod).
