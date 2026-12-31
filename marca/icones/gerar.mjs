// Gerador dos ícones da família (chamado pelo marca/icones/gerar, dentro do container do Playwright).
//   node gerar.mjs <produto>|--todos <pasta-de-saída>
// Lê /icones/<produto>.svg e escreve a lista do README em <saída> (um produto) ou <saída>/<produto> (--todos).
// O desenho não muda: cada variante só recombina as peças do SVG (fundo, escurecido, fio de luz, glifo, ponto).
// <produto>-favicon.svg ao lado (só a marca-mãe) é o desenho para 16 a 48 px: vira o favicon (SVG e .ico) e não conta
// como produto no --todos.
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const FONTE = '/icones';
const [alvo, saida] = process.argv.slice(2);
const SEGURO_ADAPTATIVO = (50 * 66) / 108; // raio do círculo seguro do adaptativo (66 de 108), em unidades do SVG
const SEGURO_MASKABLE = 40; // zona segura do maskable do PWA: círculo de 80% do lado
const FOLGA = 0.98; // um respiro para a borda antisserrilhada não encostar no limite
const SEGURO_PERFIL = 50; // avatar de perfil: o site corta redondo, a composição cabe no círculo inscrito
// A marca-mãe (minhasuite/issues#528) foge da regra de dois tons: a cor sólida é a tinta da marca (o fundo do
// favicon), não o meio do degradê, e só ela tem os avatares de perfil (organização no GitHub, YouTube, Play) e o
// cabeçalho da página de desenvolvedor da Play (4096×2048).
const MARCA_MAE = { minhasuite: { cor: '#1E1A38', perfil: [512, 800], cabecalho: [4096, 2048] } };

// Cabeçalho da página de desenvolvedor da Play: sem texto (a Play corta as bordas conforme a tela), o ícone no centro e
// a grade dele repetida em contorno, bem apagada, sobre a tinta da marca. Opaco.
async function cabecalho(src, [w, h]) {
  const cores = [...src.matchAll(/<rect x="\d+" y="\d+" width="20" height="20" rx="6" stroke="(#[0-9A-Fa-f]{6})"/g)].map((m) => m[1]);
  const [de, ate] = cores.length ? src.match(/stop-color="(#[0-9A-Fa-f]{6})"/g).map((m) => m.slice(12, 19)) : [];
  const passo = 256; const lado = 92; const fio = 22;
  let grade = '';
  for (let y = -passo / 2, l = 0; y < h; y += passo, l++) {
    for (let x = -passo / 2, c = 0; x < w; x += passo, c++) {
      const d = Math.hypot(x + passo / 2 - w / 2, y + passo / 2 - h / 2) / (w / 2);
      const op = Math.max(0, 0.12 - 0.08 * d).toFixed(3);
      grade += `<rect x="${x + (passo - lado) / 2}" y="${y + (passo - lado) / 2}" width="${lado}" height="${lado}" rx="28" fill="none" stroke="${cores[(l * 2 + c) % cores.length]}" stroke-width="${fio}" opacity="${op}"/>`;
    }
  }
  const tam = 880;
  const html = '<!doctype html><html><head><style>html,body{margin:0}svg{display:block}</style></head><body>'
    + `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">`
    + `<defs><linearGradient id="cab" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${de}"/><stop offset="1" stop-color="${ate}"/></linearGradient>`
    + `<radialGradient id="luz" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#8F80FF" stop-opacity=".22"/><stop offset="1" stop-color="#8F80FF" stop-opacity="0"/></radialGradient></defs>`
    + `<rect width="${w}" height="${h}" fill="url(#cab)"/>${grade}`
    + `<circle cx="${w / 2}" cy="${h / 2}" r="${tam}" fill="url(#luz)"/>`
    + `${src.replace('<svg ', `<svg x="${(w - tam) / 2}" y="${(h - tam) / 2}" width="${tam}" height="${tam}" `)}</svg></body></html>`;
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(html);
  const buf = await page.screenshot({ type: 'jpeg', quality: 92, clip: { x: 0, y: 0, width: w, height: h } });
  return buf;
}

const produtos = alvo === '--todos'
  ? fs.readdirSync(FONTE).filter((f) => f.endsWith('.svg') && !f.endsWith('-favicon.svg')).map((f) => f.replace(/\.svg$/, '')).sort()
  : [alvo];

// Monta a variante a partir do SVG da família. Roda no navegador (DOMParser); precisa ser autocontida.
// tipo: loja | fundo | frente | mono | maskable. s: escala uniforme da composição (glifo + ponto) em torno do centro.
function montar([src, tipo, s]) {
  const ns = 'http://www.w3.org/2000/svg';
  const doc = new DOMParser().parseFromString(src, 'image/svg+xml');
  const kids = [...doc.documentElement.children];
  const defs = kids.find((e) => e.tagName === 'defs');
  // Os rects sem contorno são o fundo (base e, se houver, o escurecido); o de contorno é o fio de luz: só no cheio.
  const fundos = kids.filter((e) => e.tagName === 'rect' && !e.hasAttribute('stroke'));
  const glifo = kids.find((e) => e.tagName === 'g');
  const ponto = kids.find((e) => e.tagName === 'circle');
  const el = (nome, attrs = {}) => {
    const e = doc.createElementNS(ns, nome);
    for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
    return e;
  };
  const out = el('svg', { xmlns: ns, viewBox: '0 0 100 100' });
  const quadrado = (r) => { const c = r.cloneNode(true); c.removeAttribute('rx'); return c; };
  const escalar = (nos) => {
    const g = el('g', { transform: `translate(50 50) scale(${s}) translate(-50 -50)` });
    nos.forEach((n) => g.appendChild(n));
    return g;
  };
  out.appendChild(defs.cloneNode(true));
  if (['loja', 'fundo', 'maskable'].includes(tipo)) {
    fundos.forEach((r) => out.appendChild(quadrado(r)));
  }
  if (tipo === 'loja') {
    out.appendChild(glifo.cloneNode(true));
    out.appendChild(ponto.cloneNode(true));
  }
  if (tipo === 'frente' || tipo === 'maskable') out.appendChild(escalar([glifo.cloneNode(true), ponto.cloneNode(true)]));
  if (tipo === 'mono') {
    // Uma cor só: todo traço e preenchimento do glifo vira a forma (o branco e o tom claro nos produtos, as quatro
    // cores na marca-mãe); só o preto vira furo. Sem a sombra. Sai por máscara para o furo ser transparente de verdade;
    // a <mask> do próprio SVG (o cruzamento do Personal) segue nos defs.
    const g = glifo.cloneNode(true);
    g.removeAttribute('filter');
    const forma = (v) => !['#000', '#000000', 'black'].includes(v.toLowerCase());
    for (const n of [g, ...g.querySelectorAll('*')]) {
      for (const a of ['fill', 'stroke']) {
        const v = n.getAttribute(a);
        if (v && v !== 'none') n.setAttribute(a, forma(v) ? '#fff' : '#000');
      }
    }
    const p = ponto.cloneNode(true);
    p.setAttribute('fill', '#fff');
    const mask = el('mask', { id: 'mono', maskUnits: 'userSpaceOnUse', x: 0, y: 0, width: 100, height: 100 });
    mask.appendChild(escalar([g, p]));
    const d = el('defs');
    d.appendChild(mask);
    out.appendChild(d);
    out.appendChild(el('rect', { width: 100, height: 100, fill: '#fff', mask: 'url(#mono)' }));
  }
  return new XMLSerializer().serializeToString(out);
}

// Maior distância do centro até um pixel da composição (sem a sombra), em unidades do SVG.
async function medir(svg) {
  const img = new Image();
  img.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
  await img.decode();
  const N = 1000;
  const c = document.createElement('canvas');
  c.width = N; c.height = N;
  const ctx = c.getContext('2d');
  ctx.drawImage(img, 0, 0, N, N);
  const d = ctx.getImageData(0, 0, N, N).data;
  let max = 0;
  for (let y = 0; y < N; y++) {
    for (let x = 0; x < N; x++) {
      if (d[(y * N + x) * 4 + 3] > 8) {
        const dx = x + 0.5 - N / 2; const dy = y + 0.5 - N / 2;
        max = Math.max(max, dx * dx + dy * dy);
      }
    }
  }
  return Math.sqrt(max) / (N / 100);
}

// Cores do degradê de base (o gradiente do 1º rect) e a cor sólida (o meio dele, em sRGB).
function cores(src, produto) {
  const id = src.match(/<rect width="100" height="100" rx="23" fill="url\(#([^)]+)\)"/)[1];
  const grad = src.match(new RegExp(`<linearGradient id="${id}"[^>]*>(.*?)</linearGradient>`))[1];
  const stops = [...grad.matchAll(/stop-color="(#[0-9A-Fa-f]{6})"/g)].map((m) => m[1].toUpperCase());
  const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
  const [a, b] = stops.map(rgb);
  const meio = `#${a.map((v, i) => Math.round((v + b[i]) / 2).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
  const claro = src.match(/<circle cx="82" cy="18" r="3\.2" fill="(#[0-9A-Fa-f]{6})"/)[1].toUpperCase();
  return { cor: MARCA_MAE[produto]?.cor || meio, degrade: stops, tom_claro: claro };
}

const CRC = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (b) => { let c = 0xffffffff; for (const x of b) c = CRC[(c ^ x) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (tipo, dados) => {
  const len = Buffer.alloc(4); len.writeUInt32BE(dados.length);
  const corpo = Buffer.concat([Buffer.from(tipo, 'ascii'), dados]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(corpo));
  return Buffer.concat([len, corpo, crc]);
};
// PNG 8 bits por canal, RGBA (tipo de cor 6): o "PNG 32 bits" da Play.
function pngRgba(w, h, px) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) {
    raw[y * (w * 4 + 1)] = 0;
    for (let i = 0; i < w * 4; i++) raw[y * (w * 4 + 1) + 1 + i] = px[y * w * 4 + i];
  }
  const sig = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  return Buffer.concat([sig, chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

// .ico com PNG dentro (Vista+; todo navegador lê).
function ico(pngs) {
  const cab = Buffer.alloc(6 + 16 * pngs.length);
  cab.writeUInt16LE(0, 0); cab.writeUInt16LE(1, 2); cab.writeUInt16LE(pngs.length, 4);
  let off = cab.length;
  pngs.forEach(({ size, buf }, i) => {
    const o = 6 + 16 * i;
    cab.writeUInt8(size >= 256 ? 0 : size, o); cab.writeUInt8(size >= 256 ? 0 : size, o + 1);
    cab.writeUInt8(0, o + 2); cab.writeUInt8(0, o + 3);
    cab.writeUInt16LE(1, o + 4); cab.writeUInt16LE(32, o + 6);
    cab.writeUInt32LE(buf.length, o + 8); cab.writeUInt32LE(off, o + 12);
    off += buf.length;
  });
  return Buffer.concat([cab, ...pngs.map((p) => p.buf)]);
}

const browser = await chromium.launch();
const page = await browser.newPage({ deviceScaleFactor: 1 });

// Sempre RGBA (PNG 32 bits, o que a Play pede). "opaco" confere que nenhum pixel ficou transparente (loja, fundo do
// adaptativo, apple-touch e maskable cobrem o quadrado inteiro).
async function png(svg, size, opaco = false) {
  await page.setViewportSize({ width: size, height: size });
  const html = '<!doctype html><html><head><style>html,body{margin:0;background:transparent}svg{display:block}</style></head>'
    + `<body>${svg.replace('<svg ', `<svg width="${size}" height="${size}" `)}</body></html>`;
  await page.setContent(html);
  const buf = await page.screenshot({ type: 'png', omitBackground: true, clip: { x: 0, y: 0, width: size, height: size } });
  if (!opaco) return buf;
  // O codificador do Chromium tira o canal alfa da imagem toda opaca: relê os pixels e grava em RGBA.
  const { w, h, px } = await page.evaluate(async (url) => {
    const img = new Image(); img.src = url; await img.decode();
    const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
    const ctx = c.getContext('2d'); ctx.drawImage(img, 0, 0);
    return { w: c.width, h: c.height, px: Array.from(ctx.getImageData(0, 0, c.width, c.height).data) };
  }, `data:image/png;base64,${buf.toString('base64')}`);
  for (let i = 3; i < px.length; i += 4) {
    if (px[i] < 255) throw new Error(`variante opaca com pixel transparente (alfa ${px[i]}, ${size}px)`);
  }
  return pngRgba(w, h, px);
}

const dataUrl = (buf) => `data:image/png;base64,${buf.toString('base64')}`;

async function previa(produto, arq, c) {
  const masc = {
    redonda: 'border-radius:50%',
    quadrada: 'border-radius:18%',
    gota: 'border-radius:50% 50% 18% 50%',
  };
  // A máscara do lançador recorta a janela de 72 de 108 do adaptativo: a camada de 108 sai maior e centrada.
  const camada = (src) => `<img src="${src}" style="position:absolute;left:-30px;top:-30px;width:180px;height:180px">`;
  const colorido = Object.entries(masc).map(([n, m]) => `<figure><div class="m" style="${m}">${camada(dataUrl(arq.bg))}${camada(dataUrl(arq.fg))}</div><figcaption>${n}</figcaption></figure>`).join('');
  const tema = Object.entries(masc).map(([n, m]) => `<figure><div class="m" style="${m};background:#D6E3FF"><div style="position:absolute;left:-30px;top:-30px;width:180px;height:180px;background:#1B2C4F;-webkit-mask:url(${dataUrl(arq.mono)}) center/100% no-repeat"></div></div><figcaption>${n}</figcaption></figure>`).join('');
  const html = `<!doctype html><html><head><meta charset="utf-8"><style>
    body{margin:0;padding:28px 32px;background:#1c1c1e;color:#eee;font:14px system-ui,sans-serif;width:1080px}
    h1{font-size:20px;margin:0 0 4px} p{margin:0 0 18px;color:#aaa} h2{font-size:15px;margin:22px 0 10px;color:#ccc}
    .l{display:flex;gap:26px;align-items:flex-end} figure{margin:0;text-align:center} figcaption{margin-top:8px;color:#aaa;font-size:12px}
    .m{position:relative;width:120px;height:120px;overflow:hidden}
    .seg{position:relative;width:216px;height:216px}
    .seg img{position:absolute;inset:0;width:216px;height:216px}
    .seg .c{position:absolute;left:42px;top:42px;width:132px;height:132px;border:1.5px dashed #fff;border-radius:50%;box-sizing:border-box}
    .seg .q{position:absolute;left:36px;top:36px;width:144px;height:144px;border:1px solid rgba(255,255,255,.45);box-sizing:border-box}
    .claro{background:#f2f2f2;padding:12px;border-radius:12px}
  </style></head><body>
  <h1>${produto}</h1><p>cor ${c.cor} · degradê ${c.degrade.join(' → ')} · tom claro ${c.tom_claro} · composição a ${arq.escala.toFixed(3)} no adaptativo, ${arq.escalaMask.toFixed(3)} no maskable</p>
  <h2>Ícone cheio, loja (512, a Play põe a máscara) e as camadas do adaptativo (108 com o círculo seguro de 66 e a janela de 72)</h2>
  <div class="l">
    <figure><img src="${dataUrl(arq.cheio)}" width="150"><figcaption>cheio 1024</figcaption></figure>
    <figure><img src="${dataUrl(arq.loja)}" width="150"><figcaption>loja 512</figcaption></figure>
    <figure><div class="seg"><img src="${dataUrl(arq.bg)}"><img src="${dataUrl(arq.fg)}"><div class="q"></div><div class="c"></div></div><figcaption>frente sobre o fundo</figcaption></figure>
    <figure><div class="seg claro" style="padding:0"><img src="${dataUrl(arq.mono)}" style="filter:invert(1)"><div class="q" style="border-color:rgba(0,0,0,.4)"></div><div class="c" style="border-color:#000"></div></div><figcaption>monocromático (em preto aqui)</figcaption></figure>
  </div>
  <h2>Colorido nas máscaras do lançador</h2><div class="l">${colorido}</div>
  <h2>Ícones temáticos (camada monocromática tingida pelo sistema)</h2><div class="l">${tema}</div>${arq.favicon ? `
  <h2>Favicon (blocos cheios, para 16 a 48 px) e avatar de perfil (o site corta redondo)</h2><div class="l">
    ${[16, 32, 48].map((t) => `<figure><img src="${dataUrl(arq.favicon[t])}" width="${t}" height="${t}"><figcaption>${t}</figcaption></figure>`).join('')}
    <figure><div class="claro" style="display:flex;gap:8px;align-items:center">${[16, 32].map((t) => `<img src="${dataUrl(arq.favicon[t])}" width="${t}" height="${t}">`).join('')}</div><figcaption>sobre claro</figcaption></figure>
  </div>` : ''}${arq.perfil ? `<div class="l" style="margin-top:18px">
    <figure><img src="${dataUrl(arq.perfil)}" width="150" style="border-radius:50%"><figcaption>avatar redondo (perfil/avatar-800.png, composição a ${arq.escalaPerfil.toFixed(3)})</figcaption></figure>
    <figure><img src="${dataUrl(arq.perfil)}" width="150" style="border-radius:18%"><figcaption>avatar quadrado</figcaption></figure>
  </div>` : ''}
  </body></html>`;
  await page.setViewportSize({ width: 1144, height: 400 });
  await page.setContent(html);
  return page.screenshot({ type: 'png', fullPage: true });
}

for (const produto of produtos) {
  const arquivoSvg = path.join(FONTE, `${produto}.svg`);
  if (!fs.existsSync(arquivoSvg)) throw new Error(`sem SVG: ${produto}`);
  const src = fs.readFileSync(arquivoSvg, 'utf8');
  const dir = alvo === '--todos' ? path.join(saida, produto) : saida;
  for (const sub of ['android', 'play', 'web']) fs.mkdirSync(path.join(dir, sub), { recursive: true });
  const v = (tipo, s = 1) => page.evaluate(montar, [src, tipo, s]);

  const raio = await page.evaluate(medir, await v('mono', 1));
  const escala = Math.min(1, (SEGURO_ADAPTATIVO * FOLGA) / raio);
  const escalaMask = Math.min(1, (SEGURO_MASKABLE * FOLGA) / raio);

  const escalaPerfil = Math.min(1, (SEGURO_PERFIL * FOLGA) / raio);
  const arq = { escala, escalaMask, escalaPerfil };
  const arquivoFavicon = path.join(FONTE, `${produto}-favicon.svg`);
  const favicon = fs.existsSync(arquivoFavicon) ? fs.readFileSync(arquivoFavicon, 'utf8') : src;
  arq.cheio = await png(src, 1024);
  arq.fg = await png(await v('frente', escala), 432);
  arq.bg = await png(await v('fundo'), 432, true);
  arq.mono = await png(await v('mono', escala), 432);
  // Splash: a mesma frente, no 1152 que o ícone do splash do Android 12 pede (288 dp; a de 432 sairia borrada).
  arq.splash = await png(await v('frente', escala), 1152);
  arq.loja = await png(await v('loja'), 512, true);
  const escreve = (rel, buf) => fs.writeFileSync(path.join(dir, rel), buf);
  escreve('android/icon.png', arq.cheio);
  escreve('android/icon_fg.png', arq.fg);
  escreve('android/icon_bg.png', arq.bg);
  escreve('android/icon_mono.png', arq.mono);
  escreve('android/splash.png', arq.splash);
  escreve('play/icon-512.png', arq.loja);
  escreve('web/favicon.svg', favicon);
  const icoPngs = [];
  for (const size of [16, 32, 48]) icoPngs.push({ size, buf: await png(favicon, size) }); // uma página: um de cada vez
  escreve('web/favicon.ico', ico(icoPngs));
  if (favicon !== src) arq.favicon = Object.fromEntries(icoPngs.map(({ size, buf }) => [size, buf]));
  const perfil = MARCA_MAE[produto]?.perfil || [];
  if (perfil.length) fs.mkdirSync(path.join(dir, 'perfil'), { recursive: true });
  for (const size of perfil) {
    // Quadrado cheio (sem canto e sem fio, como o da loja), opaco, com a composição no círculo inscrito.
    const buf = await png(await v('maskable', escalaPerfil), size, true);
    escreve(`perfil/avatar-${size}.png`, buf);
    arq.perfil = buf;
  }
  if (MARCA_MAE[produto]?.cabecalho) {
    const [w, h] = MARCA_MAE[produto].cabecalho;
    escreve(`perfil/play-cabecalho-${w}x${h}.jpg`, await cabecalho(src, [w, h]));
  }
  escreve('web/apple-touch-icon.png', await png(await v('loja'), 180, true));
  for (const size of [192, 512]) {
    escreve(`web/icon-${size}.png`, await png(src, size));
    escreve(`web/icon-maskable-${size}.png`, await png(await v('maskable', escalaMask), size, true));
  }
  const c = cores(src, produto);
  escreve('cores.json', `${JSON.stringify({ produto, ...c, escala_adaptativo: +escala.toFixed(4), escala_maskable: +escalaMask.toFixed(4) }, null, 2)}\n`);
  escreve('previa.png', await previa(produto, arq, c));
  console.log(`${produto}: cor ${c.cor} (degradê ${c.degrade.join(' → ')}, tom claro ${c.tom_claro}) · ${dir}`);
}
await browser.close();
