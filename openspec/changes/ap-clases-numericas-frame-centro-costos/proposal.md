**Ticket JKmate:** #73822 -- Reporte para DIOT Infor de Comproba Y Traslado IVA

# Proposal

## Why

Revisamos las clases de formato numérico (CTRL-02 / GRID-02 de `docs/convenciones/preferencias-formularios.md`)
en los dos formularios que tocó el change `ap-ticket-73822-centro-costo-al-cambiar-cuenta`.

- **`asientos_modulos`**: cumple. Las columnas DEBE y HABER usan `jk_Numero` y los totales `jk_Moneda`.
- **`frame_centro_costos_asientos_modulos`**, que se abre en el modal de C.C, tiene dos columnas de la grilla
  `GRILLA_CENTRO_COSTOS` fuera de la convención:
  - **Monto** usa `jk_Moneda`, que en grilla está prohibida (agrega el símbolo de moneda).
  - **Porcentaje** no tiene clase de formato, así que no respeta el separador decimal de la empresa.

## What Changes

- La columna Monto (`CONTROL_GRID_100845836_3`, `MONTO_ASIGNADO`) pasa de `jk_Moneda` a `jk_Numero`.
- La columna Porcentaje (`CONTROL_GRID_100845836_4`, `PORCENTAJE`) pasa de `text-right` a `text-right jk_Numero`.
- Sin cambios de JS. Los eventos del frame ya no formatean por código: el formateo de `ONPINTARCELDA` está
  comentado y los `ONOBTENERVALOR` devuelven `valor`.

## Capabilities

### New Capabilities
- `frame_centro_costos_asientos_modulos/importes-grilla-centro-costos`: formato de los importes y porcentajes
  de la grilla de distribución en centros de costo según la configuración numérica de la empresa.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario**: `JK3-ADA/Forms/100841367-frame_centro_costos_asientos_modulos/`, columnas
  `CONTROL_GRID_100845836_3` y `CONTROL_GRID_100845836_4` de `GRILLA_CENTRO_COSTOS`. Entre los formularios
  montados, el frame solo se usa en `1111111530-asientos_modulos` (`FRAME_CENTRO_COSTO`).
- **Tools MCP**: `modificar_columna_grilla` (con `POSICION` explícito: 3 y 4) y `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema.
- **Dependencias**: ninguna nueva.
