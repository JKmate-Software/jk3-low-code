## Why

El cliente (Ivan Martínez) necesita dar de alta un lote grande de personas que son al mismo tiempo Usuario, Empleado y Vendedor del sistema. Hoy esto solo se puede hacer persona por persona desde los ABMs existentes, lo cual es inviable para una carga inicial masiva. El formulario `abm/importar_usuarios_empleados_vendedores` (COD_PROCESO_SISTEMA 111741698) ya existe como pantalla en blanco, pensado justamente para resolver esta carga masiva a partir de una planilla Excel que el cliente ya usa como plantilla de importación.

## What Changes

- Se completa el formulario en blanco `importar_usuarios_empleados_vendedores` con un flujo de importación desde Excel:
  - Control de subida de archivo + botón "Cargar archivo" que parsea client-side (SheetJS) la primera hoja del Excel ("Planilla imp") e inserta cada fila directo en una tabla de staging nueva `SEMI_USUARIOS_EMPLEADOS_VENDEDORES`.
  - Grilla "Datos a importar" que lee `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` y muestra una columna `MENSAJE_ERROR` por fila.
  - Botón "Validar" que ejecuta un stored procedure nuevo que recorre la tabla de staging y calcula/graba `MENSAJE_ERROR` por fila (códigos de catálogo inexistentes, campos obligatorios vacíos, etc.), sin tocar las tablas definitivas.
  - Botón "Guardar" que ejecuta un stored procedure nuevo que procesa todo el lote de la tabla de staging y da de alta, por cada fila, un Domicilio, un Empleado, un Usuario, un Vendedor y su Perfil de Seguridad, resolviendo las referencias circulares entre Usuario/Empleado/Vendedor.
  - Un segundo stored procedure nuevo, de solo lectura, que arma los campos representativos de lo recién creado para llenar una segunda grilla "Resultados".
- Se crea la tabla nueva `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` como staging del lote a importar.
- Las 20 hojas de catálogo del Excel (Perfiles Seg, Nivel Educacional, Profesión, etc.) no se importan: son solo guía para que el cliente complete la planilla con códigos válidos que ya existen en la base. Generar el Excel en blanco con esos catálogos queda fuera de alcance de este change.
- No hay detección de duplicados (ALIAS, documento u otro) en esta primera versión: cada fila válida siempre genera un Usuario + Empleado + Vendedor nuevos.
- El domicilio de cada persona siempre se crea nuevo (no se busca uno existente por Calle/Nro/Barrio).

## Capabilities

### New Capabilities
- `importar_usuarios_empleados_vendedores/importacion-masiva-usuarios-empleados-vendedores`: permite cargar un Excel con datos de personas y dar de alta en lote sus registros de Usuario, Empleado y Vendedor, con una etapa de validación previa y una grilla de resultados.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ABMs existentes de Usuarios, Empleados o Vendedor)

## Impact

- **Formulario**: `abm/importar_usuarios_empleados_vendedores` (COD_PROCESO_SISTEMA 111741698) — hoy en blanco, se completan sus controles y eventos.
- **Tools MCP para el cambio estructural**: `crear_control`, `crear_evento_control`, `crear_evento_formulario`, `agregar_script_sql_pedido` (para el DDL de `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` y los 3 stored procedures nuevos, registrado como script — no se ejecuta DDL directo).
- **Cambios de BD**:
  - Tabla nueva `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` (staging).
  - 3 stored procedures nuevos: validación de staging, alta masiva (Domicilio → Empleado → Usuario → Vendedor → Perfil de Seguridad), y listado de resultados.
  - Sin cambios en las tablas existentes `USUARIOS`, `EMPLEADOS`, `VENDEDOR`, `DOMICILIOS`, `USUARIOS_PERFILES_SEGURIDAD` (solo se insertan filas, no se altera su estructura).
- **Dependencias nuevas**: librería cliente SheetJS (`xlsx.full.min.js`) cargada desde CDN (`cdn.jsdelivr.net/npm/xlsx`) dentro de un control HTMLBOX, mismo patrón ya usado en el formulario `abm/importacion_movimientos_fondos` — no requiere declaración en `dependencias.json` por no ser un paquete de proyecto (Se carga vía `<script src>` externo, igual que la referencia existente).
