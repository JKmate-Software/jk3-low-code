## Context

Ver proposal.md (Why). Estado relevado en DESARROLLO y en `jardines-paraguay-test`:

- **Reporte actual:** `abm/widget_envio_cotizacion_crm` (111741598) llama, desde `verPDF()` en `FORM_SCRIPTS`, a
  `ReporteJKMT.stimulsoft("crm_cotizacion_valle_angeles", { COD_COTIZACION_MOV_IN }, "Cotizacion", false, 1)`.
- **Versiones del reporte:** `crm_cotizacion_valle_angeles` (11174197) es v1 en DESARROLLO y en honduras-test (632 KB),
  pero en Jardín de la Paz es la **v6** (`COD_REPORTE_WEB_COD` 872, 25/06/2026, 134 KB). Esa v6 tiene
  cambios propios del cliente (logo, entre otros) que DESARROLLO no tiene.
- **Datasets del reporte:** `ws_crm_convenio`, `ws_crm_mostrar_carro`, `ws_crm_mostrar_cotizacion`
  (`PROC_GET_COTIZACION_MOV`), `PROC_DATOS_PLAN_COTIZ_TOOL` (nombre, costo, descripción, `CARACTERISTICAS`,
  observaciones) y `PROC_GET_COTIZ_REPORTE_PRODUCTO` (prospecto, vendedor, importes formateados).
- **Vencimientos:** `PROC_GET_COTIZACION_MOV` ya trae `FECHA_PRIMER_PAGO`. Sus campos
  `PRIMER_VENCIMIENTO`/`PROXIMO_VENCIMIENTO` de `COTIZACIONES_MOV_PLANES_MOV` valen 0 en todas las
  cotizaciones y no sirven. El dato está en `DET_CONDICIONES_VENTAS`: en Paraguay hay una sola fila por
  condición (`ORDEN` 1). En la unidad, 651 filas dicen 'Mes', 4 'Día' y 1 'Año', y vienen con espacios
  al final.
- **Asesor:**
  - `VENDEDOR` tiene `TELEFONO_MOVIL` en formato local (`0981308915`, a veces con `\r\n` al final).
  - `USUARIOS` no tiene teléfono; la foto está en `FOTO_USUARIO` (BLOB SUB_TYPE 0).
  - Al usuario del vendedor se llega por `USUARIOS.COD_VENDEDOR_POR_DEFECTO`: los 41 vendedores que
    cotizaron desde junio tienen usuario por ese campo, y 2 tienen más de uno.
- **Configuración:**
  - Las macros viven en `CONFIGURACION_GENERAL` (`MACRO` VARCHAR(10) único; `COD_CONFIGURACION` lo asigna
    el trigger `CRE_CONFIGURACION_GENERAL`).
  - El CRM las lee con `PROC_GET_CONFIG_GENERAL_X_APP`, que primero busca un valor por aplicación en
    `CONFIGURACION_GENERAL_APP` y si no hay usa el general.

## Goals / Non-Goals

**Goals:**
- Que los clientes que no carguen `CRMREPCOTZ` no vean ningún cambio: ni otro reporte, ni otro SP, ni
  otra salida.
- Que el reporte nuevo reutilice los datasets existentes, de modo que el formato de importes y los
  datos del prospecto salgan iguales que hoy, y sumar solo lo que falta en un SP propio.

**Non-Goals:**
- Modificar `crm_cotizacion_valle_angeles`, `PROC_GET_COTIZACION_MOV` o `PROC_GET_COTIZ_REPORTE_PRODUCTO`.
- Cargar los subtítulos por rubro en `PLANES_MOV.CARACTERISTICAS`: lo hace el cliente en cada plan.
- Mostrar las características en dos columnas (se decidió una sola).
- El flujo de envío por mail (`crm_plan_de_previsio_enviar_email` → `crm_reporte_costos`), que no es el
  que usa el cliente.

## Decisions

### D1. Reporte nuevo elegido por macro, no reemplazo del existente
`crm_cotizacion_valle_angeles` lo usa también Valle de Ángeles. Cambiarlo llevaría el diseño de Jardín de
la Paz al próximo despliegue de ese cliente. `verPDF()` va a leer la macro `CRMREPCOTZ`:
- vacía → `crm_cotizacion_valle_angeles`;
- con valor → el reporte que diga.

Alternativa descartada: `existePrecompilador("PRJ_PARAGUAY")` en el JS. Ataría el formato a un país y
no a un cliente: otros clientes paraguayos lo heredarían.

**Lectura de la macro:** se declara `CRMREPCOTZ` como `REQUISITS` del formulario, para que se precargue
del lado del servidor (convención `jk3-javascript-conventions`: no se consulta `CONFIGURACION_GENERAL`
con llamadas directas). Si el formulario no admite `REQUISITS` para macros, se usa
`ws_crm_varibles_moneda`, que ya existe y el CRM ya usa para esto (`MACRO`), con `BSAlert` en el
callback de error. Esto no cambia el comportamiento descrito en el spec.

### D2. El reporte nuevo parte de la v6 de Paraguay
`crm_cotizacion_propuesta` se crea en DESARROLLO (`crear_reporte`) con el JSON de `REPORTES_WEB.REPORTE`
de `COD_REPORTE_WEB_COD` 872 de `jardines-paraguay-test`, leído con `firebird-clientes` (solo lectura).
Sobre ese JSON se rearma el layout (`modificar_json_reporte`, siempre con el JSON completo). Así se
conservan el logo y los ajustes del cliente. Partir de la v1 de DESARROLLO los perdería.

### D3. SP nuevo `PROC_GET_COTIZ_PROPUESTA` como dataset adicional
SP público de consulta (24 caracteres). Expone solo lo que los datasets actuales no traen, una fila
por plan cotizado (`COTIZACIONES_MOV_PLANES_MOV`), con `COD_PLAN_MOV` para enlazarlo:
- `NRO_COTIZACION`, `FECHA_EMISION`, `FECHA_VALIDEZ` (`CAST(FECHA_CREACION AS DATE) + 14`);
- `MONTO_DIARIO` y `MONTO_DIARIO_FMT`: `CEILING(MONTO_CUOTA / 30 / 100) * 100`, formateado con
  `FORMATO_IMPORTES_CON_SEP` sin decimales;
- `CANT_CUOTAS`, `FECHA_PRIMERA_CUOTA`, `FECHA_SEGUNDA_CUOTA` (ver D4);
- `MUESTRA_RECONOCIMIENTO` y `MUESTRA_ANTICIPO` (0/1);
- `VENDEDOR_EMAIL`, `TELEFONO_MOVIL`, `URL_WHATSAPP` (ver D5) y `FOTO_URL` (ver D6);
- `RESULTADO` y `MENSAJE_ERROR`: contrato de retorno, porque lo invoca la app como dataset.

El parámetro se llama `COD_COTIZACION_MOV_IN` y no `P_...`. Stimulsoft pasa los parámetros del reporte
por nombre a todos sus datasets, y los demás ya usan ese nombre: un `P_COD_COTIZACION_MOV` no recibiría
valor. Es una excepción documentada a la convención de prefijos.

Sin `WHEN ... DO`. La única validación es `COD_COTIZACION_MOV_IN` nulo → `RESULTADO = 0`.

Alternativa descartada: agregar columnas a `PROC_GET_COTIZ_REPORTE_PRODUCTO`. Lo usan también
`crm_reporte_costos` y `crm_cotizacion_valle_angeles`, y crecería con lógica de un solo cliente.

### D4. Regla de vencimientos
- `FECHA_PRIMERA_CUOTA = CP.FECHA_PRIMER_PAGO`.
- `FECHA_SEGUNDA_CUOTA` = `FECHA_PRIMER_PAGO` + `D.PRIMER_VENCIMIENTO`, con `D` la fila de
  `DET_CONDICIONES_VENTAS` de `CP.COD_CONDICION_VENTA` de menor `ORDEN`.
- La unidad sale de `LEFT(TRIM(D.TIEMPO_PRIMER_VENCIMIENTO), 1)`:
  - 'D' → `DATEADD(DAY)`;
  - 'M' → `DATEADD(MONTH)`;
  - 'A' → `DATEADD(YEAR)`.
  Se compara la primera letra porque así no dependen del acento de 'Día'/'Año' ni del charset.
- Queda nula cuando `CP.CANT_MESES <= 1`, cuando `PRIMER_VENCIMIENTO` es nulo o 0, o cuando no hay
  detalle.
- Se toma la fila de menor `ORDEN` porque en la base del cliente todas las condiciones tienen una sola.
  Si alguna tuviera varios tramos, el primero es el que contiene la cuota 2.

### D5. WhatsApp: solo `VENDEDOR.TELEFONO_MOVIL`, completo con código de país
- `TELEFONO_MOVIL` se limpia: `TRIM` y se sacan `\r` y `\n`.
- `URL_WHATSAPP` = `'https://wa.me/'` + los dígitos del móvil, tal cual: se descartan `+`, espacios y
  guiones, sin agregar ni reemplazar nada.
- El número tiene que estar cargado completo, con código de país (decisión del desarrollador). No hay
  macro de prefijo: cargar bien el dato es responsabilidad del cliente.
- Si `TELEFONO_MOVIL` está vacío, `URL_WHATSAPP` y `TELEFONO_MOVIL` son nulos y el reporte oculta el
  WhatsApp y el QR. No hay respaldo en `VENDEDOR.TELEFONO` ni en `USUARIOS`: es una decisión del
  desarrollador.
- El QR es un `StiBarCode` de tipo QR Code con `URL_WHATSAPP` como código.

### D6. Foto del asesor
El vendedor se resuelve igual que en `PROC_GET_COTIZACION_MOV`: `COTIZACIONES_MOV.COD_VENDEDOR` o, si es
nulo, el `COD_VENDEDOR_POR_DEFECTO` del usuario creador. La foto sale del primer usuario que cumpla, en
este orden:
1. el usuario que creó la cotización, si tiene `COD_VENDEDOR_POR_DEFECTO` igual a ese vendedor y foto;
2. si no, el de menor `COD_USUARIO` con ese `COD_VENDEDOR_POR_DEFECTO` y `FOTO_USUARIO` no nula.

`USUARIOS.FOTO_USUARIO` guarda la ruta del adjunto que sube `abm/usuarios` (`Files/attachments/...`), no
la imagen: solo se toman valores de hasta 500 bytes. El SP devuelve `FOTO_URL`: la ruta tal cual si ya es
`http(s)`, o `URL_BASE_IN` + `/` + ruta si es relativa; sin ruta o sin base, nula.

`URL_BASE_IN` es un parámetro opcional del SP y del webservice, y `verPDF()` lo manda con
`WebapiJKMT.webservice` solo para `crm_cotizacion_propuesta` (el mismo criterio con el que `abm/usuarios`
muestra la foto). Decidido con el desarrollador el 2026-12-17, frente a una macro de configuración general:
se aceptan que el valor lo mande el navegador, que el servidor de reportes tenga que llegar a esa dirección
y que un PDF generado sin pasar por el formulario salga con el logo.

En el reporte, un `StiImage` con `ImageURL` = `{PROC_GET_COTIZ_PROPUESTA.FOTO_URL}`. Cuando `FOTO_URL` es
nula se muestra el logo: dos componentes con condición de visibilidad opuesta.

### D7. Layout
- Página A4, una página si el contenido entra.
- La sección de características usa un `StiText` con `AllowHtmlTags` y `CanGrow`, dentro de un panel que
  también crece (`docs/convenciones/preferencias-reportes.md`: el visor HTML muestra el desborde, el PDF
  lo recorta).
- Los importes se toman ya formateados de `PROC_GET_COTIZ_REPORTE_PRODUCTO`. El prefijo "Gs." es un
  texto aparte en una celda de ancho fijo, para que no se superponga con el importe, como hoy pasa con
  "G$".
- La frase comercial "Prevenir es un acto de amor..." y el cierre "Dejemos a su familia tranquila desde
  hoy" son textos fijos del reporte.

## Risks / Trade-offs

- **El formulario se despliega con más cambios que los de este change.**
  - El `FORM_SCRIPTS` de DESARROLLO es más nuevo que el de Paraguay: trae la rama
    `filtroCotiz`/`crm_multicotiz_ss`, que en esa base no existe.
  - Mitigación: la rama solo corre con `filtro` en la URL. En la verificación se confirma que el
    circuito normal no la usa, y se avisa al desarrollador para que suba también ese reporte o lo
    tenga en cuenta.
- **No hay fotos de usuario en la base de prueba** (`jardines-paraguay-test`, 0 de 2.936).
  - Mitigación: en DESARROLLO se verifica con un usuario de prueba con foto, y se verifica el caso "sin
    foto → logo".
- **Pocos vendedores con móvil** (9 de 41): la mayoría de los PDF va a salir sin QR. Es el
  comportamiento acordado; queda anotado para el mensaje al cliente.
- **Móviles en formato local.** Hoy los 9 están cargados sin código de país (`0981308915`), así que su
  QR abriría `wa.me/0981308915`, que WhatsApp no reconoce.
  - Mitigación: no se corrige en el SP (decisión del desarrollador). Se avisa al cliente, en el mensaje
    de cierre, que debe cargar los móviles completos, por ejemplo `595981308915`.
- **Recorte de texto en el PDF.**
  - Mitigación: se verifica el PDF generado con `getreportpdf`, no solo el visor, con un plan de
    características largas.
- **Caracteres fuera de ISO-8859-1** en el SP: harían fallar el DDL por `DDL_AUDITAR_DB`. Mitigación:
  se revisa el script antes de proponerlo.

## Migration Plan

1. DESARROLLO:
   - aplicar `01-macro-crmrepcotz.sql` (macro vacía) y `02-proc-get-cotiz-propuesta.sql`;
   - crear el webservice y el reporte;
   - modificar `verPDF()`.
   Sin la macro cargada, DESARROLLO sigue abriendo `crm_cotizacion_valle_angeles`.
2. Verificación: cargar `CRMREPCOTZ` en DESARROLLO solo durante la prueba y volver a dejarla vacía.
3. Jardín de la Paz (desarrollador):
   - subir el SP, el webservice, el reporte y el formulario;
   - cargar `CRMREPCOTZ = crm_cotizacion_propuesta`;
   - avisar al cliente que complete `VENDEDOR.TELEFONO_MOVIL` con código de país.
4. Rollback en el cliente: vaciar `CRMREPCOTZ` (vuelve al reporte anterior sin redeploy). En DESARROLLO:
   - `DROP PROCEDURE PROC_GET_COTIZ_PROPUESTA`;
   - `DELETE` de la macro `CRMREPCOTZ`;
   - restaurar `verPDF()` con la versión anterior del evento.

## Open Questions

- El texto exacto de la frase comercial y del cierre se toma del docx. Si el cliente quiere otro, es un
  ajuste de texto en el reporte, sin impacto en specs ni tasks.
