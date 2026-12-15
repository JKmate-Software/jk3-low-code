# Validación de ticket #75385 — orden de las facturas en listado de cobranzas a realizar

**Veredicto:** Pedido bien planteado (con un detalle a confirmar: el criterio de orden)

**Cliente:** PARQUE DEL DESCANSO S.A. (el reporte sale con encabezado Empresa Flores S.A.) · **Contacto:** ROSITA
**Formulario del ticket:** 162 — Cobranza de Documentos detallado · **Prioridad:** BAJA · **Agendado:** 2026-11-17 11:30

## Pedido literal
> "el listado de cobranzas a realizar, las facturas no tienen un orden"

Adjunto: PDF "Listado Cobranzas a Realizar" (12/11/2026, cliente ASOCIACION MUTUAL GENERATIVA, 17 comprobantes).

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que las facturas del listado salgan ordenadas. |
| Solución implícita | Es un problema, no una solución: no dice qué orden quiere. |
| Objetivo / necesidad | Leer el listado para gestionar la cobranza: saber qué se debe primero y encontrar un comprobante rápido. |
| Contexto y motivo | Pasa en todos los listados. En el PDF, dentro de un mismo cliente, las filas no siguen ni la fecha ni el número (ej.: 31/8/2025, 9/10/2026, 11/11/2026 … y de nuevo 31/8/2025 más abajo). |
| Reglas o restricciones citadas | Ninguna. |
| Apertura | No la menciona. |

## Señales de alerta
- Ninguna fuerte. Es un reporte de consulta: ordenar no cambia datos, montos ni totales, y no afecta otros procesos.
- **Criterio no dicho**: "no tienen un orden" no aclara si quiere fecha ascendente (lo más viejo primero, que es lo habitual para cobrar), descendente o por número de comprobante. El PDF no tiene columna de vencimiento, así que no se sabe si "Fecha" es emisión o vencimiento.

## Verificación en el sistema
- PDF: se confirma el desorden. No coincide con fecha, número ni tipo de comprobante (FMICTE y FCE mezclados). Parece el orden natural de la consulta, sin `ORDER BY`. Totales: Total Comprobante 19.050.000,00 y Deuda 15.867.478,98.
- DESARROLLO: `listar_reportes` con "Cobranzas a Realizar" no trae resultados, y el formulario 162 no tiene reportes web vinculados. El reporte puede tener otro nombre, ser un reporte propio de la base del cliente o salir desde un browser o SP del formulario.
- **Sin verificar**: no se identificó el objeto que genera el listado (SP o reporte) y `firebird-clientes` no conectó en esta sesión, así que no se pudo mirar la base de Flores/Parque. Es lo primero a resolver en `jkmate-explore`.

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| **Lo pedido: orden fijo por cliente → fecha ascendente → número de comprobante** ✅ recomendada | Listado legible, lo más viejo primero | Bajo. Si el SP o reporte se comparte con otros clientes, también cambia su orden, lo que en general mejora la lectura | Todos los que usan el listado |
| Sin desarrollo | Exportar a Excel y ordenar a mano | Trabajo manual cada vez y no sirve para el PDF | Usuario |
| Elegir el orden en el filtro (fecha, número o importe de deuda) | Flexibilidad | Más desarrollo para un ticket de prioridad baja | Todos |

## Mensaje al cliente
Opcional. Con el veredicto no hace falta, pero sirve para fijar el criterio antes de implementar:

> Hola Rosa, vimos el listado que adjuntaste. Es cierto que dentro de cada cliente los comprobantes no salen en un orden claro. Nuestra propuesta es ordenarlos por fecha, del más antiguo al más reciente (y, a igual fecha, por número de comprobante), así se ve primero lo que hace más tiempo que se debe.
> ¿Te sirve ese orden o preferís otro (por ejemplo, del más reciente al más antiguo, o por número de comprobante)?

## Pendiente
- Rosa (cliente) confirma el criterio de orden. Si no responde, se usa fecha ascendente y luego número.
- Desarrollador: identificar el SP o reporte que genera "Listado Cobranzas a Realizar" desde el formulario 162 (no aparece por nombre en DESARROLLO) y ver si se comparte con otros clientes.
