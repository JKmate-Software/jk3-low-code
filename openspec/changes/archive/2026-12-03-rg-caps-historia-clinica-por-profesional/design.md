## Context

`obtenerconsultas(CODCLIENTE)` (`eventos/1000010148-FORM_SCRIPTS.js`) es el único punto de carga del
historial. Se llama al abrir (`verificarConsultaMedica`, consulta nueva) y en cinco recargas después
de guardar o actualizar. El médico logueado ya está en `_cod_proveedor`, que se toma de
`user.COD_MEDICO` en el onload; si viene vacío, el formulario redirige a login antes de cargar nada.

Ambos SPs (`PROC_GET_HIST_CLI_CONSULTAS` y `PROC_GET_HIST_CLI_CONSULT_FILT`) devuelven las mismas
columnas (`CLIENTE`, `MEDICO`, `FECHA_HORA`, `CONSULTA`, `DIAGNOSTICO_CIE`, `CODIGO_CIE`, `TIPO`) con el
mismo orden (`ORDER BY FECHA_CONSULTA`). Solo existen en la base de CAPS, no en DESARROLLO.

## Goals / Non-Goals

**Goals:** cambiar de webservice en CAPS sin tocar el render ni los llamadores.

**Non-Goals:** filtrar por especialidad o fecha; excluir las consultas de orientación en CAPS; crear o
modificar SPs; traer los SPs a DESARROLLO.

## Decisions

- **Elegir el webservice dentro de `obtenerconsultas`**, no en cada llamador: la función resuelve el
  nombre (`get_consultas_historia_clinica` con `PRJ_CAPS`, `getConsultasHC` si no) y los parámetros, y
  llama a `WebserviceJKMT.Ejecutar` una sola vez con los mismos callbacks. Así cubre las seis cargas y
  el render queda compartido. Alternativa descartada: una función nueva solo para CAPS, que duplicaría
  el render o exigiría tocar los seis llamadores.
- **Parámetros opcionales omitidos**: en CAPS se envía `{ COD_CLIENTE, PCOD_PROFESIONAL }`, sin
  `PCOD_ESPECIALIDAD` ni `PFECHA_DESDE`. Viajan como no informados y el SP los toma como `NULL`
  (`COALESCE`). Un `null` explícito viajaría como `""` y fallaría en `INTEGER`/`DATE`.
- **`callbackError` con `BSAlert`** (convención `jk3-javascript-conventions`: no tragar errores). Afecta
  a todos los clientes, pero solo cuando algo falla; la respuesta vacía sigue siendo silenciosa porque
  es un caso válido (paciente sin consultas previas o sin consultas del médico).
- **Orientación incluida en CAPS**: se usa el SP tal cual (su filtro `ES_ORIENTACION` está comentado).
  Decisión confirmada por el desarrollador; evita un cambio de BD.
- **Variable global `getConsultasHC`**: se mantiene con ese nombre (guarda el último resultado,
  cualquiera sea el webservice) para no tocar a quien la lea.
- **Historias Clínicas: solo cambia el valor inicial de `#fecha_desde`** en el bloque `PRJ_CAPS` de
  `FORM_ONLOAD` (`moment().subtract(1, 'year')` en vez de `moment().startOf('month')`).
  `BTNACTUALIZAR_CLICK` ya convierte `#fecha_desde` a `PFECHA_DESDE` (`YYYY-MM-DD`), así que no se toca.
  La primera carga al abrir sigue con `getConsultasHC` sin filtros (decisión del desarrollador).

## Risks / Trade-offs

- [`#fecha_desde` vacía en Historias Clínicas] `moment` envía "Invalid date" como `PFECHA_DESDE` →
  ya pasa hoy; fuera de alcance.

- [Consultas sin `COD_PROVEEDOR`] quedan fuera en CAPS por el `INNER JOIN PROVEEDORES` del SP →
  aceptable: no son de ningún profesional.
- [No se puede probar en DESARROLLO] porque los SPs no existen ahí → la prueba funcional se hace en la
  base de CAPS (`testing-caps`). En DESARROLLO solo se verifica la compilación.
- [Un médico deja de ver el contexto clínico de otros profesionales] → es exactamente lo que pidió el
  cliente; queda documentado en el spec.

## Migration Plan

Sin migración de datos ni BD. Para revertir: volver `obtenerconsultas` a la versión anterior (queda en
`PROCESOS_SISTEMAS_EVENTOS` como `COD_MODIFICACION` previo).
