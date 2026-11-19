# Instalación Funeraria — Cliente ALLADIO (2026-10-28)

Registro en vivo de la configuración durante la instalación, en el orden real en que se
fue haciendo, para después armar bien el manual "Funeraria" (`COD_MANUAL=1`) y sus módulos
(`MODULOS_DE_MANUALES` / `MODULOS_AYUDAS`).

## Estado de partida (relevado antes de la visita)

Formularios de Funeraria tomados en esta instancia y su estado de ayuda asistida:

**Sin ninguna ayuda asistida cargada** (prioridad para grabar en vivo):
- `formulario_servicio_sepelios` (100385004)
- `funeraria_formularios_checklist` (100385010)
- `reportes_funeraria` (1125813939)
- `funeraria_calendario_cierre` (1125813940)
- `salidasFuneraria` (1125813951)
- `salidasFunerariaInstalacion` (1125813954)

**Con ayuda asistida vieja (2025-05), no linkeada al manual** (solo confirmar vigencia):
- `funeraria_cob_paq`, `funeraria_art`, `funeraria_des_fin`, `llamada_dat_per`,
  `llamada_cob_paq`, `llamada_art`, `funeraria_contratos`, `facturacion_serv_sepelio`

El manual "Funeraria" hoy tiene 2 módulos (`Configuración Inicial`, `UNICA`) sin ninguna
ayuda asistida vinculada todavía — se van a redefinir los módulos según el orden real de
configuración de esta visita.

## Orden de configuración en el cliente

### 1. Validar macros

Siempre lo primero: revisar que estén creadas todas las macros que necesita Funeraria (hace
falta el listado completo todavía — pendiente de completar en esta misma visita). Entre las
que sí son necesarias:

- `COBSINART`
- `ALTSERVSEP`
- `LOGTRASDF`
- `LOGTRASRET`
- `CATM_PRESE`

### 2. Registro en CALL_CENTERS

Obligatorio que exista el registro correspondiente en `CALL_CENTERS` antes de seguir —
si no está creado, falla.

### 3. Sucursales

Dos cosas obligatorias para que una sucursal se pueda usar en Funeraria:

- La sucursal tiene que estar marcada con `PRESTAN_SERVICIOS_FUNERARIOS = 1` — si no, no
  deja seleccionarla.
- El usuario tiene que tener esa sucursal relacionada (se hace desde la ficha de Usuarios)
  — si no, no le aparece para seleccionar.

### 4. ABMs de configuración

Hay varios ABMs a configurar según lo que use cada cliente — varían en cantidad, pero estos
son más o menos los obligatorios siempre:

- **Vendedores**: tienen que tener `ES_VENDEDOR_FUNERARIA = 1` — si no, no aparecen.
- **Tipos de servicios**: tiene que estar vigente (fecha de vigencia menor a la actual),
  si no no sirve.
- **Tipos de decesos**

### 5. Tipos de documentos

Al igual que Sucursales, es una configuración general del sistema (no específica de
Funeraria) pero necesaria para que funcione: hay que revisar que estén bien configurados
tanto en la tabla `DOMINIOS` como el `DOMAIN` correspondiente en la base.

### 6. Parentescos

Misma situación que Tipos de documentos: configuración general del sistema, no específica
de Funeraria, pero hay que revisarla igual (tabla `DOMINIOS` + `DOMAIN` en la base).

### 7. Carga de artículos vendibles por la funeraria

Orden obligatorio: primero las agrupaciones, después los subgrupos, y recién ahí los
artículos (un artículo necesita su subgrupo ya creado, y un subgrupo su agrupación).

Cubre todo lo que la funeraria puede vender: ataúdes, urnas, arreglos florales, catering,
trámites, traslados, y también la inhumación o cremación.

Importante: a los artículos de los que se va a llevar stock hay que colocarlos en un
subgrupo que tenga tildado "Actualiza stock" — si no, no se les lleva el control.

#### Ejemplo: configuración de ataúdes

Agrupación → Subgrupo → Artículo, en ese orden:

- **Agrupación**: `ATAUDES FUNERARIA`. Tipo de servicio de la agrupación: **Bienes de cambio**.
  No se recomienda usar prefijo en la agrupación.
- **Subgrupo**: uno por cada categoría de ataúdes que maneje la empresa (línea estándar, línea
  premium, línea económica, línea angelito, etc). Tipo de servicio del subgrupo: **Ataúdes**.
  Tildar "Actualiza stock" si se va a llevar stock de esa categoría.
- **Artículo**: código a mano, con prefijo `ATA-***` del artículo de la empresa (si la empresa
  ya tiene un código bien identificatorio propio, usar ese en vez de inventar uno nuevo).

Checklist del artículo:

- Tildar **"Bienes Compras"**.
- Solapa **Información contable**:
  - Condición de venta: en el 99% de los casos, **gravado**, completando las alícuotas en la
    grilla inferior (para Argentina, generalmente IVA 21%). Antes de cargarla, validar que la
    alícuota ya exista creada en el sistema.
  - **Sector apropiación** es obligatorio — generalmente se deja un único registro genérico
    `UNICA` creado para este fin.
- Solapa **Información para stock**:
  - Unidad de stock: `UNIDAD` para ataúdes, urnas, y casi siempre en general.
  - Stock máximo y stock mínimo.

### 8. Salas de sepelio

Se crean desde el ABM de salas de sepelio. Si se cuenta con la dirección de la sala,
conviene cargarla — queda bien tenerla documentada ahí.

Antes de poder crear una sala hace falta tener creados:

- **Artículo**: con su subgrupo de tipo servicio **Salas** (mismo orden que el resto de
  artículos vendibles: agrupación → subgrupo → artículo, ver punto 7). Según cómo tenga
  agrupados sus artículos cada cliente, generalmente hay que crear también la agrupación y
  el subgrupo propios para esto — por ejemplo, agrupación/subgrupo **SALAS VELATORIAS**.
- **Agenda**: asignarle algún color (para distinguirla visualmente de otras agendas) y
  **no tildar** "Permite horarios superpuestos".

<!-- Siguiente paso -->
