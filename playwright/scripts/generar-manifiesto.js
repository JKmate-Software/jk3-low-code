#!/usr/bin/env node
'use strict';

// Normaliza a playwright/formularios.json el resultado de la consulta de catálogo
// descrita en playwright/README.md ("Regenerar el manifiesto de formularios").
//
// Este script NO se conecta a la base: el acceso a Firebird es por MCP
// (`query_database` del server `jk3-<Instancia>`, o `db_ejecutar_query` del
// asistente), que es una consulta de SOLO LECTURA. Agregar acá un driver propio
// obligaría a cada dev a tener credenciales de base de sus N entornos, que es
// justamente lo que el change dejó fuera de alcance (design D4).
//
// Uso:
//   node playwright/scripts/generar-manifiesto.js --entorno DESARROLLO < filas.txt
//
// Entrada: una fila por línea, con el formato que emite la consulta documentada:
//   <COD_PROCESO_SISTEMA>|<proceso sin "abm/">|<NOMBRE>|<MODULO_* separados por espacios>
//
// Salida: playwright/formularios.json, ordenado por proceso y con claves estables,
// para que el diff contra el manifiesto anterior sea revisable antes de commitear.

const fs = require('node:fs');
const path = require('node:path');

const RUTA_MANIFIESTO = path.join(__dirname, '..', 'formularios.json');

function parsearArgumentos(argv) {
  const opciones = { entorno: null, salida: RUTA_MANIFIESTO };
  for (let i = 0; i < argv.length; i += 1) {
    if (argv[i] === '--entorno') {
      opciones.entorno = argv[i + 1];
      i += 1;
    } else if (argv[i] === '--salida') {
      opciones.salida = path.resolve(argv[i + 1]);
      i += 1;
    }
  }
  return opciones;
}

function parsearFila(linea) {
  const partes = linea.split('|');
  if (partes.length < 3) {
    return null;
  }
  const codProcesoSistema = Number(partes[0].trim());
  const proceso = partes[1].trim();
  const nombre = partes[2].trim();
  const modulos = (partes[3] || '').trim().split(/\s+/).filter(Boolean);

  if (!Number.isInteger(codProcesoSistema) || codProcesoSistema <= 0 || !proceso) {
    return null;
  }
  return { codProcesoSistema, proceso, nombre, modulos };
}

/**
 * Conserva las decisiones humanas del manifiesto anterior: la exclusión del ritual
 * genérico con su motivo, y la declaración de que el formulario tiene además un spec
 * puntual. Regenerar trae formularios nuevos del catálogo; no puede pisar lo que
 * alguien marcó a mano.
 */
function leerDecisionesPrevias(rutaSalida) {
  if (!fs.existsSync(rutaSalida)) {
    return new Map();
  }
  const previo = JSON.parse(fs.readFileSync(rutaSalida, 'utf-8'));
  const decisiones = new Map();
  for (const formulario of previo.formularios || []) {
    const decision = {};
    if (formulario.excluirDelRitualGenerico) {
      decision.excluirDelRitualGenerico = true;
      decision.motivoExclusion = formulario.motivoExclusion || null;
    }
    if (formulario.specPuntual) {
      decision.specPuntual = formulario.specPuntual;
    }
    if (Object.keys(decision).length > 0) {
      decisiones.set(formulario.codProcesoSistema, decision);
    }
  }
  return decisiones;
}

function main() {
  const opciones = parsearArgumentos(process.argv.slice(2));
  if (!opciones.entorno) {
    console.error('Falta --entorno <Entorno>: el manifiesto registra desde qué base se generó.');
    process.exit(2);
  }

  const entrada = fs.readFileSync(0, 'utf-8');
  const decisionesPrevias = leerDecisionesPrevias(opciones.salida);

  const lineas = entrada
    .split(/\r?\n/)
    .map((linea) => linea.trim())
    .filter(Boolean);

  // Filas que no describen un formulario navegable por `/abm/<proceso>`: el
  // catálogo trae algunas con COD_PROCESO_SISTEMA negativo (fragmentos/plantillas).
  // Se descartan, pero se informan: un descarte silencioso escondería un cambio de
  // formato de la consulta.
  const descartadas = lineas.filter((linea) => parsearFila(linea) === null);

  const formularios = lineas
    .map(parsearFila)
    .filter(Boolean)
    .map((formulario) => ({
      ...formulario,
      excluirDelRitualGenerico: false,
      motivoExclusion: null,
      // Archivo del spec puntual que además cubre este formulario, si lo hay
      // (design D5). Declararlo es lo que hace visible la doble ejecución.
      specPuntual: null,
      ...(decisionesPrevias.get(formulario.codProcesoSistema) || {}),
    }))
    .sort((a, b) => a.proceso.localeCompare(b.proceso, 'es'));

  if (formularios.length === 0) {
    console.error('No se parseó ninguna fila válida de la entrada. Ver el formato en playwright/README.md.');
    process.exit(2);
  }

  const manifiesto = {
    generadoDesde: opciones.entorno,
    generadoEl: new Date().toISOString().slice(0, 10),
    formularios,
  };

  fs.writeFileSync(opciones.salida, `${JSON.stringify(manifiesto, null, 2)}\n`, 'utf-8');
  console.log(
    `${formularios.length} formulario(s) escritos en ${opciones.salida} (catálogo de ${opciones.entorno}).`
  );
  const excluidos = formularios.filter((formulario) => formulario.excluirDelRitualGenerico);
  if (excluidos.length > 0) {
    console.log(`Se conservaron ${excluidos.length} exclusión(es) marcadas a mano.`);
  }
  const conSpecPuntual = formularios.filter((formulario) => formulario.specPuntual);
  if (conSpecPuntual.length > 0) {
    console.log(`Se conservaron ${conSpecPuntual.length} declaración(es) de spec puntual.`);
  }
  if (descartadas.length > 0) {
    console.warn(`\nSe descartaron ${descartadas.length} fila(s) que no describen un formulario navegable:`);
    for (const linea of descartadas) {
      console.warn(`  - ${linea}`);
    }
  }
}

main();
