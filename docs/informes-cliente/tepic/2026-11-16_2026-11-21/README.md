# Informes 16 al 21/11/2026 — Desarrollo Urbano de Tepic

Emitidos: 2026-11-22. Autor: Lic. Andrés Peláez. Generados con el skill `jkmate-client-report`.

| Informe | Destinatario | Archivo |
|---|---|---|
| Gerencial | Contador Miguel Mota (Gerencia) | [gerencial.md](gerencial.md) |
| Contabilidad | Contadora Ana Patricia | [area-contabilidad.md](area-contabilidad.md) |
| IT | Licenciada Mireya | [area-it.md](area-it.md) |

Lo que generó el skill, sin la revisión del desarrollador, está en `.generado/`. Estos tres ya
incluyen las correcciones hechas durante la prueba del skill.

## Ítems (numeración compartida)

| Nº | Ítem | Ref. | Estado |
|---|---|---|---|
| 1.1 | DIOT: tasa 0%, exento y no objeto | T6818 · Tk73822 | En producción |
| 1.2 | DIOT: conceptos que no se informan | Tk73822 · T6885 | En producción |
| 1.3 | DIOT: facturas de construcción | T6831/6834 · Tk73822 | En producción |
| 1.4 | IVA no computable en traslados y asientos | T6831 | En producción |
| 2.1 | ISR: conciliación de contratos | Tk72215 | Terminado |
| 2.2 | ISR: conciliación de importes | Tk72215 | Terminado |
| 2.3 | ISR: consulta definitiva | Tk72215 | En producción |
| 3.1 | Dividir renglón de comprobante de proveedor | T6854 | En producción |
| 3.2 | Cambiar artículo de un renglón | T6886 | En producción |
| 3.3 | Reclasificar contabilizados y centro de costo | T6892 | En producción |
| 3.4 | RFC genérico del extranjero | T6883 | En producción |
| 4.1 | Pago parcial con descuento y recibos Con Dif | T6768 | En producción |
| 4.2 | Cobros por el importe exacto | T6849 | En producción |
| 5.1 | Recupero de IVA | T5963 | En curso |
| 6.1 | Catálogo de artículos | T6881 | En producción |
| 6.2 | Cuentas en tipos de comprobantes | — | En producción |
| 6.3 | Consulta de parcelas | T6855 | En producción |

En curso fuera de la tabla: proveedor no identificado y reversión de saldos a favor (Tk75494),
casilla "Omitir en DIOT" en Artículos (migración ~01/12), limpieza de objetos `TMP_` del ISR (~28/11).

## Pendientes del cliente

| Pendiente | Área | Abierto desde |
|---|---|---|
| Alta del proveedor "PROVEEDOR NO IDENTIFICADO" | Contabilidad | 2026-11-16_2026-11-21 |
| Validar el cruce del recupero de IVA (diferencia de $636.12 de septiembre) | Contabilidad | 2026-11-16_2026-11-21 |
| Indicar otros proveedores de tasa 0% | Contabilidad | 2026-11-16_2026-11-21 |
| Confirmar el descuento de ajustes de saldo 2025 en abonos 2026 (ISR) | Contabilidad | 2026-11-16_2026-11-21 |
| Confirmar que ningún proceso externo usa `PROC_COBROS_ACT` (antes del 28/11) | IT | 2026-11-16_2026-11-21 |

## Excluido por interno

- T6833 (smoke de Playwright), tooling de `jkmate-apply`, `JKMT_DONDE_SE_USA`, convención EVT-03.

## Preguntas recibidas

Anotá acá lo que pregunte el cliente o un área sobre este informe (fecha, quién, sobre qué ítem y qué
se respondió). El próximo informe lo tiene en cuenta.

| Fecha | Quién | Ítem | Pregunta | Respuesta |
|---|---|---|---|---|
