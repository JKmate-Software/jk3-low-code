#!/usr/bin/env node
'use strict';

// Verifica que ningún formulario quede cubierto a la vez por el ritual genérico y
// por un spec puntual sin que esa doble ejecución sea una decisión explícita
// (design D5). Correr después de regenerar el manifiesto o de agregar un spec
// puntual; sale con código 1 si encuentra una inconsistencia.
//
//   node playwright/scripts/validar-manifiesto.js

const fs = require('node:fs');
const path = require('node:path');

const { leerManifiesto } = require('../helpers/manifiesto');

const DIR_SPECS = path.join(__dirname, '..', 'specs');
const SPEC_GENERICO = '_smoke.spec.js';

/** Formularios nombrados por un spec puntual: archivo -> [identificador, ...]. */
function formulariosDeSpecsPuntuales() {
  const porArchivo = new Map();
  for (const archivo of fs.readdirSync(DIR_SPECS)) {
    if (!archivo.endsWith('.spec.js') || archivo === SPEC_GENERICO) {
      continue;
    }
    const contenido = fs.readFileSync(path.join(DIR_SPECS, archivo), 'utf-8');
    const identificadores = [...contenido.matchAll(/['"`](\d+-[A-Za-z0-9_.-]+)['"`]/g)].map(
      (coincidencia) => coincidencia[1]
    );
    if (identificadores.length > 0) {
      porArchivo.set(archivo, [...new Set(identificadores)]);
    }
  }
  return porArchivo;
}

function main() {
  const manifiesto = leerManifiesto();
  const porCodigo = new Map(
    manifiesto.formularios.map((formulario) => [
      `${formulario.codProcesoSistema}-${formulario.proceso}`,
      formulario,
    ])
  );

  const problemas = [];
  const declarados = new Set();

  for (const [archivo, identificadores] of formulariosDeSpecsPuntuales()) {
    for (const identificador of identificadores) {
      const entrada = porCodigo.get(identificador);
      if (!entrada) {
        // Un spec puntual sobre un formulario que no está en el manifiesto es
        // legítimo: el manifiesto refleja el catálogo de UNA base (design D4).
        continue;
      }
      declarados.add(identificador);
      if (entrada.excluirDelRitualGenerico) {
        continue; // sin doble ejecución: el genérico lo saltea
      }
      if (entrada.specPuntual !== archivo) {
        problemas.push(
          `${identificador}: lo cubre el ritual genérico y además specs/${archivo}, ` +
            `pero su entrada del manifiesto no lo declara ` +
            `(esperado specPuntual: "${archivo}", encontrado: ${JSON.stringify(entrada.specPuntual)}). ` +
            'Declaralo, o marcá excluirDelRitualGenerico si el puntual lo reemplaza.'
        );
      }
    }
  }

  for (const entrada of manifiesto.formularios) {
    if (!entrada.specPuntual) {
      continue;
    }
    const identificador = `${entrada.codProcesoSistema}-${entrada.proceso}`;
    if (!declarados.has(identificador)) {
      problemas.push(
        `${identificador}: el manifiesto declara specPuntual "${entrada.specPuntual}", ` +
          'pero ningún spec de playwright/specs/ nombra ese formulario.'
      );
    }
  }

  if (problemas.length > 0) {
    console.error('Inconsistencias entre el manifiesto y los specs puntuales:\n');
    for (const problema of problemas) {
      console.error(`  - ${problema}`);
    }
    process.exit(1);
  }

  console.log(
    `Manifiesto consistente: ${manifiesto.formularios.length} formulario(s), ` +
      `${[...declarados].length} con spec puntual declarado.`
  );
}

main();
