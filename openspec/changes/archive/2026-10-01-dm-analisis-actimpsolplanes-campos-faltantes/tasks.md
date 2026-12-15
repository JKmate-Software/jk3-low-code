## 1. Columnas nuevas en GRILLA_ANALISIS

- [x] 1.1 Con la tool MCP `agregar_columna_grilla` sobre `GRILLA_ANALISIS`
      (`COD_PROCESO_SISTEMA_CONTROL: 111749333`), agregar columna `CAMPO: "PORC_VARIACION_GRAL"`,
      `TITULO: "Porcentaje variacion (con descuento)"`, y verificar la respuesta de la tool.
- [x] 1.2 Agregar columna `CAMPO: "IMPORTE_CON_DESC"`, `TITULO: "Importe actual con descuento"`.
- [x] 1.3 Agregar columna `CAMPO: "IMPORTE_NUEVO_DESC"`, `TITULO: "Importe nuevo con descuento"`.
- [x] 1.4 Agregar columna `CAMPO: "IMPORTE_DESCUENTO"`, `TITULO: "Importe descuento"`.
- [x] 1.5 Agregar columna `CAMPO: "IMPORTE_DESCUENTO_NUEVO"`, `TITULO: "Importe descuento nuevo"`.
- [x] 1.6 Agregar columna `CAMPO: "FECHA_RENOVACION"`, `TITULO: "Fecha renovacion"`.
- [x] 1.7 Agregar columna `CAMPO: "FECHA_PROXIMA_RENOVACION"`, `TITULO: "Fecha proxima renovacion"`.
- [x] 1.8 Agregar columna `CAMPO: "FECHA_ULTIMA_RENOVACION"`, `TITULO: "Fecha ultima renovacion"`.

## 2. Formateo de fechas en el evento existente

- [x] 2.1 Editar directo `eventos/1115810223-11158732-BTNANALISIS_CLICK.js` (evento ya existente):
      dentro del `resultados.forEach`, sumar el mismo patrón ya usado para `FECHA_INICIO`/
      `FECHA_HASTA_DESCUENTO` (`item.CAMPO = (item.CAMPO == null) ? "" : moment(item.CAMPO).format("DD/MM/YYYY")`)
      para `FECHA_RENOVACION`, `FECHA_PROXIMA_RENOVACION` y `FECHA_ULTIMA_RENOVACION`, antes de
      `FuncionesGrillas.llenarGrilla("GRILLA_ANALISIS", resultados)`. Verificar leyendo el archivo
      guardado.

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` sobre el formulario y esperar `exitoso: true`.
- [x] 3.2 Releer `form.json` (lectura fresca, no la copia usada durante el análisis) y confirmar que
      `GRILLA_ANALISIS` (`COD_PROCESO_SISTEMA_CONTROL: 111749333`) tiene las 8 columnas nuevas con el
      `CAMPO` correcto.
- [x] 3.3 Releer `form.html` y confirmar que el modal `modalAnalisis` renderiza las 8 columnas nuevas
      como celdas de la grilla (no como `input type="hidden"`).

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js` (ya existía para este
      formulario), agregar un caso que presione `btnAnalisis` con un rango de configuración que
      incluya al menos un contrato con descuento configurado, y verifique que `GRILLA_ANALISIS`
      muestra las columnas `PORC_VARIACION_GRAL`, `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC`,
      `IMPORTE_DESCUENTO`, `IMPORTE_DESCUENTO_NUEVO`, `FECHA_RENOVACION`, `FECHA_PROXIMA_RENOVACION`
      y `FECHA_ULTIMA_RENOVACION` con valores no vacíos para ese contrato. Caso real relevado por
      query de solo lectura (`COD_CONFIGURACION` 624522).
- [x] 4.2 Extender el mismo caso con la verificación de que `FECHA_RENOVACION` se muestra vacía para
      un contrato sin renovación previa registrada, sin que el test falle por un error de formateo en
      el evento — el mismo `COD_CONFIGURACION` 624522 relevado no tiene filas en
      `CONFIG_CUOTA_PER_RENOVA`, así que cubre las dos condiciones con un solo registro real.
      **Verificación manual (completada)**: no se pudo ejecutar el spec de Playwright en esta sesión
      — `H:\DESARROLLO` es el mount WinFsp de esta instancia (`fsutil` confirma `Nombre del sistema
      de archivos: WinFsp`), y `playwright/README.md` advierte que instalar/correr el toolchain a
      través de esa proyección corrompe `node_modules`. En su lugar, el desarrollador (Diego Medina)
      validó manualmente en la instancia real el modal `modalAnalisis` y confirmó explícitamente
      (2026-10-01) que el comportamiento es correcto.
