# Cotización de desarrollo — Corrección de vista en consulta general de cliente

**Fecha:** 2026-11-13 | **Referencia:** Ticket JKmate #75345

## Pedido recibido

> Se requiere que cuando se consulte un cliente de terreno o nichos que visualice en la pestaña de
> inhumaciones, todos los inhumados de esa ubicación aunque la orden de servicio se hubiera realizado
> con un cliente anterior y que luego se haya cedido esa propiedad a otro cliente. Ejemplo: La
> propuesta 51509 tenía la propiedad JERUSALEN-D-14 y se realizó una orden de servicio para inhumar
> una persona, después se hace cesión de derecho a la propuesta 95284 y ahora esa propuesta tiene la
> propiedad JERUSALEN-D-14 y al visualizar los inhumados no sale ninguno pero sí dice parcialmente
> otorgado y confunde al consultar la información de que no haya nadie inhumado y se puede dar mala
> información diciendo que hay más espacios libres a inhumar cuando en realidad son menos.

## Lo que entendimos

Al consultar un cliente dueño de un terreno o nicho, la pestaña de Inhumaciones busca hoy los
sepelios asociados a la propuesta actual del cliente. Si esa propiedad fue cedida por otro cliente,
los sepelios anteriores a la cesión quedan ligados a la propuesta vieja y no aparecen en la lista del
nuevo dueño, aunque el sistema sí marca la propiedad como "parcialmente otorgada" — lo que puede hacer
creer que hay más espacio libre del que realmente hay.

Esta vista por propuesta es correcta en otras situaciones del sistema, así que no se va a reemplazar:
se suma una forma alternativa de consultarlo, pensada para esta pantalla.

## Qué vamos a hacer

1. En la pestaña de Inhumaciones, agregar una opción para elegir cómo ver el listado: por la propuesta
   actual (como hoy) o por la propiedad física (terreno/nicho), para que esta segunda opción muestre
   todos los sepelios de esa ubicación, incluidos los de antes de la cesión.

## Fuera de alcance

- La vista actual por propuesta no se modifica.
- No se corrige ni se migra información histórica.
- No se extiende a otras pantallas/reportes que también muestren inhumados por propuesta (se cotiza
  aparte si hace falta).

## Estimación de horas

| # | Trabajo | Horas |
|---|---|---|
| — | Análisis de la solución | 0.5 h |
| 1 | Agregar la opción de ver el listado por propiedad en la pestaña de Inhumaciones | 4 h |
| — | Pruebas y puesta en producción | 1.5 h |
| | **Total estimado** | **6 h** |

## Supuestos de la estimación

- El cambio aplica únicamente a esta pantalla.
- La propiedad asociada a la propuesta vigente está correctamente registrada al momento de la cesión;
  casos con datos mal cargados no están contemplados.
- La vista por propiedad queda como opción seleccionable junto a la de propuesta, no como reemplazo.

---

Quedamos a disposición para cualquier consulta. Con su conformidad, programamos el desarrollo.
