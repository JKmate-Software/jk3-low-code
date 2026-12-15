## 1. Respaldo

- [ ] 1.1 Antes de editar, guardar el JSON vigente de `ReporteCobranzasRealizar` (1002032) de `flores-test`. Verificar que `workspace/ReporteCobranzasRealizar.json` coincide con lo que hay en la base: sin `Sort` en la banda `Data` y con `GroupHeaderBand1` agrupando por `{getDeudaXCliente.COD_CLIENTE}`. Si coincide, sirve de respaldo; si no, exportar una copia nueva.

## 2. Cambio en el reporte (manual, desarrollador, base de prueba de Flores)

- [ ] 2.1 En el diseñador Stimulsoft, abrir `ReporteCobranzasRealizar` y, en la banda `Data` → pestaña Ordenar, agregar en este orden, todos ascendentes: `COD_CLIENTE`, `COBERTURA`, `COD_TALONARIO`, `NRO_COMPROBANTE`. Guardar. Para verificar, leer el JSON guardado (`REPORTES_WEB.REPORTE` por `firebird-clientes`, solo lectura): `Data` tiene `Sort` con esas cuatro columnas y el resto es igual a la copia de 1.1.

## 3. Verificación manual (flores-test)

No se puede automatizar: el reporte existe solo en la base del cliente, no está en `playwright/formularios.json` y la salida es un PDF de Stimulsoft. Cada ítem requiere la confirmación del desarrollador, preferentemente con captura.

- [ ] 3.1 Generar el listado filtrando ASOCIACION MUTUAL GENERATIVA. Verificar que los comprobantes salen agrupados por cobertura (primero los sin cobertura) y correlativos por número dentro de cada una. Escenario "Cliente con comprobantes de varias coberturas" del spec.
- [ ] 3.2 Generarlo dos veces con los mismos parámetros y verificar que el orden es idéntico. Escenario "Mismo listado generado dos veces".
- [ ] 3.3 Comparar "Total Cliente:" y "Total General:" con el listado generado antes del cambio, con los mismos parámetros: tienen que dar igual. Escenario "Totales antes y después del cambio".
- [ ] 3.4 Generarlo sin filtro de cliente y verificar que cada cliente aparece una sola vez, con su encabezado y su total, aunque tenga varias coberturas. Escenario "Listado de todos los clientes".
- [ ] 3.5 Si en 3.1 el orden sigue sin respetarse, parar: la causa no era la banda. Volver a explorar antes de seguir.

## 4. Pase a producción del cliente

- [ ] 4.1 Repetir 1.1 y 2.1 en la base de producción de Flores, o pasárselo a quien publique ahí. Verificar con una ejecución del listado de ASOCIACION MUTUAL GENERATIVA, en el orden de 3.1.
