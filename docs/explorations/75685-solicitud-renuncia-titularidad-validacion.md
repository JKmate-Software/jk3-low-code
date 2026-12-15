# Validación de ticket #75685 — GENERAR PDF PARA CONTRATOS VIEJOS

**Veredicto:** Pedido bien planteado (re-analizado 2026-12-15 sobre lo que Soporte dejó en el
ticket). El alcance es el **pedido normalizado**, la "Solicitud de renuncia de titularidad", que el
cliente aprobó con el presupuesto P-0001-00000212. No se agrega nada más.

## Qué quedó plasmado en el ticket (en orden)

| Msj | Quién | Qué dice |
|---|---|---|
| 27196 | Cliente (René) | Texto original: PDF de contratos viejos en Escaneos para firmar la actualización, link de firma digital ("sería genial") y un formulario para gestionar la baja de un titular con su formato. |
| 27197 | Agente de Tickets (interno) | Solo un resumen del texto original y una clasificación: nueva funcionalidad, prioridad BAJA, "se puede trabajar de forma física mientras tanto". No define el alcance. |
| 27279 | Soporte (interno) | **Pedido normalizado**: cotización "Solicitud de renuncia de titularidad", basada en la entrevista con René (#74635). Deja **fuera de alcance**: la baja efectiva, la firma digital y los links, la **impresión del contrato original en contratos antiguos**, el envío a otros titulares o por WhatsApp, y las propuestas sin venta confirmada. |
| 27280-81 | Soporte | Presupuesto P-0001-00000212 asociado, pendiente de aprobación. |
| 27282 | Soporte (interno) | Especificaciones técnicas, iguales a las de la tarea #6197: formulario nuevo en el menú Ventas, **sin botón en Consulta General de Cliente 1002011519**. |
| 27283 | Soporte (interno) | "Tarea de desarrollo asignada a RGOMEZ (14 h estimadas)". |
| 27292 | Cliente | **Aprobó P-0001-00000212** (2026-12-10). |
| 27384-93 | Soporte / RGOMEZ | Ticket asignado a Roberto Gomez; 7 agendas de 2 h (del 15/12 al 30/12), en total 14 h. |

**Conclusión:** el texto del cliente es el disparador. Lo que se acordó y se aprobó es el pedido
normalizado. Los puntos "PDF de contratos viejos" y "firma digital" quedaron **explícitamente fuera de
alcance** y el cliente aprobó así. Mis vueltas anteriores, una "etapa 2" de baja efectiva y cotizar el
PDF de contratos viejos, se salían de eso: quedan descartadas.

## Alcance a implementar (pedido normalizado, tal cual)

1. Registro de solicitudes: número, fecha, usuario, contrato y titular que renuncia.
2. Formulario "Solicitud de renuncia de titularidad" en el menú Ventas: se ingresa la propuesta, se
   elige la sepultura (solo con venta confirmada) y se seleccionan uno o varios titulares vigentes, con
   su carácter.
3. Documento con el formato de La Naturaleza (`workspace/75685/SOLICITUD DE RENUNCIA 1.pdf`): el
   solicitante es el titular que renuncia; incluye los datos de la sepultura, la propuesta, la fecha de
   adquisición y los titulares.
4. PDF: una solicitud por titular, guardada como documento del contrato y visible en Consulta General
   por Cliente › Escaneos.
5. Mail con el PDF al titular que renuncia. Si no tiene mail, el sistema avisa y la solicitud se genera
   igual.

Fuera de alcance: lo que lista el pedido normalizado.

## Señales de alerta

Ninguna sin resolver. La necesidad se aclaró en la entrevista con René (#74635) y el cliente aprobó un
alcance que excluye a propósito lo que pedía el texto original y no se va a hacer.

## Verificación en el sistema

- Formato recibido el 2026-12-15 (`workspace/75685/`). Coincide con los campos de la tarea #6197.
- Escaneos (`PROC_ESCANEOS_CLIENTES`) ya lista `CONTRATOS_ESCANEOS`, así que la solicitud aparece sin
  tocar el SP. En La Naturaleza ese bloque usa `LEFT JOIN` a `TIPOS_DOCUMENTOS_ESCANEOS`, y la tabla de
  tipos está vacía en `naturaleza-test`. En DESARROLLO es `INNER JOIN`. Hay que tenerlo en cuenta al
  crear el tipo de documento nuevo.
- En La Naturaleza el contrato de las ventas nuevas figura en Escaneos como una URL
  (`contratofunerariopdf`), que inserta `PROC_GRABAR_PROPUESTA_MOV`. Es solo contexto: no se toca.

## Detalles que aportó René (2026-12-15, por fuera del ticket)

- **Titulares en el documento:** los vigentes al momento de generar la solicitud. Ajusta la
  especificación, que decía "los titulares que quedan". Entra en el punto 3 sin cambiar el alcance.
  Queda sin definir qué hacer si son más de dos, porque el formato trae dos renglones: decidirlo en el
  diseño, por ejemplo agregando renglones.
- **Deuda y nuevo titular como condición de la baja:** corresponde a la baja efectiva, que está fuera de
  alcance. El texto legal del formato ya dice que no debe registrarse deuda. Si lo quieren en el
  sistema, va en un ticket aparte.

## Alternativas

| Alternativa | Estado |
|---|---|
| **Pedido normalizado aprobado (solicitud de renuncia)** ✔ | Confirmada: aprobada por el cliente |
| PDF de contratos viejos / firma digital | Fuera de alcance (pedido normalizado) |
| Baja efectiva con control de deuda y nuevo titular | Fuera de alcance; ticket aparte si el cliente la pide |

## Mensaje al cliente

No aplica: el pedido está bien planteado y aprobado. El mensaje de inicio lo arma `jkmate-propose`.

## Pendiente

- Vincular la tarea #6197 (que sigue en #74635) a #75685, o crear una nueva: Soporte o el desarrollador.
- Avisar a Soporte de una inconsistencia: el msj 27279 dice "Horas cotizadas: 1.00 hs", pero la
  cotización estima 12 a 14,5 h y las agendas suman 14 h.
- Texto fijo del mail: acordarlo con el cliente (supuesto de la cotización).
