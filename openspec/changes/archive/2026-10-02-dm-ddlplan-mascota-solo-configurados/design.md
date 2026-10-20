## Context

Ver proposal.md (Why). Estado actual en `eventos/111161007-FORM_SCRIPTS.js`:

- `CargarCategoriaAfiliado()` llama a `PROC_GET_CAT_AFILIADOS` con `CallWebService` y vuelca
  `COD_CATEGORIA`/`DESCRIPCION` en `ddlCategoriaAfiliado`. El dataset también trae `PARENTESCO`
  (`COALESCE(PARENTESCO, '')`), pero hoy se descarta.
- `cargarPlanesXCategoria(codPlanForzado)` llama a `ws_crm_get_planes_compatibles` de forma síncrona,
  filtra `VIGENTE == 1`, cruza con `obtenerPlanesXEntidad()` si hay convenio y, si llega
  `codPlanForzado` y no está en la lista, lo agrega con el texto de la opción que tenía `ddlPlan`.
  La usan `DDLCATEGORIAAFILIADO_CHANGE` (sin argumento) y `EditarFilaAfiliado()` (con el plan
  guardado).
- `PROC_GET_PLANES_SERV_COMPAT_CAT`, rama `PRJ_PLENITUD`:
  - Si la categoría tiene filas en `PLAN_SERV_SOC_CAT_AFILIADO`, devuelve esas filas con
    `COD_PRODUCTO` y `PRODUCTO` en `NULL`. Incluye planes no vigentes, con `VIGENTE` = 0.
  - Si no tiene filas (`ENTRO = 0`), devuelve el fallback: los planes de la categoría de producto
    del titular, o todos los planes con producto. En ambos casos las filas traen `COD_PRODUCTO`
    informado (`INNER JOIN PRODUCTOS_SERV_SOC`).

## Goals / Non-Goals

**Goals:**
- Aplicar la regla de mascota dentro de `cargarPlanesXCategoria`, para que el alta y la edición
  la compartan sin tocar a quien llama a la función.

**Non-Goals:**
- Cambiar el SP, el webservice o los formularios CRM.
- Agregar avisos (`BSAlert`) cuando la lista queda vacía.

## Decisions

1. **Detectar la mascota por `PARENTESCO`.** `CargarCategoriaAfiliado()` guarda el dataset de
   `PROC_GET_CAT_AFILIADOS` en una variable global del script (`let`, junto a las demás globales
   del formulario). Una función `esCategoriaMascota(codCategoria)` busca la categoría en ese dataset
   y compara `PARENTESCO` con `'MASCOTA'`, después de `trim()` y `toUpperCase()`.
   - Alternativa descartada: comparar contra `COD_CATEGORIA` 45 o contra la descripción. El código
     cambia según la base, y la descripción es texto libre.
   - Alternativa descartada: otra llamada a la BD por cada cambio de categoría. El dato ya llega
     al cargar el combo.
2. **Separar configurados de fallback por `COD_PRODUCTO`.** Con
   `existePrecompilador("PRJ_PLENITUD")` y categoría mascota, sobre la respuesta del webservice se
   toman solo las filas con `COD_PRODUCTO` vacío (`null`, `undefined` o `""`): esas son las filas
   de `PLAN_SERV_SOC_CAT_AFILIADO`. Esa lista (`planesMascota`, con vigentes y no vigentes) sirve
   para dos cosas:
   - La lista del combo es `planesMascota` filtrada por `VIGENTE == 1`, y después el cruce con el
     convenio, sin cambios.
   - Con `codPlanForzado`, el plan guardado se agrega solo si está en `planesMascota`. En ese caso
     su texto sale de la fila del webservice (`DESCRIPCION`), no de la opción de `ddlPlan`. Si no
     está, no se agrega, y `ddlPlan` queda vacío porque `existePlan` es `false`.
   - Alternativa descartada: modificar el SP para que no use el fallback con mascota. También
     cambiaría `crm_paso2` y `crm_cotizacion_adicionales`, y además requiere un script de BD. El
     pedido se limita a este formulario.
3. **Sin cambios en quien llama.** `DDLCATEGORIAAFILIADO_CHANGE` y `EditarFilaAfiliado()` siguen
   llamando a `cargarPlanesXCategoria` igual que hoy. La regla depende solo de la categoría
   seleccionada al momento de la llamada.
4. **Estilo.** Se siguen las convenciones de JS de JK3 (`jk3-javascript-conventions`): `let`,
   jQuery para el DOM, `BSAlert` para errores (el existente), sin `alert`. El código anterior que se
   reemplace se comenta con la fecha, siguiendo el estilo del archivo.

## Risks / Trade-offs

- [La distinción por `COD_PRODUCTO` depende de un detalle interno del SP] → Queda documentado en
  un comentario junto al filtro. Si el SP cambia, o si se quiere la misma regla en CRM, conviene
  mover la regla al SP (rama Plenitud: con `PARENTESCO = 'Mascota'` y `ENTRO = 0`, no devolver
  nada).
- [Si `CallWebService` falla o devuelve vacío, el dataset de categorías no se guarda] →
  `esCategoriaMascota` devuelve `false` y el comportamiento es el de antes del cambio. No bloquea
  la carga del modal.
- [En DESARROLLO no hay `PRJ_PLENITUD` y el único plan de mascota está vencido] → La verificación
  funcional se hace en una base Plenitud. En DESARROLLO solo se verifica que el formulario compile,
  abra y que el cambio de categoría siga funcionando para las demás categorías.
- [Una mascota editada con un plan que no es de mascota abre con `ddlPlan` vacío] → Es el
  comportamiento pedido. El usuario tiene que elegir un plan válido antes de guardar.
