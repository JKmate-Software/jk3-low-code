# Tasks

Todas las consultas son `SELECT` en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`).

## 1. Extracción

- [x] 1.1 Correr el cruce A (comprobante y cliente contra asiento), sin filtro de fecha, y guardar el resultado. Verificación:
  da unas 100 líneas en 2026 y 222 en 2025 (medido el 16/12/2026), o la variación se explica por movimientos nuevos, e incluye
  C-0094-00006180 (asiento 900511771, comprobante 9005117718).
- [x] 1.2 Correr el cruce B (cliente del movimiento contra asiento) y guardar el resultado. Verificación: da unas 250 líneas en
  2026 e incluye X-0010-00266323, 00283555, 00300967 y 00317811 (asiento 32400463, cliente 8278267).
- [x] 1.3 Correr el cruce C (asiento del recibo contra asiento de la factura) en `CUOTAS_PERIODICAS` y `CUOTAS`, incluidos los
  movimientos sin cliente, y guardar el resultado. Verificación: incluye X-0010-00199304, 00242120 y 00329727 con sus
  facturas P-0022-00000630, M-0012-00650501 y M-0012-00766988.
- [x] 1.4 Traer, para los documentos encontrados, a nombre de quién está cada uno en `CLIENTES` y su saldo actual en la
  13050501. Verificación: el saldo de tres documentos coincide con el de `LIST_BALANCE_PRUEBA_3RO_CONTAB` a la misma fecha.

## 2. Excel y análisis

- [x] 2.1 Armar los casos y clasificarlos según design.md (decisiones 2 a 4). Verificación: ninguna línea de asiento se cuenta
  en dos casos, ningún caso queda sin tipo, y La Luz sale como "Dígito de verificación o formato" y 21787823 / 663405 como
  "Terceros distintos".
- [x] 2.2 Generar `workspace/Plenitud/tarea-7277/terceros-documento-distinto-<AAAAMMDD>.xlsx` con las hojas Casos, Resumen y
  Detalle. Verificación: reabrirlo con `openpyxl` y comprobar que el Resumen cierra contra Casos y Detalle en cantidad e
  importe, que los documentos son texto y que "Documento correcto" está vacía.
- [x] 2.3 Escribir `docs/explorations/7277-terceros-documento-distinto.md` con fecha y hora de los datos, totales por tipo,
  consultas usadas y límites. Verificación: los totales son los del Resumen y no hay nombres ni documentos fuera de los
  casos de la tarea.

## 3. Revisión

- [x] 3.1 Verificación manual: el desarrollador abre el Excel, revisa al menos un caso de cada tipo contra JK3 y confirma que
  se puede enviar a Sandra. (Playwright no aplica: no se toca ningún formulario.)

## Workflow follow-up

- Enviar el Excel a Sandra por el ticket #75757. Lo adjunta el desarrollador.
- Con su respuesta, abrir otro change para corregir los documentos, con el estado previo guardado y el control de períodos
  cerrados.
