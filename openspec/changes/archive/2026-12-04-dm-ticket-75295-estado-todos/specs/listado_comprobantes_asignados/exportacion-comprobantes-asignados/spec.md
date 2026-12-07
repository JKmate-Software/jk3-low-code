## ADDED Requirements

### Requirement: Opción "Todos" en el tipo de listado
El panel Estado SHALL ofrecer el radio `RADIO_TODOS` ("Todos"), excluyente con `RADIO_PENDIENTES`, `RADIO_ASIGNADOS`, `RADIO_DES_ASIG`, `RADIO_VENTAS` y `RADIO_COBRANZAS`. Con `RADIO_TODOS` elegido, `btnExportar` (`BTNEXPORTAR_CLICK`) SHALL pedir a `PROC_LIST_COMPROBANTES_ASIG_JK3`, en una sola llamada, los estados Asignados, Desasignados, Ventas y Cobranzas (`P_INCLUIR_ASIGNADOS`, `P_INCLUIR_DESASIGNADOS`, `P_INCLUIR_VENTAS` y `P_INCLUIR_COBRANZAS` en 1) y MUST NOT pedir Pendientes (`P_INCLUIR_SIN_ASIGNAR`). Los demás filtros (talonario, rango de números, comprobante puntual, período, asignador y receptor) SHALL aplicarse igual que con un estado individual, cada estado con su fecha de referencia.

#### Scenario: Todos los estados de un talonario en un período
- **WHEN** el usuario deja `RADIO_TODOS` elegido, elige un `select_talonario`, carga `fecha_desde` 01/10/2026 y `fecha_hasta` 31/10/2026, deja vacío `select_receptor` y presiona `btnExportar`
- **THEN** el Excel `Asignacion de comprobantes.xlsx` trae, en un solo archivo, las filas de ese talonario con `ESTADO` "Asignados", "Desasignados", "Ventas" y "Cobranzas" cuya fecha de referencia cae en octubre 2026, de todas las personas

#### Scenario: Todos sin pendientes
- **WHEN** el usuario exporta con `RADIO_TODOS` elegido y el talonario tiene folios pendientes de asignar
- **THEN** ninguna fila del Excel tiene `ESTADO` "Pendiente de asignar"

#### Scenario: Todos con un receptor
- **WHEN** el usuario exporta con `RADIO_TODOS` elegido y una persona en `select_receptor`
- **THEN** todas las filas del Excel tienen esa persona en `RECEPTOR`

#### Scenario: Estado individual sin cambios
- **WHEN** el usuario elige `RADIO_ASIGNADOS` en lugar de `RADIO_TODOS` y exporta
- **THEN** el Excel trae solo filas con `ESTADO` "Asignados", como antes de este cambio

### Requirement: "Todos" elegido al abrir el formulario
Al abrir el formulario (`FORM_ONLOAD`), `RADIO_TODOS` SHALL quedar elegido, de modo que presionar `btnExportar` sin tocar el panel Estado exporte los cuatro estados con fecha.

#### Scenario: Exportar sin tocar el panel Estado
- **WHEN** el usuario abre el formulario, elige solo un talonario y el período, y presiona `btnExportar`
- **THEN** se genera el Excel con los cuatro estados con fecha de ese talonario y período (o el aviso "No hay datos para los filtros seleccionados" si no hay movimientos)

## MODIFIED Requirements

### Requirement: Validación de filtros antes de exportar
Antes de llamar al webservice, `BTNEXPORTAR_CLICK` SHALL validar los filtros y, si alguno es inválido, MUST mostrar el mensaje con `BSAlert` y MUST NOT llamar al webservice:
- ninguna de `RADIO_TODOS`, `RADIO_PENDIENTES`, `RADIO_ASIGNADOS`, `RADIO_DES_ASIG`, `RADIO_VENTAS` o `RADIO_COBRANZAS` elegida → "Seleccione el tipo de listado";
- `fecha_desde` o `fecha_hasta` cargada con una fecha que no es válida en formato DD/MM/YYYY → "La fecha Desde no es válida" / "La fecha Hasta no es válida";
- `fecha_desde` posterior a `fecha_hasta` → "La fecha Desde no puede ser posterior a la fecha Hasta".

#### Scenario: Sin tipo de listado
- **WHEN** ninguna opción de listado está elegida (incluida `RADIO_TODOS`, por ejemplo porque `FORM_ONLOAD` no llegó a marcarla) y el usuario presiona `btnExportar`
- **THEN** se muestra "Seleccione el tipo de listado" y no se llama a `PROC_LIST_COMPROBANTES_ASIG_JK3`

#### Scenario: Todos cuenta como tipo de listado
- **WHEN** el usuario presiona `btnExportar` con solo `RADIO_TODOS` elegido
- **THEN** no se muestra "Seleccione el tipo de listado" y se llama a `PROC_LIST_COMPROBANTES_ASIG_JK3`

#### Scenario: Fecha inválida
- **WHEN** el usuario escribe a mano 32/10/2026 en `fecha_desde` y presiona `btnExportar`
- **THEN** se muestra "La fecha Desde no es válida" y no se llama al webservice

#### Scenario: Fechas invertidas
- **WHEN** el usuario carga `fecha_desde` 31/10/2026 y `fecha_hasta` 01/10/2026 y presiona `btnExportar`
- **THEN** se muestra "La fecha Desde no puede ser posterior a la fecha Hasta" y no se llama al webservice

#### Scenario: Fechas vacías
- **WHEN** el usuario deja vacías `fecha_desde` y `fecha_hasta` y elige una opción de listado
- **THEN** la validación de fechas no frena la exportación
