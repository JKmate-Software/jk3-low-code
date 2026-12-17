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
- Salir de Porcentaje sin editarlo deja de recalcular el monto. `CONTROL_GRID_100845836_4_BLUR` siempre lo
  recalculaba desde el porcentaje visible, que con `jk_Numero` queda recortado a los decimales de la empresa: un
  monto de 470.000,50 sobre 1.410.000 (33,333 %) pasaba a 469.953,00.
  - Evento nuevo `focus` en la columna Porcentaje: guarda en el control el valor que tenía al entrar. Hace falta
    porque la grilla graba el valor tipeado en la fila antes de ejecutar el BLUR, así que la fila no sirve para comparar.
  - `CONTROL_GRID_100845836_4_BLUR`: si el porcentaje es el mismo que al entrar, solo recalcula los totales.
- El resto del JS no cambia. Los eventos del frame ya no formatean por código: el formateo de `ONPINTARCELDA` está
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
- **Eventos**: `CONTROL_GRID_100845836_4_FOCUS` (nuevo) y `CONTROL_GRID_100845836_4_BLUR` (modificado).
- **Tools MCP**: `modificar_columna_grilla` (con `POSICION` explícito: 3 y 4), `crear_evento_columna_grilla` y
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema.
- **Dependencias**: ninguna nueva.
