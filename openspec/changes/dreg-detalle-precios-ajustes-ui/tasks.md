# Tasks

## 1. Renombrar etiqueta (P8)

- [x] 1.1 Con `modificar_control`, cambiar el título de `txtActuaCotizacion` (11112920) a "Nuevo precio galeno"; verificar tras `compilar_y_previsualizar` (`exitoso: true`) que `form.html` muestra `<label>Nuevo precio galeno</label>` y ya no "Actualizar Cotizacion".

## 2. Ocultar pestaña y botón (P7, P9)

- [x] 2.1 Leer `FORM_SCRIPTS` actual de `1111210200` en `eventos/` y confirmar que existen `TAB_TAB_LIQ_PRESTA` y `CONTROL_FORM_11112963` en `form.html` (IDs de promed-test).
- [x] 2.2 Agregar en `FORM_SCRIPTS`, al cargar, el ocultamiento de la `li` de `TAB_TAB_LIQ_PRESTA`, el panel `#TAB_LIQ_PRESTA` y el `.form-group` de `CONTROL_FORM_11112963`; escribir el código completo y releerlo en frío contra el original.
- [ ] 2.3 Compilar con `compilar_y_previsualizar` y verificar con `capturar_vista_previa_formulario`: sin pestaña "Liquidación Prestador", sin "Exportar" ni hueco, "Guardar" y "Ver Historial" operables, pestaña Precio Galeno con la etiqueta nueva.

## Workflow follow-up

- Aplicar luego el mismo cambio en la base de PROMED según su circuito de despliegue.
- Archivar con `jkmate-archive` tras la validación del cliente.
