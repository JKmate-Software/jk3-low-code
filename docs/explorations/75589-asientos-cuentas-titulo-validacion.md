# Validación de ticket #75589 — Permite subir asientos desbalanceados o elección de títulos y no cuentas

**Veredicto:** Pedido bien planteado (con una corrección de datos a confirmar con el cliente).
Actualizado 2026-12-04: en Producción los datos ya están corregidos (ver "Verificación en Producción");
queda una validación defensiva al grabar, y apareció un bug nuevo y más urgente en el código del asiento.

## Verificación en Producción (2026-12-04, consultas y capturas del desarrollador)

- `CUENTAS` 5543 (`4.2.03.00.000 GASTOS DE ADMINISTRACION`): `DE_MOVIMIENTO = 0`, **0 movimientos**.
- Los 3 asientos (COD_ASIENTO 1813705/1813707/1813715) conservan su CODIGO original
  (18102836/18102838/18102846) y su ítem 5 ya está en `5710 GASTOS TARJETA DE CREDITO`, con los mismos
  importes. Se corrigieron en el lugar, después del 13/11 (última carga de `flores-test`); no se sabe
  quién ni cómo.
- No hay CODIGO duplicados por ejercicio en asientos cargados desde 2026-12-03.
- Asientos desbalanceados en Producción: solo 18105630 (+0,02) y 18106418 (-0,01), cargados en
  septiembre; son los que el cliente debe corregir por el #75470 (msj 25639). Ninguno posterior a la
  sincronización del 03/12.
- **Bug nuevo en la versión sincronizada el 03/12 (#75470):** al abrir un asiento existente, "Código"
  muestra el próximo código sugerido (18108348 en los tres) en vez del guardado. Causa probable: la
  plataforma setea Ejercicio/Empresa al cargar el registro, dispara `onSelectItem` →
  `generarProxCodigo()`. Si se edita y graba, el asiento podría renumerarse (no probado). Además
  "Nro registro" sale vacío: `FORM_ONLOADRECORD` lee `row.coD_ASIENTO`. Tratarlo como change aparte,
  prioritario.

Cliente: Parque del Descanso S.A. (base Flores). Formulario: Ingreso de Asientos (`1002011628`,
`abm/ingreso_asientos`). Verificado contra `flores-test` y DESARROLLO el 2026-12-04.

## Pedido literal
> Al hacer un asiento manual el sistema permite elegir gastos generales (titulo que agrupo distintas
> cuentas en el plan de cuentas) en vez de gastos generales (cuenta contable) lo cual provoca que
> despues el balance este desbalanceado

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que el asiento manual no permita elegir una cuenta título (agrupadora) ni grabar asientos desbalanceados. |
| **Solución implícita** | No pide una solución: reporta dos huecos de validación. |
| **Objetivo / necesidad** | Que el balance (sumas y saldos / cierre) cierre sin tener que buscar a mano qué asiento lo rompe. |
| **Contexto y motivo** | Error de carga del usuario: hay una cuenta título y una imputable con nombres parecidos. Mismo cliente que #72716 (abr 2026, "permite subir asientos desbalanceados", sin resolución registrada) y #75470 (cierre contable bloqueado por 2 asientos desbalanceados en centavos). |
| **Reglas o restricciones citadas** | Implícita: solo se imputa a cuentas de movimiento; todo asiento debe balancear. |
| **Apertura** | No. |

## Señales de alerta
- **Toca datos con impacto contable**: ya hay asientos grabados contra una cuenta título; impedirlo
  hacia adelante no los corrige.
- **El cliente atribuye el problema a otra causa** (título en el título del ticket une dos síntomas):
  el desbalance en centavos (#75470) y la imputación a títulos son causas distintas. Los asientos con
  cuenta título están balanceados en sí mismos (diferencia 0).

## Verificación en el sistema

Constatado:
- `CUENTAS.DE_MOVIMIENTO` modela la cuenta imputable (1) vs. título (0). En Flores: 82 títulos (80 con
  hijas) y 293 de movimiento.
- **Un solo título con movimientos**: `4.2.03.00.000 GASTOS DE ADMINISTRACION` (COD_CUENTA 5543), en
  3 asientos manuales de mayo 2026 (18102836, 18102838, 18102846; cargados 2026-05-15; DEBE 54.198 +
  3.960 + 4.580). Cada uno balancea. El "gastos generales" del cliente es probablemente este título
  (no existe ninguna cuenta con ese nombre; la imputable más parecida es `4.2.03.04.009 GASTOS VARIOS`).
- El JS del formulario (Flores y DESARROLLO) no valida `DE_MOVIMIENTO` al grabar, **pero el
  buscador de la columna "Cuentas" (`CONTROL_GRID_100202295_2_CLICKBUSCAR`) usa
  `browserCuentasImputables` → `PROC_GET_CUENTAS_IMPUTABLES` → vista `CUENTAS_IMPUTABLES`
  (`WHERE DE_MOVIMIENTO = 1`)** desde 2026-01-22 en Flores. El título 5543 no aparece en ese browser.
- Los 3 asientos son liquidaciones VISA cargadas a mano el 2026-05-15 en tanda (18102839, en el
  medio, usó bien `GASTOS TARJETA DE CREDITO`). Ningún asiento modelo contiene títulos. **No se pudo
  determinar cómo entró el título** con el browser filtrando (hipótesis: la cuenta era de movimiento
  en mayo y se convirtió en título después; otro formulario o importación; edición de un asiento
  existente). `CUENTAS` no tiene auditoría.
- Hay reportes de balance que filtran por `DE_MOVIMIENTO` (`PROC_BALANCE_COMPROBACION_JK3`,
  `PROC_CONTROL_BALANCE`, `PROC_LLENATEMPBALANCE`...): ahí los 62.738 del título quedan afuera y el
  balance no cierra, aunque cada asiento balancee.
- Migraciones pendientes en la base local (2026-12-04): ninguna toca Ingreso de Asientos, `CUENTAS`
  ni `DET_ASIENTOS`.
- **Desbalance**: desde 2026-04 hay validación `txtDiferencia != 0` en `FORM_ONBEFOREINSERTRECORD` /
  `UPDATE`, pero con suma en coma flotante. Así se grabaron 18105630 (+0,02) y 18106418 (-0,01) en
  sep-2026. DESARROLLO ya tiene la suma en centavos (`calcularTotalesAsiento`, fix de #75470) y según
  la memoria del #75470 ya se sincronizó a Producción Flores el 2026-12-03. `flores-test` sigue con la
  versión vieja. Esos 2 asientos son los que se le pidió corregir al cliente en #75470 (msj 25639).
- No hay trigger sobre `DET_ASIENTOS` que valide cuenta o balance (solo CHECK de integridad).

Sin verificar:
- El browser/dataset de la columna "Cuentas" de `GRILLA_DET_ASIENTOS` (si filtra o no por
  `DE_MOVIMIENTO`). La existencia de los 3 asientos de mayo indica que no filtraba en ese momento.
- Cómo trata el reporte de balance el saldo propio de una cuenta título (por qué "desbalancea": si
  suma solo hojas, los 62.738 de esos 3 asientos desaparecen del lado del debe).
- Estado real en Producción Flores (se trabajó contra `flores-test`, que puede estar desactualizada).
- Otros orígenes de asientos (asientos modelo, módulos) que también puedan imputar a títulos.

## Alternativas

| Alternativa | Resuelve | Riesgo | Afecta |
|---|---|---|---|
| **Lo pedido tal cual (recomendada)**: el selector de cuentas de Ingreso de Asientos solo ofrece cuentas de movimiento, y validación al grabar (JS + SP/servidor) que rechaza títulos; el balance ya queda cubierto por el fix en centavos de #75470 | Ambos síntomas hacia adelante | Bajo. Hay que revisar si el mismo dataset de cuentas se usa en otros formularios (cambiarlo ahí podría ocultar títulos donde sí se necesitan, p.ej. filtros de reportes) | Todos los clientes con este formulario (deseable) |
| Sin desarrollo: corrección de datos | Los 3 asientos de mayo (reimputar a la cuenta hija que corresponda) y los 2 de centavos | No evita que vuelva a pasar | Solo Flores |
| Validación a nivel base (trigger en `DET_ASIENTOS` que rechace `DE_MOVIMIENTO = 0`) | Cubre cualquier origen (manual, modelos, módulos) | Puede romper procesos automáticos que hoy graben en títulos; requiere relevar antes | Todos los procesos contables |

Recomendado: alternativa 1 + corrección de los 3 asientos con la cuenta que indique el cliente.
Evaluar la 3 solo si en la exploración aparecen otros orígenes que graben títulos.

**Ajuste tras la exploración (2026-12-04):** el selector ya filtra imputables, así que la parte "solo
ofrecer cuentas de movimiento" de la alternativa 1 ya está hecha. Lo que falta es la validación al
grabar (independiente del selector) y, si se confirma la hipótesis, impedir en el plan de cuentas
convertir en título una cuenta que ya tiene movimientos. Sin saber el origen, la alternativa 3
(trigger en `DET_ASIENTOS`) gana peso, porque cubre cualquier vía.

## Mensaje al cliente

Borrador (informativo + una pregunta para la corrección de datos; no publicado):

> Hola Facundo. Revisamos el caso: efectivamente, en el ingreso manual de asientos se puede elegir una
> cuenta título (que agrupa otras) en lugar de una cuenta imputable. Vamos a corregirlo para que solo
> se puedan elegir cuentas imputables y el sistema rechace el asiento si alguna línea usa un título.
>
> Encontramos 3 asientos de mayo 2026 cargados contra el título "Gastos de Administración"
> (N° 18102836, 18102838 y 18102846). Para que el balance cierre hay que pasarlos a la cuenta
> correcta: ¿a qué cuenta corresponde cada uno (por ejemplo, "Gastos Varios")? ¿Los corrigen ustedes
> o prefieren que lo hagamos nosotros?
>
> Sobre los asientos desbalanceados: con la actualización de la pantalla que instalamos esta semana
> (ticket de cierre contable), ya no se pueden grabar asientos con diferencias de centavos.

## Pendiente
- Cliente: cuenta destino de los 3 asientos de mayo y quién los corrige.
- Desarrollo (en `jkmate-explore`): dataset de la columna "Cuentas", otros usos de ese dataset,
  cómo calcula el balance las cuentas título, y confirmar en Producción Flores que el fix en centavos
  y la cantidad de asientos con títulos coinciden con `flores-test`.
