# Validación de ticket #75245 — Actualización de contratos VALLES UNIDOS

**Veredicto:** Confirmar necesidad (el objetivo está claro; faltan los insumos y el alcance para no
rehacer trabajo)

Cliente: VALLES UNIDOS S.A. (Chile) · Contacto: Anais González · Proceso del ticket: Tipos Contratos
(293) · Base analizada: `valles-unidos-test` · Presupuesto P-0001-00000143 aprobado el 2026-11-10 (a
valor hora; más de 5 productos, media hora por producto excedente) · Nota interna 2026-11-11: el
cliente decidió empezar por **mantenciones**.

## Pedido literal
> "ACTUALIZACIÓN DE CONTRATOS FORMATO SEGUN REGULACIÓN DE CHILE DE TODOS NUESTROS PRODUCTOS DE VENTA
> SEPULTURAS, MANTENCIONES Y DESCANSO DE CENIZAS"

Sin adjuntos. El único otro mensaje del cliente es sobre el cobro ("¿por cada contrato a cambiar el
sistema se anexa este cobro?").

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Actualizar el formato (impresión) de los contratos de todos los productos de venta: sepulturas, mantenciones y descanso de cenizas. |
| **Solución implícita** | Cambiar el texto/diseño del contrato impreso. Es una solución razonable para el objetivo, pero no dice qué cambia. |
| **Objetivo / necesidad** | Que los contratos que firman sus clientes cumplan una regulación chilena vigente (cumplimiento legal). Inferido: el texto no lo dice explícitamente pero "según regulación" lo implica. |
| **Contexto y motivo** | No se indica **qué** regulación (ley, reglamento, circular), desde qué fecha rige ni qué exige (cláusulas, datos obligatorios, formato). |
| **Reglas o restricciones citadas** | "Regulación de Chile", sin identificar. |
| **Apertura** | No deja abierta otra vía. |

## Señales de alerta

- **El dato pedido puede no existir en el sistema**: una regulación de contratos suele exigir datos
  además de texto (p. ej. costo total, detalle de cuotas e intereses, plazos de retracto, datos del
  beneficiario, ubicación de la sepultura). Si el formato nuevo pide algún dato que hoy no se carga, ya
  no es "cambiar el formato" sino agregar campos o cálculos. Hay que verlo con el texto en la mano.
- **La solución cambia el comportamiento para todos**: si se modifica el reporte de contrato existente,
  las **reimpresiones de contratos ya firmados** saldrían con las cláusulas nuevas, distintas de lo que
  el cliente firmó. Hay que definir desde qué fecha aplica y si los contratos anteriores conservan su
  formato.
- **Alcance indefinido ("todos nuestros productos")**: en la base hay ~15 tipos de contrato con ventas
  en 2026 (ver abajo). El presupuesto es por producto, así que el alcance exacto impacta en el costo.
- **Contenido legal**: el texto de las cláusulas lo tiene que proveer el cliente (o su asesor legal).
  JKmate no debería redactar ni interpretar la regulación.

## Verificación en el sistema

Constatado en `valles-unidos-test`:

- `TIPOS_CONTRATOS` tiene texto configurable por tipo (`TEXTO`, `TEXTO_HTML`, `TEXTO_PIE`,
  `TEXTO_PIE_HTML`, `COD_FORMATO_CARTA`). Los tipos viejos (84–101) tienen `TEXTO` cargado (~30.000
  caracteres en los de parcela); **los tipos activos de 2026 (102–117) lo tienen vacío**, así que hoy su
  contrato no sale de ese texto sino, presumiblemente, de un reporte web.
- Tipos con movimiento reciente, agrupados según el pedido (agrupación **inferida por nombre**, a
  confirmar con el cliente):

  | Grupo | Tipos (COD — nombre — contratos — último) |
  |---|---|
  | Mantenciones | 111 Mantención Perpetua Simple (140, 2026-11-04) · 113 Mantención Perpetua Integral (213, 2026-11-04) · 106 Mantención Perpetua Doble (24, 2026-10-31) · 101 Servicio de Mantención Perpetura (97, último 2025-07) |
  | Sepulturas | 103 Valle De La Memoria (110) · 104 Valle De La Paz (67) · 105 Valle Del Descanso (61) · 112 Valle De Las Rosas (48) · 102 Jardín Mausoleo Privado (7) · 114 Valle Ribera de los Recuerdos (0) · 84/88/90 Venta Futuro/Inmediata VU (históricos, último 2025) |
  | Descanso de cenizas (?) | 107 Destellos de Luz (16) · 108 Cascada De La Luz (5) — hipótesis |
  | Cremación (¿entra?) | 115 Integral (0) · 116 Esencial (3) · 117 Ceremonial (2) · 97/98 (último 2025) |

- `REPORTES_WEB` tiene muchos reportes de contrato (`crm_reporte_contrato`, `reporteContratoDeVenta`,
  `Contrato_nominado_*`, `Contrato_cenizario_*`, etc.), varios de otros clientes.

Sin verificar (pregunta abierta para la exploración):

- **Qué reporte imprime hoy el contrato de cada tipo activo** (en particular 106/111/113 de
  mantenciones) y si ese reporte es compartido con otros tipos o clientes. No se encontró el vínculo
  tipo de contrato → reporte en dos búsquedas; `LOG_REPORTES` no tiene `COD_REPORTE_WEB`.
- Qué regulación es y qué exige.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| A | Lo pedido tal cual: modificar los reportes de contrato actuales con el texto nuevo | Contratos nuevos con el formato legal | Reimpresiones de contratos ya firmados salen con cláusulas que no firmaron; si el reporte es compartido, cambia para otros tipos; si la regulación exige datos inexistentes, queda incompleto | Todos los contratos del tipo, viejos y nuevos |
| B | Sin desarrollo: cargar el texto en `TIPOS_CONTRATOS.TEXTO_HTML` desde Tipos Contratos | Solo si el contrato impreso usara ese texto | Los tipos activos no lo usan hoy (está vacío): probablemente no aplica | — |
| **C (recomendada)** | Formato nuevo **por versión**: el cliente entrega el texto aprobado por producto; se arma un formato nuevo que rige para contratos desde una fecha de vigencia, conservando el anterior para los ya firmados; se relevan antes los datos que exige la regulación y si existen en el sistema | Cumplimiento legal sin alterar contratos firmados; alcance y costo claros por producto | Requiere que el cliente defina vigencia y entregue textos; más trabajo inicial si faltan datos | Solo contratos nuevos desde la vigencia |

## Mensaje al cliente

> Hola Anais, ¿cómo estás?
>
> Entendemos que lo que necesitan es que los contratos que firman sus clientes cumplan con una nueva
> regulación chilena, empezando por los de mantención y siguiendo después con sepulturas y descanso de
> cenizas.
>
> Para hacerlo bien de entrada y no tener que rehacer trabajo, necesitamos algunos datos:
>
> 1. ¿Nos pueden enviar el texto final del contrato de mantención ya aprobado por ustedes (o su
>    asesor legal), idealmente en Word, marcando lo que cambia respecto del actual? ¿Qué regulación es?
> 2. Los productos de mantención que vemos en el sistema son: Mantención Perpetua Simple, Doble e
>    Integral. ¿Son los tres? ¿Llevan el mismo texto o uno distinto cada uno?
> 3. ¿Desde qué fecha debe usarse el formato nuevo? Si se reimprime un contrato firmado antes de esa
>    fecha, ¿debe salir con el formato anterior (el que el cliente firmó)?
> 4. ¿El formato nuevo exige algún dato que hoy no se carga al hacer el contrato (por ejemplo, datos
>    del beneficiario, detalle de cuotas, plazos)?
>
> Con eso les confirmamos el trabajo para mantenciones y armamos la lista de productos para las
> siguientes etapas.
>
> Saludos.

## Actualización 2026-11-17 — insumo del cliente

El desarrollador aportó lo que pidió el cliente (mensaje de Anais González del 01/10/2026, captura
`workspace/contratos valles unidos.png`). Es un cambio de **formato**, no de texto, sobre el reporte
`contratoMantencionPerpetuaVU`:

| Elemento | Pedido | Hoy en el reporte |
|---|---|---|
| Tipografía | Arial | Sin familia definida (default Stimulsoft = Arial) |
| Cuerpo | 12 pt | Cláusulas 9 pt (hoja 1) y 11 pt (hojas 2-4); grilla de datos del titular/precio en 8 pt (default) |
| Títulos | 14 pt negrita | 10-11 pt negrita (solo el título del documento en 14) |
| Alineación | Justificado | Cláusulas ya justificadas (`<div align="justify">` / `Width`), salvo `Text9` |
| Interlineado | 1,5 | 1 (sin `LineSpacing`) |
| Margen izq. / der. | 3,0-4,0 / 2,0-2,5 cm | 1 / 1 cm |
| Margen sup. e inf. | 2,5 cm | 1 cm |
| Papel | Carta (21,59 × 27,94) | A4 (21 × 29,7) |

Reporte (Stimulsoft 2020, JSON de ~1 MB, casi todo imágenes): `REPORTES_WEB.COD_REPORTE_WEB`
11174172, 5 `StiPage` de **maquetación fija** (cada hoja tiene su propio `HeaderBand` con las cláusulas
en posiciones absolutas; la hoja 1 tiene `CanGrow: false`), ~12.700 caracteres de cláusulas, una grilla
de datos dibujada con ~50 líneas/rectángulos, 2 imágenes (logo y pie). Datasources:
`wsListarDatosPreContratos`, `INFO_REPORTE`, `INFO_EMPRESA`, `INFO_USUARIO`. La versión vigente en
`valles-unidos-test` (COD_MODIFICACION 3, 2025-09-03) tiene el mismo largo que la copia en DESARROLLO
(COD_MODIFICACION 1, 2026-11-04): se trabaja en DESARROLLO.

**Factibilidad: sí**, pero no es un ajuste de propiedades: el área útil baja de 19 × 27,7 cm a ~16,6 ×
22,9 cm y el texto crece (~1,3× por fuente y 1,5× por interlineado), así que las cláusulas no entran en
las hojas actuales. Hay que rehacer la maquetación: estimado de 5 a ~8 hojas. Lo más sano es pasar las
cláusulas a bandas que crezcan y corten página solas, en vez de redistribuir a mano 5 hojas fijas.

**Decisiones del desarrollador (2026-11-17):** 12 pt e interlineado 1,5 también en la grilla de datos
de la hoja 1; márgenes izq. 3,0 / der. 2,0 / sup. e inf. 2,5 cm; las cláusulas pasan a bandas que
crecen y cortan página solas. Se guarda respaldo del JSON vigente antes de modificar. Como no cambia
el texto, reimprimir contratos viejos con el formato nuevo no altera lo firmado. Para mantenciones, el
veredicto pasa a **Pedido bien planteado** → `jkmate-propose`. Sepulturas y descanso de cenizas siguen
con las preguntas de arriba.

## Pendiente

- Cliente: texto aprobado por producto y regulación (1), lista de productos de mantención (2), fecha de
  vigencia y tratamiento de reimpresiones (3), datos nuevos requeridos (4). También confirmar qué
  productos son "descanso de cenizas" y si entran los de cremación.
- Desarrollador (exploración): qué reporte imprime hoy el contrato de 106/111/113 y si es compartido;
  si existe un mecanismo de versión por fecha para el formato.
