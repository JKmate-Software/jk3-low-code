**Tarea JKmate:** #7207 -- Corregir Frame Domicilios: la calle editada como texto no se guarda (pisa con el nomenclador)
**Ticket JKmate:** #75716 -- NO SE PUEDE EDITAR EL DOMICILIO DEL CLIENTE

## Why

En Argentina (LA NATURALEZA, propuesta 22595), al cambiar la calle de un domicilio existente el sistema informa "guardado" pero la calle queda como estaba. El selector de calle del nomenclador `FDomicilio_ddlcalle` está oculto con `.hide()` pero conserva el `COD_CALLE` cargado al abrir el domicilio; `grabarDomicilioExistente` lo envía a `Actualizar_Domicilio_Web` -> `PROC_MODIF_DOMICILIO_WEB`, que con `COD_CALLE >= 0` reemplaza `CALLE` por el nombre del nomenclador y descarta el texto escrito en `FDomicilio_calle`. Confirmado en la base del cliente: el domicilio de la propuesta 22595 tiene `COD_CALLE` cargado.

## What Changes

- En el evento de formulario de `abm/frame_domicilios` (100384968, tipo 1030), las funciones `inicializarCamposArevalo` e `inicializarCamposArgentina` pasan de `$(FrameContenido + "#FDomicilio_ddlcalle").parent().hide()` a `.parent().remove()`, igual que ya hacen `inicializarCamposMexico`, `inicializarCamposEcuador`, `inicializarCamposColombia` e `inicializarCamposChile`.
- Efecto: el valor del selector deja de existir en la página, `COD_CALLE` no se envía al grabar (alta y modificación), el SP recibe `COD_CALLE` nulo y conserva la calle escrita como texto.
- Efecto colateral aceptado: al grabar en Argentina, el domicilio queda con `DOMICILIOS.COD_CALLE = NULL` (solo texto en `CALLE`), igual que en los países que ya eliminan el selector.
- Sin cambios en Paraguay (usa el selector visible y elimina el texto libre).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `frame_domicilios/armado-direccion-domicilio`: se agrega el requisito de que, en la rama Argentina/Arévalo, la calle escrita como texto libre se persista al grabar y no sea pisada por el `COD_CALLE` del nomenclador.

## Impact

- **Código/formulario afectado**: `abm/frame_domicilios` (COD_PROCESO_SISTEMA 100384968), evento de formulario 1030 (ID vigente 171243), en `JK3-ADA/Forms/100384968-frame_domicilios/eventos/` una vez tomado. Hoy el frame está en "SOLICITUD APROBADA" y no está montado: hay que tomarlo (`jkmate-form-checkout`).
- **Tools MCP**: ninguna tool de estructura (no hay controles nuevos ni movidos). Edición del `.js` del evento existente + `compilar_y_previsualizar` del frame y de los contenedores.
- **BD**: sin cambios de esquema ni de SPs. `PROC_MODIF_DOMICILIO_WEB` y `PROC_INSERT_DOMICILIO_WEB` quedan igual.
- **Dependencias nuevas**: ninguna.
- **Formularios contenedores** (el JS del frame se embebe al compilar; hay que recompilarlos y desplegarlos junto con el frame, ver memoria de frames): 21 en DESARROLLO, entre ellos Clientes (1111111486), Clientes Resumido (1000110360), Proveedores (1111111647), Legajo de Empleados (100924739), Vendedores (1111111513), Sucursales (1111111670), Generación de Servicios Sociales Jk3 (111161007), Consulta Mostrador Servicios Sociales (1000010134), Facturación de servicio de sepelio (1000110353), Sistema Funeraria Datos del Finado (100384966), Contactos (1111111554), Comercializadoras (100841225), Bancos (1111111389), Entidades (1111111503), Empresas Tarjetas (1111111502), Convenios prestadores (1111111555), Depositos (1111111562), Zonas Parques (100385063), Capilla Sepelio (100385136), Salas Velatorias (1002011556) y Frame Medios Cobro (1002011678).
- **Riesgo**: bajo. Afecta solo la rama Argentina/Arévalo; los demás usos de `FDomicilio_ddlcalle` en el frame (selectItem del load vía `JKSelectInstances`, `val()` en alta y modificación, validación comentada, `FDOMICILIO_armardireccion` solo en Paraguay) ya funcionan con el control eliminado en otros países.
- **Fuera de alcance**: corrección de domicilios ya grabados con la calle vieja, cambios al nomenclador de calles.
