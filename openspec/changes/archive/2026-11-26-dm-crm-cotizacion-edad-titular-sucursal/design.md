## Context

`btn_cotizar` (`BTN_COTIZAR_CLICK.js`) ejecuta `if (validarDatosCotizacion()) cotizar();`. Hoy
`validarDatosCotizacion()` (`FORM_SCRIPTS.js`) valida plantilla y modalidad, y con `PRJ_ROVIEDO` que ningún
integrante tenga 65 años o más (edad fija en el código). El primer `.integrante` de `#divIntegrantes` viene del HTML
del formulario y su combo se llena con `PROC_GET_CAT_AFILIADOS_CRM` y `SOLO_TITULAR: 1`, así que es siempre el
titular. Los integrantes siguientes se agregan con `sumarIntegrante()`.

Las macros del formulario llegan precargadas en el objeto `requisitos`
(`requisitos.<MACRO>[0].VALOR_ENTERO`), declaradas en `PROC_SIST_REQUISITOS` (TIPO `Macro`) para el proceso
111741626 (hoy `CRMVERMONT`, `CRMPLNTDEF`, `CRMMCOBDEF`, `CRMPLNADI`, `CRMUSERNAM`, `CRMPASSWOR`).

Causa del error con la sucursal: en `cotizar()`, `COD_SUCURSAL` se arma con
`($("#selSucursal").val() == "") ? undefined : $("#selSucursal").val()`. Sin sucursal elegida, `.val()` del select
devuelve `null`, que no es `== ""`, y se manda `null` explícito al webservice, que falla al convertirlo a entero.
`aplicarPlantillaSucursal()` sí contempla el `null`.

## Goals / Non-Goals

**Goals:**
- Edad mínima del titular leída de una macro, sin valores fijos en el código.
- Que la falta de la macro o del requisito en una base no rompa el formulario.

**Non-Goals:**
- Validar en el SP `ws_crm_cotizar` (compartido con `crm_cotizar_ss`), validar en `sumarIntegrante()` o al
  cambiar la edad, y tocar la regla de 65 años de `PRJ_ROVIEDO`.

## Decisions

- **La macro llega como requisito, no por webservice.** Se lee con `requisitos.CRMEDADTIT[0].VALOR_ENTERO`, igual que
  `CRMPLNTDEF`, y no con `ws_crm_varibles_moneda` (como `CRMMULTICO`). Así no hay una llamada síncrona más y se
  respeta la convención de declarar las macros como requisitos.
- **Lectura defensiva**: se valida solo si `typeof requisitos.CRMEDADTIT != "undefined"`, si trae fila y si
  `VALOR_ENTERO` es un número mayor que 0. En cualquier otro caso no se valida. Esto cubre las bases donde todavía no
  se cargó la macro o el requisito.
- **Alta del requisito desde el IDE JK3, no por SQL.** `COD_PROC_SIST_REQUISITO` no lo asigna el trigger
  (`CRE_PROC_SIST_REQUISITOS` solo completa `COD_PROC_SIST_REQUISITO_COD`, `COD_MODIFICACION` y la fecha). Lo arma el
  IDE con el prefijo del desarrollador más `GEN_PROC_SIST_REQUISITOS`: los requisitos de este desarrollador van de
  1117434 a 1117445 y el generador está en 45. Replicar esa regla en SQL sería inventar un criterio sin confirmar.
  La macro en `CONFIGURACION_GENERAL` sí va por script (`db-scripts/.../pendientes/`), con el mismo patrón que
  `CATM_MODCU`.
- **Orden de las validaciones**: plantilla → modalidad → sucursal (ROVIEDO) → edad del titular → 65 años
  (ROVIEDO). Los datos de cabecera van antes que los de los integrantes.
- **Edad del titular**: se toma `$("#divIntegrantes .integrante").first().find("input[name='edad']")` con
  `parseInt(..., 10)`. Un valor vacío o `NaN` cuenta como no válido, igual que 0, así que la validación bloquea.
- **Hardening de `COD_SUCURSAL`**: los tres armados pasan a tratar `null` y `""` como `undefined`, en línea con la
  convención "nulos como `undefined`" de los webservices JK3.

## Risks / Trade-offs

- [El cliente usa la macro en una base sin el requisito cargado: la validación no corre y no avisa] → En las tareas,
  dejar anotado que hay que cargar macro **y** requisito en cada base. La lectura defensiva prioriza que el
  formulario no se rompa.
- [La edad inicial 0 obliga a cargar siempre la edad del titular] → Es el comportamiento que acordó el
  desarrollador.

## Migration Plan

1. Aplicar el script de la macro en DESARROLLO (flujo `jkmate-apply`).
2. Cargar el requisito `CRMEDADTIT` en el formulario desde el IDE.
3. Editar `FORM_SCRIPTS.js` y compilar.
4. En cada cliente: crear la macro con el valor deseado y cargar el requisito (se despliega con el formulario).
   Rollback: dejar la macro en 0 o NULL desactiva la validación sin tocar código.
