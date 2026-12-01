// A beadási űrlap (schemaVersion 9) JSON-piszkozatának összeállítása.
// Használat: node docs/build-submission.js  -> docs/projekt-piszkozat.json
// A szövegek a docs/form/*.md fájlokból, a képek a docs/img/*.png fájlokból jönnek.
const fs = require('fs');
const path = require('path');
const D = __dirname;
const txt = (f) => fs.readFileSync(path.join(D, 'form', f), 'utf8').trim();
const img = (f) => {
  const p = path.join(D, 'img', f);
  if (!fs.existsSync(p)) return '';
  const b = fs.readFileSync(p);
  if (b.length > 2 * 1024 * 1024) throw new Error(`${f} nagyobb 2 MiB-nál`);
  const mime = f.endsWith('.png') ? 'image/png' : 'image/jpeg';
  return `data:${mime};base64,${b.toString('base64')}`;
};
const vals = JSON.parse(fs.readFileSync(path.join(D, 'form', 'values.json'), 'utf8'));

const project = {
  team: { group: '', members: [{ name: '', neptun: 'GPYOKM' }] },
  architecture: { diagram: img('architecture.png'), description: txt('2.1-architektura.md') },
  vms: {
    topology: txt('2.2-eroforrasok.md'),
    machines: vals.machines,
    picture1: img('2.2-portal.png'),
  },
  configuration: { steps: txt('2.3-konfiguracio.md'), picture1: img('2.3-nsg.png') },
  containers: { ports: vals.ports, description: txt('2.4-kontener.md'), picture1: img('2.4-docker.png') },
  services: {
    items: [
      { name: 'HTTP REST API (Nginx reverse proxy + Flask API)', containerized: 'Igen', description: txt('2.5-szolg1.md') },
      { name: 'PostgreSQL adatbázis-elérés', containerized: 'Igen', description: txt('2.5-szolg2.md') },
      { name: 'SSH + fájlátvitel (rsync SSH-n), ProxyJump', containerized: 'Nem', description: txt('2.5-szolg3.md') },
    ],
    picture1: img('2.5-api.png'),
  },
  tests: {
    command: txt('2.6-parancsok.md'),
    result: txt('2.6-eredmenyek.md'),
    picture1: img('2.6-tests-vm-b.png'),
    picture2: img('2.6-transfer.png'),
    picture3: img('2.6-external.png'),
  },
  security: { description: txt('2.7-biztonsag.md') },
  decisions: { description: txt('2.8-dontesek.md') },
  readme: { text: fs.readFileSync(path.join(D, '..', 'README.md'), 'utf8').trim() },
  delivery: { video: '' },
  extra: { text: txt('5-egyeb.md'), picture1: '', picture2: '' },
};
const out = path.join(D, 'projekt-piszkozat.json');
fs.writeFileSync(out, JSON.stringify({ schemaVersion: 9, project }, null, 2));
const n = Object.values(project).flatMap((s) => Object.entries(s)).filter(([k, v]) => /^(picture|diagram)/.test(k) && v).length;
console.log(`OK: ${out} (${(fs.statSync(out).size / 1024).toFixed(0)} KiB, ${n} kép)`);
