#!/usr/bin/env node
// Scarica un video pubblico da una pagina web (reel di Instagram, TikTok,
// post con video) e lo trasforma in fogli di fotogrammi da guardare.
// Apre il link in un browser vero, come un visitatore qualsiasi senza account,
// e salva i file video che la pagina stessa fa partire. Non aggira nessun
// login: se la pagina non mostra il video a chi non è entrato, lo script lo dice.
//
// Uso:   node tools/video_frames.js <link> <cartella di uscita> [fotogrammi al secondo]
// Serve: playwright (con il suo Chromium) e ffmpeg.
// Esce:  <cartella>/video.mp4, caption.txt, sheet_01.jpg, sheet_02.jpg, ...

const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const [link, outDir, fpsArg] = process.argv.slice(2);
if (!link || !outDir) {
  console.error('Uso: node tools/video_frames.js <link> <cartella di uscita> [fotogrammi al secondo]');
  process.exit(2);
}
const fps = fpsArg || '1';
const USER_AGENT = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

function probe(file) {
  try {
    const out = execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'stream=codec_type,height', '-of', 'csv=p=0', file]).toString();
    const video = out.split('\n').find((line) => line.startsWith('video'));
    return video ? parseInt(video.split(',')[1], 10) || 1 : 0;
  } catch (error) {
    return 0;
  }
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  const browser = await chromium.launch();
  const context = await browser.newContext({ viewport: { width: 430, height: 900 }, userAgent: USER_AGENT });
  const page = await context.newPage();
  const found = new Set();
  page.on('response', (response) => {
    const url = response.url();
    const type = response.headers()['content-type'] || '';
    if (url.includes('.mp4') || type.startsWith('video/')) {
      // Le pagine chiedono il video a pezzi: senza i due numeri arriva intero.
      found.add(url.replace(/&bytestart=\d+&byteend=\d+/, ''));
    }
  });
  await page.goto(link, { waitUntil: 'domcontentloaded', timeout: 60000 });
  await page.waitForTimeout(8000);
  const caption = await page.evaluate(() => {
    const pick = (selector) => (document.querySelector(selector) || {}).content || '';
    return [pick('meta[property="og:title"]'), pick('meta[name="description"]'), pick('meta[property="og:url"]')].join('\n');
  });
  fs.writeFileSync(path.join(outDir, 'caption.txt'), caption + '\n');

  let best = '';
  let bestHeight = 0;
  let index = 0;
  for (const url of found) {
    const file = path.join(outDir, `part${index++}.mp4`);
    try {
      const response = await context.request.get(url);
      fs.writeFileSync(file, await response.body());
    } catch (error) {
      continue;
    }
    const height = probe(file);
    // La versione a 720 righe basta per guardare i fotogrammi.
    const score = height > 0 ? -Math.abs(height - 1280) : -Infinity;
    if (height > 0 && (best === '' || score > -Math.abs(bestHeight - 1280))) {
      best = file;
      bestHeight = height;
    }
  }
  await browser.close();

  if (best === '') {
    console.error('Nessun video trovato: la pagina non lo mostra a chi non ha fatto il login, oppure il link non è un video.');
    console.error('Didascalia letta:\n' + caption);
    process.exit(1);
  }
  const video = path.join(outDir, 'video.mp4');
  fs.copyFileSync(best, video);
  for (const file of fs.readdirSync(outDir)) {
    if (/^part\d+\.mp4$/.test(file)) fs.unlinkSync(path.join(outDir, file));
  }
  execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', video, '-vf', `fps=${fps},scale=300:-2,tile=7x3`, path.join(outDir, 'sheet_%02d.jpg')]);
  const sheets = fs.readdirSync(outDir).filter((file) => file.startsWith('sheet_')).sort();
  console.log('Video: ' + video);
  console.log('Didascalia: ' + path.join(outDir, 'caption.txt'));
  console.log('Fogli di fotogrammi: ' + sheets.map((file) => path.join(outDir, file)).join(', '));
})();
