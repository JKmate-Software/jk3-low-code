# Validación de ticket #74695 — REPORTE DE DEPRECIONES

**Veredicto:** Confirmar necesidad (el reporte pedido es el adecuado; hay que cerrar definiciones
antes de construirlo porque los datos de bajas no alcanzan para aplicar la regla tal cual).

Cliente: Inmobiliaria de Cortés (Honduras) · Contacto: Kevin Batres · Presupuesto P-0001-00000189
aprobado el 2026-11-30 por **1,00 h**.

## Pedido literal
> Este es un nuevo reporte para depreciaciones, en el cual se pide una fecha para poder listarlo y que
> se ordene por subgrupos; Muestra todos los bienes de uso que estén activos o se hayan retirado en el
> año en curso, si se retiró el año anterior no debe aparecer […] el saldo va en 0 si se compró en el
> año en curso y si se compró antes va el valor de compra, en la columna adquisiciones va el valor de
> compra si se compró en el año en curso, en retiro va el valor de compra si se retiró este año […]
> luego viene una columna saldo de nuevo al corte del año anterior aquí va lo depreciado hasta el 31 de
> dic del año anterior, en la segunda columna adquisiciones va lo depreciado este año, en el caso que se
> haya retirado va el saldo de la depreciación en el momento del retiro y el saldo es el saldo +
> adquisición − retiro.

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Reporte nuevo con fecha de corte, agrupado por subgrupo, exportable a Excel. |
| Solución implícita | Es un reporte, pero la necesidad es explícita: el cuadro de evolución de bienes de uso y depreciación acumulada (anexo contable estándar). |
| Objetivo / necesidad | Presentar/conciliar el anexo de activo fijo del ejercicio: valor de origen y depreciación acumulada, con saldo inicial, altas, bajas y saldo al corte. |
| Contexto y motivo | Cierre contable / anexo de estados financieros. Frecuencia: anual o al corte que elijan. |
| Reglas citadas | Bienes retirados en años anteriores no aparecen; retirados en el año sí. "Año en curso" se infiere como el año de la fecha de corte (no confirmado). |
| Apertura | No la hay. |

Estructura de columnas que se deduce (a confirmar):

| Bloque | Saldo inicial (31/12 año ant.) | Adquisiciones / Del año | Retiros | Saldo al corte |
|---|---|---|---|---|
| Valor de origen | Valor de compra si se compró antes del año, 0 si no | Valor de compra si se compró en el año | Valor de compra si se retiró en el año | Inicial + adq. − retiros |
| Depreciación | Depreciado hasta el 31/12 año anterior | Depreciado en el año (hasta el corte) | Depreciación acumulada del bien al retiro | Inicial + del año − retiros |

## Señales de alerta
- **El dato pedido puede no existir en el sistema**: la regla "retirado este año sí, años anteriores
  no" necesita fecha de retiro, y en `honduras-test` 1.487 de los 1.912 bienes en estado BAJA no tienen
  `FECHA_BAJA` (ver abajo). Casi todos se dejaron de depreciar antes de 2025, pero 50 se depreciaron
  en 2026 y pueden ser retiros de este año sin fecha. Además, 92 activos tienen fecha de baja.
- **Ambigüedad de "año en curso" vs fecha de corte**: si el corte es 30/06/2026, ¿el año es 2026 y la
  depreciación del año va del 01/01 al 30/06? Con un corte de un año anterior (re-emitir el anexo
  2025) el "año en curso" literal da otro resultado.
- **Interpretación de columnas**: el texto mezcla "adquisiciones" para la depreciación del año y no dice
  si la columna de retiros de depreciación resta. Se deduce el cuadro estándar, sin confirmar.
- Fuera de lo funcional: el presupuesto aprobado (1 h) no cubre un SP + reporte + Excel con estas
  reglas. Avisar internamente antes de arrancar.

## Verificación en el sistema
Reanálisis 2026-12-02 sobre `honduras-nueva-test` (`firebird-clientes`, copia más reciente:
depreciaciones hasta 2026-10-01). Las cifras de `honduras-test` coinciden salvo 12 bienes activos
nuevos y ~540 depreciaciones más.

- No existe un reporte web de depreciaciones (`listar_reportes` "DEPREC": sin resultados) ni un SP de
  evolución. Hay `PROC_GET_SUBGRUPOS_BIENES_USO` y `PROC_GET_BIENES_USO` (reutilizables para el
  agrupado por subgrupo y los datos del bien).
- `BIENES_USO`: 3.745 bienes. Tiene `FECHA_ALTA`, `FECHA_BAJA`, `VIDA_UTIL`, `COD_ESTADO_BIEN_USO`
  (2 ACTIVO, 3 BAJA, 4 GASTO) y los equivalentes `_NIF`. El valor de compra sale de
  `ARTICULOS.PRECIO_COMPRA` (análisis #74905/#74907).
- Depreciaciones: `BIENES_USO_DEPRECIACIONES` 81.722 filas (última 2026-10-01);
  `BIENES_USO_DEPRECIACIONES_NIF` 0 filas → el reporte sería sobre la depreciación fiscal.
- Calidad de datos de bajas:

  | Estado | Bienes | Con FECHA_BAJA | Baja en 2026 | FECHA_BAJA futura |
  |---|---|---|---|---|
  | ACTIVO (2) | 1.748 | 92 | 41 | 16 (máx. 2030-11-30) |
  | BAJA (3) | 1.912 | 425 | 2 | 0 |
  | sin estado | 85 | 85 (máx. 2003) | 0 | 0 |

  Hay activos con fecha de baja (incluso futura) y bajas sin fecha: `FECHA_BAJA` no parece ser
  siempre "fecha de retiro". El comprobante de baja (`NRO_COMPROBANTE_BAJA_AMOR`) solo está en 3
  bienes: no sirve como fecha alternativa.
- Última depreciación de los casos inconsistentes (sirve para acotar el problema):

  | Grupo | Bienes | Sin depreciación | Últ. dep. en 2026 | en 2025 | antes de 2025 | Dep. posterior a la baja |
  |---|---|---|---|---|---|---|
  | BAJA sin fecha | 1.487 | 0 | **50** | 0 | 1.437 | — |
  | ACTIVO con fecha de baja | 92 | 47 | 19 | 2 | 24 | 3 |

  Las 1.437 bajas sin fecha dejaron de depreciarse antes de 2025: tratarlas como retiradas en años
  anteriores (excluirlas) es razonable. El problema real son **50 bienes** en BAJA sin fecha que
  se depreciaron en 2026: pueden ser retiros de este año sin fecha cargada. Los 92 activos con
  fecha de baja parecen usar el campo con otro sentido (algunos siguen depreciándose después).
  Sin verificar: qué proceso graba `FECHA_BAJA`.
- Sin verificar: estado GASTO (4) no tiene bienes en la copia; si aparece, ¿se incluye?

## Alternativas

| # | Alternativa | Resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| A | Lo pedido tal cual, interpretando "retiro" = `FECHA_BAJA` en el año | El anexo para los bienes con datos completos | 1.487 bajas sin fecha quedan mal clasificadas (aparecen o desaparecen según el criterio); los activos con fecha de baja futura podrían restarse como retiro |
| B | Sin desarrollo | — | No hay reporte equivalente en JK3; no aplica |
| **C (recomendada)** | El cuadro de evolución pedido, con definiciones confirmadas: año = año de la fecha de corte; retiro = estado BAJA con fecha de baja ≤ corte; bajas sin fecha tratadas según indique el cliente (excluir o listar aparte para corregir); depreciación fiscal | La necesidad real (anexo contable) con totales que cuadren contra la contabilidad | Requiere una respuesta del cliente y, quizás, completar fechas de baja (corrección de datos aparte) |

## Mensaje al cliente
> Hola Kevin. Entendemos que necesitan el cuadro de evolución de los bienes de uso al cierre: por
> subgrupo, el valor de compra y la depreciación acumulada, cada uno con saldo al 31/12 del año
> anterior, lo del año (compras y depreciación del período), los retiros y el saldo a la fecha que
> elijan, con salida a Excel.
>
> Para saber si un bien se retiró este año (y aparece) o antes (y no aparece), el reporte usa la fecha
> de baja. Revisando los datos vimos unos 50 bienes dados de baja, sin fecha de baja, que tuvieron
> depreciación este año, y unos 90 bienes activos con una fecha de baja cargada. Antes de armarlo
> necesitamos confirmar algunos puntos:
>
> 1. ¿El "año en curso" es el año de la fecha de corte? Por ejemplo, con corte al 30/06/2026, ¿lo del
>    año va del 01/01/2026 al 30/06/2026? ¿Necesitan poder sacarlo también con un corte de un año
>    anterior (por ejemplo, al 31/12/2025)?
> 2. Esos 50 bienes dados de baja sin fecha: ¿les cargan la fecha de baja antes de usar el reporte,
>    o prefieren que el reporte los muestre aparte para revisarlos? Los bienes activos con fecha de
>    baja, ¿los tratamos como activos (ignorando esa fecha)? Podemos pasarte el listado de ambos.
> 3. En el bloque de depreciación, ¿las columnas son: depreciación acumulada al 31/12 del año
>    anterior, depreciación del año, depreciación de los bienes retirados (que resta) y saldo al corte?
>    ¿Quieren además una columna de valor neto (valor de compra menos depreciación)?
> 4. ¿Los bienes en estado "Gasto" se incluyen o no?

## Pendiente
- Respuesta del cliente a las 4 preguntas (Kevin Batres). Mensaje publicado en el ticket el
  2026-12-02 (COD_MENSAJE_CLIENTE 25773, visible para el cliente).
- Interno: revisar el alcance frente al presupuesto aprobado de 1 h antes de comprometer la entrega.
- Interno: verificar qué proceso graba `FECHA_BAJA` y si los activos con fecha de baja futura son
  error de carga o un uso distinto del campo. Si el cliente pide el listado de los 50 + 92 bienes,
  sacarlo de `honduras-nueva-test` (o la base real).
