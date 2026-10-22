# Validación de ticket #75101 — Apenas se cierra una caja sale el reporte y no sale el N° de caja, sino un N° de sesión

**Veredicto:** Pedido bien planteado (actualizado 2026-10-22 con la respuesta del cliente; antes:
Confirmar necesidad). Es una regresión: "necesitamos que salga como antes".

Cliente: OASIS NORTE SA · Contacto: Andrés García · Proceso del ticket: Cierre de Caja (COD 331 en el
sistema de tickets) · Prioridad BAJA · Agendado 2026-10-22.

## Pedido literal
> "APENAS SE CIERRA UNA CAJA SALE EL REPORTE Y NO SALE EL N° DE CAJA, SI NO UN N° DE SESION.. PARA QUE
> NOSOTROS NOS FIGURE ESE NUMERO DE CAJA CERRADA TENEMOS QUE CONSULTAR DE NUEVO LA CAJA CERRADA Y AHI
> SI FIGURA.. A CONTINUACION LES ADJUNTO SCREEN PARA QUE ME ENTIENDAN"

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que el reporte que sale al cerrar la caja muestre el N° de caja (cerrada) en vez del N° de sesión. |
| **Solución implícita** | Cambiar el dato que muestra el reporte inmediato. Es más un problema que una solución. |
| **Objetivo / necesidad** | Tener el comprobante del cierre con su número definitivo en el momento, sin tener que volver a consultar la caja cerrada y reimprimir. |
| **Contexto y motivo** | Pasa en cada cierre (recurrente). Hoy hacen un paso extra: consultar el cierre y volver a imprimir. |
| **Reglas o restricciones citadas** | Ninguna. Implícita: el reporte reimpreso desde la consulta sí muestra el número correcto. |
| **Apertura** | No. Anuncia una captura que no llegó (`ADJUNTOS: 0`). |

## Señales de alerta

- **Reporta un error que puede ser otra interpretación**: "N° de caja" puede ser el número del cierre
  (comprobante), el número de la caja física/puesto (Caja 1, Caja 2) o la sesión misma con otra
  etiqueta. Sin la captura no se sabe cuál esperan ni qué campo muestra cada impresión.
- **Reutilizar un campo con otro significado**: si se "arregla" pisando el campo/etiqueta de sesión en
  el reporte, se rompe a quien use el N° de sesión (p. ej. para conciliar con ventas/cobros de la
  sesión). Lo más probable es que haya que mostrar ambos o pasarle al reporte el número del cierre ya
  generado.

Hipótesis principal (a verificar en el código real): al cerrar, el reporte se lanza con el
identificador de la sesión antes de que exista/se lea el número de cierre; desde la consulta se lanza
con el número de cierre ya grabado. Si es así, es un bug de qué parámetro recibe el reporte en el
flujo de cierre, no un cambio de diseño, y la corrección es chica.

## Verificación en el sistema

- El formulario no está montado en `JK3-ADA/Forms/` de esta instancia.
- En DESARROLLO no existe `PROCESOS_SISTEMAS.COD_PROCESO_SISTEMA = 331` (el 331 viene del catálogo del
  sistema de tickets). El único "Cierre de Cajas" Low-Code en DESARROLLO es `100841169`, con
  `NOMBRE = No_Usar_Cierre_Caja`: probablemente el que usa el cliente es otra pantalla (legacy o
  variante del cliente).
- SPs relacionados en DESARROLLO: `PROC_PRE_CIERRE_CAJA`, `PROC_EJ_PRE_CIERRE_CAJA`,
  `PROC_CANCELAR_CIERRE_CAJA`. No se revisaron (sin saber qué pantalla/reporte usa el cliente).
- No hay base de OASIS NORTE registrada en `firebird-clientes`: no se pudo ver el caso real.
- **Sin verificar**: qué pantalla y reporte usan, qué parámetro recibe el reporte en el cierre vs. en
  la consulta, y si el número de cierre ya existe cuando se imprime.

## Alternativas

| Alternativa | Resuelve | Riesgo | Afecta a |
|---|---|---|---|
| Lo pedido tal cual: reemplazar el N° de sesión por el N° de caja en el reporte | La queja visible | Si se pisa el campo, se pierde el N° de sesión para quien lo use; si es reporte compartido, cambia para todos los clientes | Todos los que usan el reporte |
| Sin desarrollo: seguir reimprimiendo desde la consulta | Ya funciona | Paso extra en cada cierre; no resuelve | OASIS |
| **Recomendada — confirmada por el cliente 2026-10-22:** que el reporte que sale al cerrar reciba el número del cierre recién grabado (mismo dato que la reimpresión), manteniendo el N° de sesión si hoy se muestra | La necesidad: comprobante correcto en el momento | Bajo, si la impresión inmediata y la reimpresión quedan iguales | Todos los que cierran caja con ese reporte (mejora) |

## Mensaje al cliente

> Hola Andrés, gracias por el detalle. Entendemos que lo que necesitan es que el comprobante que sale
> al cerrar la caja ya traiga el número de cierre correcto, igual que cuando lo vuelven a consultar,
> para no tener que reimprimirlo.
>
> La captura que mencionás no nos llegó al ticket. ¿Nos la podrían volver a adjuntar? Idealmente las
> dos: la del reporte que sale al cerrar y la del reporte que sale al consultar la caja cerrada.
>
> Además, para no romper nada que hoy usen:
> 1. El "N° de caja" que esperan ver, ¿es el número del cierre (el comprobante) o el número de la caja
>    o puesto (Caja 1, Caja 2…)?
> 2. ¿El N° de sesión les sirve para algo, o lo podemos sacar del reporte? (Si no saben, lo dejamos
>    junto al número de caja.)
> 3. ¿Les pasa en todas las cajas/sucursales o solo en alguna?
>
> ¡Gracias!

## Respuesta del cliente (2026-10-22)

> "nos pasa en todas las cajas al momento de cerrarla... cuando uno la CONSULTA, sale bien.. pero
> cuando uno las cierra y automaticamente sale el REPORTE sale como con N° de SESION.. y necesitamos
> que salga como antes.. con el numero de CAJA que se cerro / no sabemos si nos sirve o no, asique si
> quieren dejarlo en un costado buenisimo! / los chicos de MAIPU tambien tienen ese "problema", asique
> si pueden configurarlo en todas, mejor!!"

Capturas (`workspace/captura_oasis_1.png` = esperado, `workspace/captura_oasis_2.png` = actual):

| | Al cerrar (actual) | Al consultar (esperado) |
|---|---|---|
| Título | `Consulta de Caja, sesión: 2121 para Usuario: AGARCIA` | `Consulta de Caja, sesión: 96 para Usuario: CAJA TESORERIA` |
| Apertura / Cierre | 20/10/2026 21:00:32 / 20/10/2026 09:34:34 | 20/10/2026 09:57:57 / 20/10/2026 10:35:35 |
| Cuenta / Saldo inicial | RECAUDACION MERCADO PAGO / $ 8.779.577,38 | RECAUDACION MERCADO PAGO / $ 8.779.577,38 |

Conclusiones:
- Es el **mismo reporte** con la misma etiqueta "sesión:". Lo que cambia son los parámetros del
  encabezado: al cerrar recibe el id de sesión (2121) y el usuario que opera (AGARCIA); al consultar
  recibe el número de caja (96) y el nombre de la caja (CAJA TESORERIA). Confirma la hipótesis: es el
  flujo de cierre el que le pasa otros datos al reporte, no un cambio de diseño.
- "Como antes" → **regresión**: buscar qué se modificó recientemente en el lanzamiento del reporte
  desde el cierre (o en el SP que arma el encabezado).
- El N° de sesión puede quedar como dato secundario ("dejarlo en un costado").
- Alcance: todas las cajas de OASIS y también MAIPU → el arreglo debe ir en el flujo/objeto común, no
  en una configuración por caja.
- **Anomalía a verificar**: en la captura actual la apertura (21:00:32) es posterior al cierre
  (09:34:34) del mismo día, y el saldo inicial coincide con el de la otra caja. Puede que el reporte
  al cerrar lea datos de otro registro (no solo el título), o que la hora se formatee mal (AM/PM).
  Revisarlo antes de dar el arreglo por completo.

## Pendiente

- Desarrollador: identificar qué pantalla de cierre y qué reporte usa OASIS. No es el 331 de
  DESARROLLO, y "Consulta de Caja" no aparece como Reporte Web: probablemente sea legacy o de la
  base del cliente. Comparar los parámetros del reporte al cerrar con los de la consulta, buscar el
  cambio que lo rompió y revisar la anomalía de horas y saldo.
- Confirmar con soporte si "MAIPU" es una sucursal de OASIS o otro cliente (impacta en dónde se
  despliega).
- Siguiente: `jkmate-explore`.

## Resultado de la exploración (2026-10-22)

Causa: en Cierre Caja Jk3 (`1111210249`, `btnAceptar_Click`) el título tiene `sesión: 2121` fijo y usa
`_usuario.ALIAS`; la hora de apertura se formatea con `moment(entero)`. Opción elegida: **B** (SP nuevo
`PROC_GET_NRO_CAJA_X_MOV`). Change: `openspec/changes/rg-ticket-75101-cierre-caja-titulo-reporte/`.
