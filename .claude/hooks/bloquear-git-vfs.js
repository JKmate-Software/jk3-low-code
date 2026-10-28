#!/usr/bin/env node
// Hook PreToolUse (Bash|PowerShell): bloquea git cuando opera a través de la unidad virtual Z:.
// La capa de escritura de WinFsp corrompe archivos, y git reescribe .git/index aun en lecturas
// (índice corrupto el 2026-10-13). Git va siempre con `git -C "<carpeta real>"`.
// Fail-open: ante cualquier error de parseo o excepción sale con 0.

'use strict';

const { segmentos, tokens } = require('./bloquear-append-vfs.js');

const MENSAJE = [
  'BLOQUEADO: git a través de la unidad virtual Z: (WinFsp).',
  'La capa de escritura de WinFsp corrompe archivos y git reescribe .git/index aunque solo se lea',
  '(índice corrupto el 2026-10-13). Corré git contra la carpeta real del repo:',
  '  git -C "<REPO_REAL_PATH de .env>" <comando>',
  'Si REPO_REAL_PATH no está en .env, pedile la carpeta al desarrollador; no la adivines.',
  'Detalle en CLAUDE.md, "Git — nunca a través de la unidad virtual".',
].join('\n');

function normalizar(ruta) {
  return String(ruta).trim().replace(/^["']|["']$/g, '').replace(/\\/g, '/').toLowerCase();
}

function esZ(ruta) {
  const r = normalizar(ruta);
  return /^z:/.test(r) || r === '/z' || r.startsWith('/z/');
}

function esAbsoluta(ruta) {
  const r = normalizar(ruta);
  return r.startsWith('/') || /^[a-z]:/.test(r) || r.startsWith('~') || r.startsWith('$');
}

// Directorio efectivo tras `ruta` relativa a `cwd` (solo importa si cae o no en Z:).
function resolver(ruta, cwd) {
  return esAbsoluta(ruta) ? ruta : cwd;
}

const CAMBIO_DIR = ['cd', 'set-location', 'sl', 'chdir', 'pushd', 'push-location'];

// Valores de -C, --git-dir y --work-tree de un git. Devuelve { dirC, rutasRepo }.
function opcionesGit(args) {
  let dirC = null;
  const rutasRepo = [];
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    if (a === '-C' && i + 1 < args.length) { dirC = dirC && !esAbsoluta(args[i + 1]) ? dirC : args[i + 1]; i++; continue; }
    const m = /^--(git-dir|work-tree)(?:=(.*))?$/.exec(a);
    if (m) {
      if (m[2] !== undefined) rutasRepo.push(m[2]);
      else if (i + 1 < args.length) rutasRepo.push(args[++i]);
      continue;
    }
    if (!a.startsWith('-')) break; // subcomando: lo que sigue no son opciones globales
  }
  return { dirC, rutasRepo };
}

function comandoBloqueado(comando, cwdInicial) {
  let cwd = cwdInicial || '';
  for (const segmento of segmentos(comando)) {
    const toks = tokens(segmento);
    for (let i = 0; i < toks.length; i++) {
      const nombre = toks[i].toLowerCase().replace(/^.*[\\/]/, '');
      const args = toks.slice(i + 1);
      if (CAMBIO_DIR.includes(nombre) && i === 0) {
        const destino = args.find((a) => !a.startsWith('-'));
        if (destino) cwd = resolver(destino, cwd);
        break;
      }
      // git como comando: primer token, o precedido solo de VAR=valor o del operador & de PowerShell
      const enPosicionDeComando = toks.slice(0, i).every((t) => /^[A-Za-z_][A-Za-z0-9_]*=/.test(t) || t === '&');
      if ((nombre === 'git' || nombre === 'git.exe') && enPosicionDeComando) {
        const { dirC, rutasRepo } = opcionesGit(args);
        if (rutasRepo.some(esZ)) return true;
        const efectivo = dirC ? resolver(dirC, cwd) : cwd;
        if (esZ(efectivo)) return true;
        break;
      }
    }
  }
  return false;
}

function main() {
  let entrada = '';
  process.stdin.setEncoding('utf8');
  process.stdin.on('data', (d) => { entrada += d; });
  process.stdin.on('end', () => {
    try {
      const datos = JSON.parse(entrada);
      const herramienta = datos && datos.tool_name;
      const comando = datos && datos.tool_input && datos.tool_input.command;
      if ((herramienta !== 'Bash' && herramienta !== 'PowerShell') || typeof comando !== 'string') process.exit(0);
      if (comandoBloqueado(comando, datos.cwd || '')) {
        process.stderr.write(MENSAJE + '\n');
        process.exit(2);
      }
      process.exit(0);
    } catch (e) {
      process.exit(0);
    }
  });
  process.stdin.on('error', () => process.exit(0));
}

if (require.main === module) main();

module.exports = { comandoBloqueado };
