# Informes 22 al 28/11/2026 — Desarrollo Urbano de Tepic

Emitidos: 2026-12-06. Autor: Lic. Andrés Peláez. Generados con el skill `jkmate-client-report`.

| Informe | Destinatario | Archivo |
|---|---|---|
| Gerencial | Contador Miguel Mota (Gerencia) | [gerencial.md](gerencial.md) |
| Contabilidad | Contadora Ana Patricia | [area-contabilidad.md](area-contabilidad.md) |
| IT | Licenciada Mireya | [area-it.md](area-it.md) |

Lo que generó el skill, sin la revisión del desarrollador, está en `.generado/`.

## Ítems (numeración compartida)

| Nº | Ítem | Ref. | Estado |
|---|---|---|---|
| 1.1 | ISR: folio fiscal por producto | T6904 · Tk72215 | En producción |
| 1.2 | ISR: otorgamiento al corte | T6937 · T6982 · Tk72215 | En producción |
| 1.3 | ISR: fecha de baja por contrato | T7008 · Tk72215 | En producción |
| 1.4 | ISR: tipo de contrato, categoría y cesiones | T7014 · T7016 · Tk72215 | En producción |
| 1.5 | ISR: sin contado 2026 | T6951 · Tk72215 | En producción |
| 1.6 | ISR: panel conectado a la consulta definitiva | Tk72215 (apt-proc-consulta-isr-tepic) | En producción |
| 2.1 | Recupero de IVA: correcciones del reporte | T5963 · T6958 | En producción |
| 2.2 | Recupero de IVA: control contra el mayor | T5963 · T6958 | En producción |
| 3.1 | DIOT: comprobantes no deducibles | Tk73822 · T6938 | En producción |
| 3.2 | Herramienta de corrección de IVA | T6953 · Tk73822 (+ apt-combo-articulo-codigo-descripcion) | Terminado (próxima actualización) |
| 3.3 | Cambio de artículo en contabilizados | T6935 | Terminado (próxima actualización) |
| 3.4 | Cambio de tipo de comprobante | T6898 | En producción |
| 3.5 | Adjuntos en listado de compras | T6900 | Terminado (próxima actualización) |
| 3.6 | Proveedor no identificado | Tk75494 · T6895 (+ apt-reclasif-prov-ni-mismo-talonario) | Terminado (próxima actualización) |
| 4.1 | Asientos de ajuste de NC | T7013 · T6957 · Tk72215 | En producción |
| 4.2 | Refacturación de NC por descuento | T6979 · Tk72215 | En curso |
| 4.3 | NC rechazadas al timbrar (3 decimales) | T6957 | En curso |
| 4.4 | Traslados de anticipos duplicados | T6933 | En curso |
| 4.5 | Integración saldo Clientes Contado | T7006 · Tk72183 | En producción |
| 5.1 | Contratos sin estado al cargar inhumaciones | T6951 (ESTCONPARU) | En producción |
| 5.2 | Inventario de criptas | Tk75347 · T6927 | Terminado (próxima actualización) |
| 5.3 | Parcela MODULO XV-E-002 | — (commit 27/11) | En producción |

En curso fuera de la tabla: limpieza de objetos temporales (`apt-limpieza-fin-excepcion-tepic-prod`), casilla "Omitir en DIOT" en Artículos (próxima actualización). Los ítems "próxima actualización" no tienen confirmación de llegada a producción (el desarrollador lo dejó sin confirmar el 06/12).

## Pendientes del cliente

| Pendiente | Área | Abierto desde |
|---|---|---|
| Alta del proveedor "PROVEEDOR NO IDENTIFICADO" y validación del circuito | Contabilidad | 2026-11-16_2026-11-21 |
| Indicar otros proveedores de tasa 0% | Contabilidad | 2026-11-16_2026-11-21 |
| Saldo ISR: pagos de enero 2026 sobre saldo 2025 (descuento de ajustes 2025 en abonos 2026) | Contabilidad | 2026-11-16_2026-11-21 |
| Caso 6 del ISR (10 locales) y 3 pares PVA (PVA2486, PVA2511, PVA2560) | Contabilidad | 2026-11-22_2026-11-28 |
| Confirmar criterios propios: cancelado = Otorgado, 31/07/2016, criptas 2026, saldo NC en Clientes Contado | Contabilidad | 2026-11-22_2026-11-28 |
| Verificar plazo de 124848 y 129132 | Contabilidad | 2026-11-22_2026-11-28 |
| 21 comprobantes de la planilla de no deducibles sin corregir | Contabilidad | 2026-11-22_2026-11-28 |
| Revisar asientos de ajuste T7013 (cuenta 3974, cuentas, exceso $2,775.26) | Contabilidad | 2026-11-22_2026-11-28 |
| Registrar asientos de ajuste T6933 | Contabilidad | 2026-11-22_2026-11-28 |
| Validar listado Clientes Contado | Contabilidad | 2026-11-22_2026-11-28 |
| Reintentar timbrado de 1,743 NC | Área de NC | 2026-11-22_2026-11-28 |
| Condición de venta de 1,154 créditos | IT | 2026-11-22_2026-11-28 |
| Contratos 91575, 107103, 133820 y 2 vigentes con 1900-01-01 | IT | 2026-11-22_2026-11-28 |

Cerrados del período anterior: diferencia de $636.12 del recupero de IVA (T6958, confirmada por la contadora el 26/11); confirmación de IT sobre `PROC_COBROS_ACT` (resuelta por nosotros el 23/11).

## Excluido por interno

- `apt-pagos-pasivos-revertidos-neteo-debitos` (T6896): es de Plenitud.
- T6901 (identificación del desarrollador en tickets-jkmate-mcp), skills `jkmate-client-report`, Playwright.
- Changes de otros desarrolladores (`dm-`, `fl-`, `rg-`, `jr-`, `pg-`, `dreg-`, `ap-`).

## Preguntas recibidas

Anotá acá lo que pregunte el cliente o un área sobre este informe (fecha, quién, sobre qué ítem y qué
se respondió). El próximo informe lo tiene en cuenta.

| Fecha | Quién | Ítem | Pregunta | Respuesta |
|---|---|---|---|---|
