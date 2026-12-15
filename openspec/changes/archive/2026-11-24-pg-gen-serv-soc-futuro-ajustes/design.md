# Design

## Context

Ver proposal.md (Why). Estado actual que condiciona el enfoque:

- **Circuito de cálculo**: `ActualizarRegistroSolicitud()` llama a `JKMT_EVAL_CONFIG`, que hace este recorrido:
  1. `PROC_LLENAR_TEMP_VAR_COTI_TEMP` llena `TEMP_VARIABLES_SERV_SOC_CC`.
  2. Se evalúan las expresiones del plan. Si el plan tiene `COD_EXPRESION_HABILITACION`, `TEMP_VARIABLES_SERV_SOC_CC.FECHA_HABILITACION` pasa a ser ingreso + días.
  3. `PROC_GRABA_TMPVARSERVSOCCC` llama a `PROC_GUARDAR_TMP_CONF_TEMP`. Para cada fila con `PRECIO_FIJO <> 1`, ese SP pisa el importe y, en `CONFIG_CUOTA_PER_CLI_TEMP`, también `FECHA_HABILITACION` en estos casos:
     - (a) el plan tiene `DIAS_HABILITACION` y el ingreso es hoy;
     - (b) la fecha calculada no es nula y el ingreso es hoy;
     - (c) el plan tiene `DIAS_HABILITACION` y el integrante es nuevo.

  `GenerarCertificado()` llama primero a `ActualizarRegistroSolicitud()` y después a `PROC_GUARDAR_CUOPER_DE_TEMPO`, que copia la temporal a `CONFIG_CUOTA_PER_CLIENTES`. Por eso la fecha cargada a mano se pierde antes de llegar a la tabla real.
- **Diferencias de DESARROLLO con futuro-prod**:

  | Objeto | Estado en DESARROLLO |
  |---|---|
  | `PROC_UPDATE_CONFIG_CUO_PER_CLI` | 14 parámetros, sin fechas. Su webservice ya manda 19, así que la llamada falla. |
  | `PROC_SET_US_LOG_CONFCUOPER_TEMP` | No existe, ni su webservice ni la columna `CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO`. `GenerarCertificado()` lo llama. |
  | `JKMT_EVAL_CONFIG` | Sin el descuento por integrante. |
  | `PROC_GET_CONFIG_CUOTA_PER_CLI` | Sin `TIPO_DESCUENTO`, `DESCUENTO`, `MOTIVO_SALIDA` y `EDAD`. |

  `PROC_GUARDAR_TMP_CONF_TEMP` y `PROC_GUARDAR_CUOPER_DE_TEMPO` son idénticos en las dos bases.
- **Alta y edición de integrantes**:
  - `AgregarIntegrante()` llama a `PROC_SET_CONFIG_CUOTA_PER_CLI` (alta, con `ORDEN` calculado en el cliente por `CalcularOrden`) o a `PROC_UPDATE_CONFIG_CUO_PER_CLI` (edición, `#ORDEN`). En los dos casos el formulario conoce `COD_CLIENTE`, `COD_CONFIGURACION` y `ORDEN` de la fila.
  - `LimpiarModalAdd()` inicializa la fecha de habilitación en hoy y `EditarFilaAfiliado()` le pone la de la fila.

## Goals / Non-Goals

**Goals:**
- Que la fecha de habilitación manual sobreviva a `JKMT_EVAL_CONFIG` sin cambiar el comportamiento de los otros consumidores (`modificarcontratos`, `crm_cotizar_ss`, `crm_paso2`).
- Dejar DESARROLLO igual a futuro-prod en el circuito, para poder probar.

**Non-Goals:**
- Recalcular fechas de habilitación de servicios adicionales (`CONFIG_CLIENTE_SERV_ADIC_TEMP`, `CONFIG_CUO_PER_SERV_ADIC_TEMP`): la marca es solo para integrantes.
- Cambiar el panel Causa / N° Pedido de Plenitud o su combo.

## Decisions

### D1. Sincronizar con el código literal de futuro-prod
Los 3 SPs que difieren y el que falta se copian tal cual desde futuro-prod. Para `PROC_SET_US_LOG_CONFCUOPER_TEMP` se suma la columna `COD_USUARIO_LOGUEADO INTEGER`, que en prod es nullable y sin FK.

**Alternativa descartada:** reescribirlos según convenciones. Se descartó porque la meta es igualar producción, no refactorizar.

### D2. Marca `FECHA_HAB_MANUAL` mediante un SP nuevo
Se agrega `CONFIG_CUOTA_PER_CLI_TEMP.FECHA_HAB_MANUAL SMALLINT DEFAULT 0 NOT NULL` y un SP público `PROC_SET_FECHA_HAB_MANUAL_TEMP(P_COD_CLIENTE, P_COD_CONFIGURACION, P_ORDEN)`, con contrato `RESULTADO`/`MENSAJE_ERROR`. El SP pone la marca en 1 en la fila.

El formulario lo llama después de `PROC_SET_CONFIG_CUOTA_PER_CLI` o de `PROC_UPDATE_CONFIG_CUO_PER_CLI`, y solo si la fecha cambió.

**Alternativas descartadas:**
- Agregar un parámetro a `PROC_SET_CONFIG_CUOTA_PER_CLI` y a `PROC_UPDATE_CONFIG_CUO_PER_CLI`: es riesgo ALTO, y además el primero tiene consumidores sin relevar.
- Deducir la marca dentro del SP: no es posible, porque el SP no sabe si la fecha la puso el usuario.

**Por qué no hace falta limpiar la marca:**
- La temporal se recarga desde las tablas reales al abrir la afiliación, así que la marca dura lo que dura la edición.
- Las filas existentes quedan en 0.
- Ningún SP hace `SELECT *` sobre la tabla (verificado). `TR_CONFIG_CUO_PERCLI_TEMP_BI` no se toca.

### D3. Cómo detecta el formulario que la fecha cambió
Al abrir el modal se guarda el valor inicial de `ucFechaFechaHabilitacion` en la variable `fechaHabInicialModal`. Se hace en el evento `show.bs.modal` de `modal_solicitud`, que se enlaza en `FORM_ONLOAD`, porque el modal se abre desde tres lugares: el botón agregar, la nueva solicitud y `EditarFilaAfiliado()`. Ajuste de la implementación: originalmente se pensó hacerlo en `LimpiarModalAdd()` y `EditarFilaAfiliado()`. Al aceptar (`AgregarIntegrante()`), si el valor actual es distinto, se llama a `PROC_SET_FECHA_HAB_MANUAL_TEMP`.

La marca nunca se baja desde el formulario. Volver a editar la fila sin tocar la fecha no la desmarca, porque la fecha guardada sigue siendo la del usuario.

### D4. `PROC_GUARDAR_TMP_CONF_TEMP` respeta la marca
En la rama de integrantes (`ORDEN IS NULL`, tabla `CONFIG_CUOTA_PER_CLI_TEMP`), el SP lee `FECHA_HAB_MANUAL` de la fila y, si vale 1, saltea los tres `UPDATE` de `FECHA_HABILITACION`. El `UPDATE` del importe se mantiene, y las ramas de servicios adicionales quedan igual.

Los otros formularios no marcan la fila, así que su resultado no cambia.

### D5. Registro de modificaciones de Futuro
Nueva función `registrarModificacionFuturo(codConfiguracion, esRenovacion)` en `FORM_SCRIPTS`. Se llama en `GenerarCertificado()` junto a `registrarModificacion()`, en el mismo punto: después de `ACTUALIZAR_PRECIOS_SERV_SOC`, con `EDICION` y `existePrecompilador("PRJ_FUTURO")`.

Datos que envía al webservice `PROC_AGREGAR_MENSAJE_JK3_FUT`:

| Parámetro | Valor |
|---|---|
| `FUENTE` | 'CLIENTES' |
| `CLAVE` | cliente titular de la afiliación |
| `FECHA_HORA` | hora actual (`YYYY-MM-DD HH:mm:ss`) |
| `COD_CATEGORIA_MENSAJE` | 0 |
| `COD_USUARIO` | `_cod_usuario` |
| `MENSAJE` | "Modificación de la afiliación N° <cod>" o "Renovación de la afiliación N° <cod>" |
| `LEIDO` | 0 |
| `COD_CONFIGURACION` | `codConfiguracion` |
| `COD_MENSAJE_CLIENTE` | se omite (genera uno nuevo) |
| resto | se omite |

**Cliente titular (task 4.1):** se usa `#COD_searchClienteResponsable`, que `CargarDtsContrato()` llena con `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` de la afiliación. Si está vacío, se usa `#COD_CLIENTE`, que llena `BuscarAfiliado()`. La variable global `codCliente` no sirve porque `LimpiarModalAdd()` la pone en 0.

El usuario y la fecha-hora quedan en las columnas `COD_USUARIO` y `FECHA_HORA_CREO` de `MENSAJES_CLIENTES`, que muestra la solapa Observaciones.

El SP devuelve `COD_MENSAJE`, no el contrato `RESULTADO`. Por eso, sin filas o con error de invocación se avisa con `BSAlert` y la operación igual queda hecha. Con la categoría 0 no se genera reclamo: `GENERA_RECLAMOS` = 0 y `COD_RESULTADO_RECLAMO` se omite.

**Alternativa descartada:** reusar `PANEL_DATOS_MODIF` con Causa y N° Pedido. El cliente pidió un registro automático sin interacción.

### D6. Totales automáticos
- En `AgregarIntegrante()`, después de `CargarGrillaIntegrantes()` y de la marca de D3, se llama a `ActualizarRegistroSolicitud()` si `existePrecompilador("PRJ_FUTURO")`.
- En el callback de éxito de `PROC_BORRAR_CONFIG_CLI` (`BorrarConfigCliente()`) se hace lo mismo.

Se reusa la función completa, que ya refresca `Label21`, los descuentos y las grillas y muestra el `BSAlert` de validación. No se agrega un camino de cálculo nuevo.

### D7. Importe editable y códigos ocultos (PRJ_FUTURO)
Con `existePrecompilador("PRJ_FUTURO")`:
- `CargarDatosSistemaActual()` y `EditarFilaAfiliado()` dejan `txtImporte` habilitado.
- `CHKPRECIOFIJO_CHANGE` no lo deshabilita al destildar.
- `FORM_ONLOAD` oculta `#CONTROL_FORM_111121513`.

Antes de fijar el selector, verificar en `form.html` que ese id sea el contenedor del HTMLBOX. Si el wrapper tiene otro id (por ejemplo, `.parent()`), usar ese.

### D8. Botones arriba de la grilla
Se reordenan con `mover_control` dentro de `CONTROL_FORM_111122486`. Orden final:

| Orden | Control |
|---|---|
| 1 | `CONTROL_FORM_111122476` |
| 2 | `CONTROL_FORM_111122477` |
| 3 | `CONTROL_FORM_111121730` |
| 4 | `GRILLAINTEGRANTES` |
| 5 | `checkRespPago` |
| 6 en adelante | resto sin cambios |

Aplica a todos los clientes, porque es un cambio de diseño sin lógica.

## Risks / Trade-offs

- **[Riesgo] Otros pasos de `GenerarCertificado()` recalculan la fecha de habilitación en la tabla real.** `GenerarCuotasPeriodicas`, `ACTUALIZAR_PRECIOS_SERV_SOC` y `PROC_GEN_CUOTAS_CFG_POSTCAMB` podrían hacerlo. → Mitigación: el escenario de prueba de la task 5.4 verifica `CONFIG_CUOTA_PER_CLIENTES.FECHA_HABILITACION` después de generar. Si otro paso la pisa, se pausa y se consulta antes de ampliar el alcance.
- **[Riesgo] El importe editado sin Precio fijo se recalcula.** Es la decisión del cliente, sin aviso. → Queda documentado en el spec.
- **[Riesgo] Más `BSAlert` de validación por el recálculo automático.** → Lo aceptó el cliente.
- **[Riesgo] El cliente titular no está disponible en `EDICION`.** → La task 4.1 lo confirma leyendo `CargarDtsContrato` antes de codificar. Si no hay un campo directo, se toma la fila titular de `GRILLAINTEGRANTES`.
- **[Trade-off] `PROC_UPDATE_CONFIG_CUO_PER_CLI` agrega parámetros (riesgo ALTO por tabla).** Su único consumidor es este formulario, y el webservice ya los manda, así que en la práctica arregla una llamada rota.

## Migration Plan

1. Rollback de los 4 SPs existentes a `rollback/`.
2. Scripts de `pendientes/` en el orden numerado, solo en DESARROLLO vía `jkmate-apply`.
3. Webservices nuevos, cambios de estructura y JS.

Para producción de Futuro, los objetos 01-04 ya existen allí. Solo hacen falta la columna `FECHA_HAB_MANUAL`, `PROC_SET_FECHA_HAB_MANUAL_TEMP` y `PROC_GUARDAR_TMP_CONF_TEMP`, que se suben por el circuito de migraciones al archivar.
