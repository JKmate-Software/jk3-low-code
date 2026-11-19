# Validación de ticket #73621 — ERROR-NO MUESTRA INFORMACION DEL ASIENTO CONTABLE

**Veredicto:** Pedido bien planteado (bug confirmado)

Cliente: Desarrollo Urbano de Tepic (contacto: Mireya). Análisis hecho sobre `tepic-or-test` y
contrastado con DESARROLLO (2026-11-13).

## Pedido literal
> "FORMULARIO VER COMPROBANTES PROVEEDORES EL ICONO DEBERIA MOSTRAR EL ASIENTO CONTABLE NO MUESTRA
> INFORMACION SALE EL COMPROBANTE EN BLANCO"

El ticket trae 1 adjunto (no revisado: no está disponible por el MCP).

## Descomposición

| Elemento | Contenido |
|---|---|
| Pedido literal | Que el ícono/botón de asiento de "Ver Comprobantes Proveedores" muestre el asiento contable. |
| Solución implícita | Ninguna: reporta un problema, no propone una solución. |
| Objetivo / necesidad | Consultar el asiento contable que generó un comprobante de proveedor desde la consulta de comprobantes. |
| Contexto y motivo | Pasa al pulsar "Ver Asiento" (`BTN_VER_ASIENTO`) en el formulario JK3 1002011707: el reporte abre vacío. |
| Reglas citadas | Ninguna. |
| Apertura | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación**: descartada. No es un tema de filtros ni
  de datos: el reporte recibe el parámetro con otro nombre y no puede devolver nada (ver abajo).
- Ninguna otra aplica (no toca datos, no habilita nada, no cambia comportamiento para otros
  formularios).

## Verificación en el sistema

- Formulario: **1002011707 "Ver Comprobantes Proveedores"** (JK3). No está montado en
  `JK3-ADA/Forms/`.
- Evento `click` de `BTN_VER_ASIENTO` (control 1117411203), igual en tepic-or-test y en DESARROLLO:
  ```js
  let parametros = { COD_ASIENTO_MODULO: data[sel].COD_ASIENTO_MODULO };
  ReporteJKMT.stimulsoft("reporteAsientoModulos", parametros, "", false);
  ```
- El reporte `reporteAsientoModulos` (COD_REPORTE_WEB 11174104) usa 4 webservices:
  `PROC_GET_ASIENTOS_MODULOS(@COD_ASIENTO_MODULO)`,
  `PROC_GET_ASIENTOS_MODULOS_ENCAB(@P_COD_ASIENTO_MODULO, @P_FILTRO)`,
  `PROC_GET_ASIENTOS_MODULOS_CC(@P_COD_ASIENTO_MODULO, @P_FILTRO, @ITEM)` y
  `PROC_GET_ASIENTOS_MODULOS_CUENT(@P_COD_ASIENTO_MODULO, @P_FILTRO)`.
- **Causa**: el botón manda `COD_ASIENTO_MODULO`, pero encabezado, cuentas y centros de costo esperan
  `P_COD_ASIENTO_MODULO` (o `P_FILTRO`). Con ambos nulos, `PROC_GET_ASIENTOS_MODULOS_ENCAB` filtra
  `M.COD_ASIENTO = NULL` y `TTF.FILTRO = NULL`: no devuelve filas → reporte en blanco.
- Prueba con dato real en tepic-or-test (asiento módulo 430760, comprobante proveedor 22834):

  | SP | con `P_COD_ASIENTO_MODULO = 430760` | con parámetros nulos |
  |---|---|---|
  | `PROC_GET_ASIENTOS_MODULOS_ENCAB` | 1 fila | 0 filas |
  | `PROC_GET_ASIENTOS_MODULOS_CUENT` | 3 filas | 0 filas |

- Los formularios donde sí funciona usan el nombre correcto: "Asientos Modulos" (1111111530) manda
  `P_COD_ASIENTO_MODULO`; "Ver Comprobantes" (1002011702) manda `P_COD_ASIENTO_MODULO` (un
  comprobante) o `P_FILTRO` vía `PROC_INSERT_TABLA_TEMP_FILTRO` (varios), y agrega `COD_SUCURSAL`
  con el precompilador `PRJ_SANTA_ROSA`.
- Dependencia: el reporte **no está linkeado** al formulario 1002011707 (`PROC_SIST_REPORTES_WEB`),
  ni en tepic-or-test ni en DESARROLLO; sí a 1002011702, 1111111530, 111741494 y 111741547. Como el
  reporte llega a abrirse, no parece ser lo que lo deja en blanco, pero conviene linkearlo (con
  confirmación, según `CLAUDE.md`).
- Sin verificar: el adjunto del ticket, y que la grilla `GRILLA_COMP_PROV` traiga `COD_ASIENTO_MODULO`
  (si no lo trajera, el usuario vería "El comprobante no tiene asiento", no el reporte en blanco).

## Alternativas

| Alternativa | Qué resuelve | Riesgo | Afecta a |
|---|---|---|---|
| **Corregir el evento de `BTN_VER_ASIENTO`: mandar `P_COD_ASIENTO_MODULO` (y `COD_SUCURSAL` con `PRJ_SANTA_ROSA`, como los otros formularios) + linkear el reporte al formulario** ✅ recomendada | El asiento se muestra completo. | Bajo: cambio de una línea en un evento de solo consulta. | Todos los clientes con ese formulario (comportamiento hoy roto para todos). |
| Mandar ambos nombres (`COD_ASIENTO_MODULO` y `P_COD_ASIENTO_MODULO`) | Igual que la anterior, cubre el webservice `PROC_GET_ASIENTOS_MODULOS`. | Ninguno adicional; revisar si el reporte usa ese dataset. | Igual. |
| Sin desarrollo | Ver el asiento desde "Asientos Modulos" o "Ver Comprobantes". | Rodeo manual, no resuelve el botón. | Solo el usuario. |

## Mensaje al cliente
No aplica (pedido bien planteado). Si se quiere dar aviso de avance:

> Hola Mireya, revisamos el botón para ver el asiento en "Ver Comprobantes Proveedores" y encontramos
> la causa: el formulario no le pasa correctamente al reporte cuál es el asiento, por eso sale en
> blanco. Vamos a corregirlo y les avisamos cuando esté disponible. Mientras tanto, pueden ver el
> asiento desde la consulta de Asientos de Módulos.

## Pendiente
- Desarrollador: decidir si se corrige solo el parámetro o también se replica la selección múltiple
  de "Ver Comprobantes" (1002011702).
- Confirmar con el adjunto que el caso del cliente es este botón.
- Tomar el formulario 1002011707 en DESARROLLO para corregirlo.
