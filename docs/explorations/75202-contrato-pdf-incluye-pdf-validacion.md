# Validación de ticket #75202 — Corrección en contrato PDF clientes

**Veredicto:** Pedido bien planteado (error reproducido en `plenitud-test`).

**Cliente:** PROTECCION PLENITUD INC — contacto Diego Quintana · **Formulario:** Generación de Servicios Sociales Jk3 (`111161007`) · **Prioridad:** BAJA

## Pedido literal
> En Generación de servicios sociales en el botón Generar reporte se genera el contrato en PDF. Los
> contratos que tienen el producto PDF no están trayendo la X en Incluye PDF. Ver imagen adjunta. Lo
> pueden probar con el número de solicitud 475506

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que el contrato impreso marque "Incluye PDF" cuando la solicitud tiene el producto PDF. |
| **Solución implícita** | No pide una solución: reporta un dato que el contrato no muestra. |
| **Objetivo / necesidad** | Que el contrato que se entrega/firma refleje la cobertura PDF (Post Destino Final) contratada. |
| **Contexto y motivo** | Todas las solicitudes con producto PDF; ejemplo 475506. |
| **Reglas o restricciones citadas** | Ninguna. |
| **Apertura** | No. |

## Señales de alerta
- **Reporta un error, pero puede ser otra interpretación**: descartada. Se reprodujo: el contrato no
  marca la X aunque la solicitud tenga el producto PDF.
- Ninguna otra señal aplica: no habilita ni saltea nada, no toca datos contables y el cambio solo afecta
  la impresión del contrato de Plenitud.

## Verificación en el sistema

**Cadena:** botón `btnGenerarPdf` (`BTNGENERARPDF_CLICK`) → Stimulsoft `getreportpdf`, reporte
`ReportePedidoPlenitud` (carpeta `others`, `.mrt` del servidor) con `COD_CONFIGURACION` →
`PROC_GET_CONTRATO_VENTASSTMP` (único SP de Plenitud con el parámetro de salida `INCLUYE_PDF`).

**En `plenitud-test` (2026-11-04):**
- El SP de Plenitud **difiere del de DESARROLLO**: en Plenitud todas las marcas (`INCLUYE_PDF`,
  `MESHADA1/2/3`, `HADA`) ya se leen de la temporal `CONFIG_CLIENTE_SERV_ADIC_TEMP`; no tiene el email
  fijo que hay en DESARROLLO.
- `INCLUYE_PDF` = 'X' solo si la solicitud tiene un **servicio adicional** cuyo plan contenga el texto
  `'PDF'`.
- **Causa:** en la solicitud el PDF se carga como **producto principal**, no como adicional:
  `PRODUCTOS_SERV_SOC` 17 "PRODUCTO PDF PARTICULAR" (plan maestro 204 "PRODUCTO PDF PARTICULAR (PLAN
  POST DESTINO FINAL)"), presente en 9.795 filas de `CONFIG_CUOTA_PER_CLI_TEMP`. Como adicional temporal
  el PDF casi no aparece (plan 94: 1 fila; 150/173/204: ninguna).
- **Reproducido** con la solicitud 727779 (producto PDF): el SP devuelve
  `PLAN_SERVICIO_SOCIAL = "PRODUCTO PDF PARTICULAR (PLAN POST DESTINO FINAL)"` e `INCLUYE_PDF = null`.
- La **475506** ya no está en las temporales en `plenitud-test` (está generada: `CONFIG_CUOTAS_PERIODICAS`
  con el adicional 173 "POST DESTINO FINAL"), así que el SP no devuelve filas para ella en esta copia.
  Para probar, usar una solicitud pendiente con producto 17 (p. ej. 727779).
- Problema adicional del mismo criterio por texto: los planes 150 "POST DESTINO FINAL HASTA 2.SMMLV" y
  173 "POST DESTINO FINAL" no contienen "PDF", así que tampoco marcarían la X si vinieran como adicional.
  Algo parecido pasa con `INCLUYE_MESHADA1/2/3` (busca 'meshada1'… y existen "MESHADA XS1/2/3", 148/172
  "MESHADA"): fuera del reclamo, a revisar.
- `VALOR_SEGURO_PDF` nunca se calcula (queda en 0).

**Sin verificar:** la captura adjunta; que el `.mrt` mapee "Incluye PDF" al campo `INCLUYE_PDF` (muy
probable por nombre, el `.mrt` no está en BD).

## Alternativas

| Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|
| **Lo pedido (recomendada):** `INCLUYE_PDF` = 'X' si el producto principal de la solicitud es PDF (plan 204 / producto 17) **o** si tiene un adicional PDF (94, 150, 173, 204), por código de plan o con criterio acordado, no por texto `'PDF'` | La X aparece en todos los casos de PDF | Bajo; definir la lista o criterio de "plan PDF" | Solo el contrato de Plenitud |
| Mínima: sumar al `CONTAINING 'PDF'` la descripción del plan principal (`PLAN_SERVICIO_SOCIAL`) | Resuelve el producto 17 | Sigue sin marcar adicionales "POST DESTINO FINAL" | Solo Plenitud |
| Sin desarrollo | No aplica: es un error del SP | — | — |

## Mensaje al cliente
No aplica (pedido bien planteado). Aviso opcional de avance: "Encontramos la causa: el contrato buscaba el
PDF solo entre los servicios adicionales y en estas solicitudes viene como producto principal. Lo estamos
corrigiendo y les avisamos para probar."

## Pendiente
Resuelto por el desarrollador (2026-11-04), change `rg-contrato-plenitud-incluye-pdf`:
- Criterio de "plan PDF": `PLAN_SERVICIOS_SOCIALES.ABREVIATURA` contiene `PDF` (94/150/173 = `PDF`,
  204 = `PLANPDFP`), en el plan principal o en un adicional.
- Alcance: solo `INCLUYE_PDF`; Meshada y `VALOR_SEGURO_PDF` quedan fuera.
- Script sobre la versión del SP **de Plenitud**, aplicado a mano por el desarrollador.
