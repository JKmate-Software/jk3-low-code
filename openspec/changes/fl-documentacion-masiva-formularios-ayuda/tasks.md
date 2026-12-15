## 1. Preparar la estructura de seguimiento

- [x] 1.1 Crear la carpeta `docs/documentacion-ayuda-masiva/`.
- [x] 1.2 Relevar el universo vía `query_database` contra `AYUDAS_ASISTIDAS_JK3` (confirmar el nombre
      exacto de la columna identificadora de proceso contra el esquema real de la tabla) y volcarlo en
      `docs/documentacion-ayuda-masiva/seguimiento.csv` con columnas
      `cod_proceso,nombre_formulario,estado,fecha_actualizacion,notas`, todos en estado `pendiente`.
      El query SHALL traer únicamente `codProceso` con al menos un registro en esa tabla (~800) —
      nunca el listado completo de formularios del sistema (~1500); los que no tienen ningún registro
      ahí no se incluyen, no se relevan y no se tocan en este change.
      Hecho: columna confirmada `COD_PROCESO_SISTEMA_INICIO` (FK a `PROCESOS_SISTEMAS.COD_PROCESO_SISTEMA`).
      876 `cod_proceso` distintos relevados (914 filas totales en la tabla, todas `ACTIVO=1`), sin
      nombres faltantes ni duplicados.
- [x] 1.3 Correr una búsqueda automática en el MCP de documentación (por título/proceso, vía
      `detalle_articulo_helpdesk`/`listar_versiones_articulo_helpdesk`) para detectar qué
      `cod_proceso` del universo ya tienen artículo de HelpDesk publicado desde antes de este
      esfuerzo, y marcarlos `ya_existia` en el seguimiento.
      Hecho: resuelto por confirmación directa del desarrollador en vez de correr el MCP
      proceso por proceso (el spec admite verificación por MCP O por lista explícita del
      desarrollador — ver Requirement "Detección de documentación preexistente" en spec.md). El
      desarrollador confirmó que el universo completo de preexistentes es exactamente la lista de
      1.4, sin más casos a detectar.
- [x] 1.4 Pedirle al desarrollador la lista (hasta ~20) de formularios que recuerde como ya
      documentados y que la búsqueda automática (1.3) no haya detectado; incorporarlos también como
      `ya_existia`.
      Hecho: 17 `cod_proceso` marcados `ya_existia` (uno de los 18 informados, `1125015051`, no
      pertenece al universo — sin registro en `AYUDAS_ASISTIDAS_JK3` — y quedó fuera del
      seguimiento, tal como especifica el spec).

## 2. Documentar el procedimiento de lote

- [x] 2.1 Escribir `docs/documentacion-ayuda-masiva/README.md` con el procedimiento paso a paso: cómo
      filtrar `seguimiento.csv` por `estado = pendiente` para armar el próximo lote, cómo invocar
      `jkmate-document-form-ayuda` por cada `cod_proceso` del lote, y la regla de actualizar
      `seguimiento.csv` a `hecho` inmediatamente después de cada formulario individual (no al
      terminar el lote completo).
- [x] 2.2 Dejar anotado en el README que el tamaño de lote no está fijado (queda a criterio de quien
      ejecuta cada lote según el contexto disponible) y que el trabajo es secuencial: un lote/agente
      a la vez sobre el seguimiento.
      Hecho: además se dejó registrado el acuerdo puntual con el desarrollador para este esfuerzo —
      piloto de 3-5, lotes siguientes de 30.

## 3. Ejecutar un lote piloto

- [x] 3.1 Elegir un lote piloto pequeño (3 a 5 `cod_proceso` en estado `pendiente`) siguiendo el
      procedimiento recién documentado.
      Hecho: piloto de 5 — `10082106` (Listar producción por vendedor), `10082108` (Nota de
      pedido), `100384965` (Sistema Funeraria Retiro Extinto), `100384966` (Sistema Funeraria Datos
      del Finado), `100384967` (Sistema Funeraria Destino Final) — primeros 5 pendientes del CSV,
      sin otro criterio de selección (ver README).
- [x] 3.2 Invocar `jkmate-document-form-ayuda` sobre cada `cod_proceso` del piloto, actualizando
      `seguimiento.csv` a `hecho` apenas termina cada uno (no en bloque al final).
      Hecho: los 5 quedaron `hecho` — `10082106` (art. #41, solo guía usuario), `10082108` (art. #42,
      solo guía usuario), `100384965` (art. #44 usuario + #43 técnica), `100384966` (art. #45, solo
      guía usuario), `100384967` (art. #46, solo guía usuario). Guía técnica quedó fuera de alcance
      en 4 de los 5 por falta de reglas de negocio en la fuente. De paso se corrigió un bug real de la
      skill `jkmate-document-form-ayuda` (duplicaba el título del artículo dentro de `P_CONTENIDO`).
- [x] 3.3 Confirmar con el desarrollador que los artículos generados en el piloto son correctos y que
      `seguimiento.csv` quedó consistente (sin duplicados, sin faltantes) antes de continuar con los
      lotes siguientes.
      Hecho: confirmado por el desarrollador el 2026-09-14, dando por buenos el piloto de 5 y el
      primer lote de 30 corrido a continuación (35 `hecho` en total al momento de confirmar), con dos
      casos anotados `REVISAR EN PORTAL` en `seguimiento.csv` (100385023 y 100385039, posible colisión
      de `COD_ARTICULO_HELPDESK`) que quedan pendientes de revisión manual del desarrollador en el
      portal sin bloquear los lotes siguientes.

## 4. Testing

- **Testing automatizado (Playwright)**: no aplica — este change no crea ni modifica ningún
  control/formulario/browser/reporte de JK3, es un proceso de documentación sobre el HelpDesk.
- **Verificación manual**: el lote piloto (tareas 3.1-3.3) es la verificación end-to-end del
  procedimiento completo (relevamiento → detección de preexistentes → selección de lote → generación
  → actualización incremental del seguimiento). El desarrollador confirma sobre ese piloto, antes de
  escalar a los lotes siguientes sobre el resto del universo de ~800.
