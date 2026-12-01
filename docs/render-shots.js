// Naplófájlokból terminál-stílusú PNG képek készítése (Microsoft Edge headless).
// Használat: node docs/render-shots.js
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const D = __dirname;
const EDGE = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const tmp = path.join(D, 'img', '_tmp');
fs.mkdirSync(tmp, { recursive: true });

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
function colorize(line) {
  let h = esc(line);
  h = h.replace(/\[PASS\]/g, '<b style="color:#5fd068">[PASS]</b>')
       .replace(/\[FAIL\]/g, '<b style="color:#ff6b6b">[FAIL]</b>')
       .replace(/\[INFO\]/g, '<b style="color:#6cb6ff">[INFO]</b>');
  if (/^(===|###|==) /.test(line)) h = `<span style="color:#f2c94c;font-weight:700">${h}</span>`;
  if (/^\$ /.test(line)) h = `<span style="color:#9be9a8">${h}</span>`;
  return h;
}
function shot(name, title, blocks, width = 1500) {
  const lines = blocks.flatMap((b) => [`$ ${b.cmd}`, ...b.text.replace(/\s+$/, '').split('\n'), '']);
  const height = 70 + lines.length * 19 + 20;
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>
    body{margin:0;background:#1e1e1e}
    .bar{height:34px;background:#2d2d2d;display:flex;align-items:center;padding:0 14px;gap:8px;font:13px "Segoe UI",sans-serif;color:#ccc}
    .d{width:12px;height:12px;border-radius:50%}
    pre{margin:0;padding:14px 18px;font:14px/19px Consolas,"Cascadia Mono",monospace;color:#e6e6e6;white-space:pre-wrap}
  </style></head><body><div class="bar"><span class="d" style="background:#ff5f57"></span><span class="d" style="background:#febc2e"></span><span class="d" style="background:#28c840"></span>&nbsp;${esc(title)}</div><pre>${lines.map(colorize).join('\n')}</pre></body></html>`;
  const hf = path.join(tmp, name + '.html');
  fs.writeFileSync(hf, html);
  const out = path.join(D, 'img', name + '.png');
  execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', `--window-size=${width},${height}`,
    `--screenshot=${out}`, 'file:///' + hf.replace(/\\/g, '/')], { stdio: 'ignore' });
  console.log(name, fs.statSync(out).size);
}
const L = (f) => fs.readFileSync(path.join(D, 'logs', f), 'utf8');
const section = (log, start, end) => {
  const s = log.indexOf(start); const e = end ? log.indexOf(end, s + 1) : log.length;
  return log.slice(s, e < 0 ? log.length : e);
};

// architektúraábra
execFileSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--window-size=1600,900',
  `--screenshot=${path.join(D, 'img', 'architecture.png')}`, 'file:///' + path.join(D, 'architecture.html').replace(/\\/g, '/')], { stdio: 'ignore' });
console.log('architecture', fs.statSync(path.join(D, 'img', 'architecture.png')).size);

const az = L('azure-resources.log');
shot('2.2-portal', 'Azure CLI – rg-itarch-projekt-GPYOKM erőforrásai, VM-ek és peering', [
  { cmd: 'az resource list -g rg-itarch-projekt-GPYOKM -o table', text: section(az, '### az resource list', '### az vm list') },
  { cmd: 'az vm list -g rg-itarch-projekt-GPYOKM -d -o table', text: section(az, '### az vm list', '### VNet peering') },
  { cmd: 'az network vnet peering list ... ; az network nic show-effective-route-table -n nic-vm-b', text: section(az, '### VNet peering', '### NSG nsg-vm-a') + section(az, '### Effective routes', '### VM B managed') },
]);
shot('2.3-nsg', 'Azure CLI – NSG-szabályok, felügyelt identitás, automatikus leállítás', [
  { cmd: 'az network nsg rule list -g rg-itarch-projekt-GPYOKM --nsg-name nsg-vm-a / nsg-vm-b -o table', text: section(az, '### NSG nsg-vm-a', '### Effective routes') },
  { cmd: 'az role assignment list --scope <vm-b-client> ; az resource show ... shutdown-computevm-vm-a-server', text: section(az, '### VM B managed') },
]);
const sec = L('security-checks.log');
shot('2.4-docker', 'azureuser@vm-a-server – Docker Compose szolgáltatások', [
  { cmd: 'cd ~/vm-a && docker compose ps', text: L('compose-ps.log') },
  { cmd: 'docker network ls ; docker inspect itarch-api --format "{{.Config.User}}"', text: section(sec, '### Docker hálózatok') },
]);
const t = L('tests-vm-b.log');
shot('2.5-api', 'azureuser@vm-b-client – HTTP API és PostgreSQL a peeringen át', [
  { cmd: './run-tests-from-vm-b.sh   (1–2. forgatókönyv részlet)', text: section(t, '=== 1.', '=== 3.') },
]);
shot('2.6-tests-vm-b', 'azureuser@vm-b-client – teljes tesztszkript', [
  { cmd: '~/tests/run-tests-from-vm-b.sh', text: t },
]);
shot('2.6-transfer', 'azureuser@vm-a-server – SSH + rsync VM A -> VM B', [
  { cmd: '~/tests/transfer-to-vm-b.sh', text: L('transfer-vm-a.log') },
  { cmd: 'sshd -T ; jelszavas próbálkozás ; ProxyJump ; felügyelt identitás', text: section(sec, '### sshd', '### Docker hálózatok') },
]);
shot('2.6-external', 'Rendszergazda gépe (internet) – külső negatív tesztek', [
  { cmd: './tests/external-negative-tests.sh <VM A publikus IP>', text: L('external.log') },
], 1100);
fs.rmSync(tmp, { recursive: true, force: true });
