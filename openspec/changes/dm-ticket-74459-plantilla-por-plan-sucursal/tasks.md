## 1. Base de datos

- [ ] 1.1 Extraer el DDL actual de `PLAN_SERV_SOC_SUCURSALES` (`extract_ddl` de `jk3-DESARROLLO`, `type: table`) y guardarlo en `db-scripts/plan_servicios_sociales/rollback/plan-serv-soc-sucursales-plantilla-rollback.sql`, con el inverso (`DROP CONSTRAINT FK_PLAN_SERV_SOC_SUC_PLANTILLA` + `DROP COD_PLANTILLA_CUOTA_PERIODICA`). Verificar: el archivo existe y el DDL tiene las dos columnas, la PK y las dos FK actuales.
- [ ] 1.2 Agregar la columna `COD_PLANTILLA_CUOTA_PERIODICA` y la FK `FK_PLAN_SERV_SOC_SUC_PLANTILLA` con `db-scripts/plan_servicios_sociales/pendientes/plan-serv-soc-sucursales-plantilla.sql`. Verificar con un `SELECT` sobre `RDB$RELATION_FIELDS`/`RDB$RELATION_CONSTRAINTS` que la columna y la FK existen y que las filas actuales quedaron en NULL.
- [ ] 1.3 Crear el SP `PROC_GET_PLANT_X_SUC_PLAN_SS` con `db-scripts/crm_cotizacion_productos/pendientes/proc-get-plant-x-suc-plan-ss.sql`. Verificar: `SELECT * FROM PROC_GET_PLANT_X_SUC_PLAN_SS(NULL)` devuelve una fila con `RESULTADO = 0`; con una sucursal sin plantilla, ninguna fila; con una sucursal a la que se le asignó plantilla en un plan vigente no institucional (dato de prueba en DESARROLLO), una fila con `RESULTADO = 1`.

## 2. ABM de planes de servicios sociales (`100841039-plan_servicios_sociales`)

- [ ] 2.1 Leer `JK3-ADA/Forms/100841039-plan_servicios_sociales/AGENTS.md` y agregar con `agregar_columna_grilla` la columna "Plantilla" a la DATAGRID `CONTROL_FORM_1111698`: `CAMPO` `COD_PLANTILLA_CUOTA_PERIODICA`, SELECT AJAX (17), dataset `SELECT COD_PLANTILLA_CUOTA_PERIODICA, NOMBRE FROM PROC_GET_PLANTILLAS_CUOTAS_PER`, `CAMPO_CLAVE_DATASET` `COD_PLANTILLA_CUOTA_PERIODICA`, `CAMPO_DESC_DATASET` `NOMBRE`, `REQUERIDO` 0, `EDITABLE` 1, `GRABAR` 1, `CLAVE_PRIMARIA` 0, `OCULTA` 0, después de la columna Sucursal (design D2). Verificar que las columnas existentes `CONTROL_GRID_1111698_1` y `_2` conservan su `POSICION` y `ORDEN`.
- [ ] 2.2 `compilar_y_previsualizar` del formulario (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando `CONTROL_FORM_1111698`: la columna nueva aparece con el dataset y las propiedades de 2.1.

## 3. Cotización del CRM (`111741626-crm_cotizacion_productos`)

- [ ] 3.1 Leer `JK3-ADA/Forms/111741626-crm_cotizacion_productos/AGENTS.md`. Dar de alta el webservice con `crear_webservice_desde_procedure` (`PROC_GET_PLANT_X_SUC_PLAN_SS`, linkeado a `crm_cotizacion_productos`) y confirmar con `consultar_parametros_webservice` el nombre real del parámetro (`P_COD_SUCURSAL`). Verificar que figura en `dependencias/dependencias.json`.
- [ ] 3.2 En `eventos/111741626-FORM_SCRIPTS.js`, agregar la función `aplicarPlantillaSucursal()` según design D4 (1 plantilla: `selectItem`; 0: `cargarPlantillaPorDefecto` con `CRMPLNTDEF` o combo sin selección; más de 1: `BSAlert` de mala configuración y combo sin selección; `RESULTADO = 0`: `BSAlert` con `MENSAJE_ERROR`; sin `PRJ_ROVIEDO`, no hace nada). Escribir el archivo completo y releerlo en frío contra el original: no se perdió código.
- [ ] 3.3 En el mismo archivo, corregir la línea 248: `$("selPlantillaCuotaPer").val()` pasa a `$("#selPlantillaCuotaPer").val()`, y mandar `undefined` si viene vacío (design D5). Verificar releyendo el archivo que el resto de la función no cambió.
- [ ] 3.4 Confirmar en `skills/esquema-eventos.json` (`relaciones_controles`) que `onSelectItem` admite el tipo 17 y crear con `crear_evento_control` el `onSelectItem` de `selSucursal` (1117411069), que solo llama a `aplicarPlantillaSucursal()`. Verificar que aparece en `eventos/` y en `eventos.json`.
- [ ] 3.5 `compilar_y_previsualizar` del formulario (esperar `exitoso: true`) y releer en frío `form.json` buscando `selSucursal`: el evento quedó asociado. Releer `eventos/111741626-FORM_SCRIPTS.js` montado: tiene la función nueva y la corrección.

## 4. Configuración de Ramón Oviedo (verificación, sin cambios de datos del change)

- [ ] 4.1 Verificar en la base de Ramón Oviedo que las categorías (`CAT_CUOTAS_PERIODICAS`) de la plantilla ACOMPAÑAR y de la plantilla de `CRMPLNTDEF` tienen `COD_ENTIDAD_XDEF` nulo (si no, `PROC_GET_PRODUCTOS_SERV2` deja de filtrar por sucursal). La base no está registrada en `firebird-clientes`: pedirle al desarrollador que corra el `SELECT` o que registre la base. Si alguna no lo cumple, frenar y decidir con el desarrollador antes de seguir.
- [ ] 4.2 Confirmar con el desarrollador que está cargada (o va a estarlo antes de probar) la configuración manual: plantilla ACOMPAÑAR asignada a los vendedores, filas ACOMPAÑAR x sucursal en `PLANTILLAS_CUOTAS_PE_SUCURSALES`, planes ACOMPAÑAR solo en las sucursales que no son de Tierra del Fuego, y la plantilla en la grilla "Sucursales" de esos planes.

## 5. Testing automatizado (Playwright)

- [ ] 5.1 Los dos formularios ya están en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "plan_servicios_sociales"` y `npm test -- -g "crm_cotizacion_productos"` y verificar que pasan. No hace falta spec puntual.

## 6. Verificación manual

- [ ] 6.1 ABM de planes en DESARROLLO: asignar una plantilla a una sucursal de un plan, grabar, reabrir y ver la plantilla; quitarla y grabar; abrir un plan viejo y grabarlo sin cambios. Confirmación del desarrollador (captura o descripción de lo visto).
- [ ] 6.2 Cotización del CRM con `PRJ_ROVIEDO`: elegir una sucursal con plantilla (se selecciona esa plantilla), una sin plantilla (queda la de `CRMPLNTDEF`), volver de una a otra, y una sucursal con dos plantillas configuradas (aviso y combo sin selección). Cotizar y ver que el listado de productos llega con la plantilla y muestra solo los productos de esa sucursal. Confirmación del desarrollador (captura o descripción de lo visto).
