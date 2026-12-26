# Genera la "Tabella delle mosse": una pagina con le 90 mosse, cosa fanno nella partita e nel duello,
# e il filmato delle due versioni.
# 1. i dati:     tools/godot.sh --headless --path . res://scenes/tests/move_showcase.tscn -- --data=<lavoro>/moves.json
# 2. i filmati:  xvfb-run -a -s "-screen 0 480x270x24" tools/godot.sh --path . --resolution 480x270 --fixed-fps 24 \
#                  res://scenes/tests/move_showcase.tscn -- --out=<lavoro>/clips --mode=horde     (e poi --mode=duel;
#                  --part=0/4 ... 3/4 per farne quattro parti insieme)
# 3. la pagina:  python3 tools/wiki_mosse.py <lavoro> <cartella di uscita>
# I testi vengono da docs/MOSSE.md (partita) e docs/MOSSE_DUELLO.md (duello), i numeri dai file di data/.
# La pagina si pubblica come artifact: https://claude.ai/artifact/CFnbuMfK92dX8Q7BwM5MEm
import glob, json, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
if len(sys.argv) != 3:
    sys.exit('Uso: python3 tools/wiki_mosse.py <cartella di lavoro> <cartella di uscita>')
WORK, OUT = sys.argv[1], sys.argv[2]
ROLES = ['Prepara', 'Spinge', 'Chiude']
WEIGHTS = ['leggera', 'media', 'pesante']

# Le firme non hanno una riga in MOSSE.md: qui in breve, dalle schede di MOSTRI.md.
SIGNATURES = {
    'Riposte': 'Senza mira: scatta vicino al domatore, colpisce tutto attorno e lascia la zona in fiamme. Accende l\'ardore',
    'Flèche': 'Si mira un punto: ci piomba sopra con un salto, colpisce in area e lascia fiamme a terra. Consuma tutto l\'ardore: più era acceso, più il colpo è enorme',
    'Transfix': 'L\'occhio si spalanca e stordisce i nemici in un cono. Più è cresciuta, più è forte',
    'Maelstrom': 'Risucchia i nemici verso un punto per qualche secondo. Più forte allo stadio 3',
    'Fault Line': 'Gli artigli aprono una crepa lungo una linea, che colpisce tutti quelli sopra. Dallo stadio 2 è più forte con la carica presa sottoterra',
    'Undermine': 'Si mira un punto: scava fin lì e riemerge sotto i nemici con un colpo forte ad area. Spende tutta la carica',
    'Unfurl': 'La felce si srotola attorno e strappa tutti i rovi vicini: colpisce e spinge via, più forte se i rovi erano cresciuti',
    'Frond Fan': 'Lancia un cono di foglie: ognuna spinge il primo nemico e trapassa gli altri. Dove passa fa crescere i rovi',
    'Wing Frenzy': 'Senza mira: porta il battito al massimo',
    'Heartpiercer': 'Un colpo d\'ago su un solo nemico, con danno enorme, doppio sugli élite. Spende tutto il battito: più ce n\'era, più fa male',
    'Blow a Fuse': 'Svuota la batteria in un colpo solo: più è carica, più fa danno e più è grande l\'area',
    'Stormcatcher': 'Per qualche secondo attira i fulmini su di sé: colpiscono i nemici attorno e ricaricano la batteria',
    'Bear Trap': 'Lancia una tagliola: il primo che la calpesta resta inchiodato, con l\'armatura rotta e all\'amo. Al massimo 3 a terra',
    'Clamp Down': 'Un morso enorme davanti a sé, con danno enorme sui nemici all\'amo',
    'Third Eye': 'L\'occhio si spalanca e i nemici nel cono scappano terrorizzati. Non fa danno. Fa salire la fame',
    'Ravage': 'Squarcia il terreno davanti a sé e lascia il corrotto. Sazia la fame: più ne aveva, più danno fa',
}


def cells(line):
    return [c.strip() for c in line.strip().strip('|').split('|')]


def clean(text):
    text = re.sub(r'\s*\([^()]*(?:Davide|202\d)[^()]*\)', '', text)
    text = text.replace(' (**stordito**, è una mossa di controllo)', ', **storditi**' if 'tutti' in text else ', **stordito**')
    text = text.replace(' (con due elementi, quello della parte)', '')
    text = re.sub(r'(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)', r'\1', text)
    return text.replace('`', '').strip()


def horde_texts():
    found = {}
    for line in open(f'{REPO}/docs/MOSSE.md', encoding='utf-8'):
        c = cells(line) if line.startswith('|') else []
        if len(c) >= 6 and re.fullmatch(r'\*\*.+\*\*', c[1]):
            found[c[1].strip('*')] = {'italian': clean(c[2]), 'text': clean(c[4])}
    return found


def duel_texts():
    found, titles = {}, {}
    title = ''
    for line in open(f'{REPO}/docs/MOSSE_DUELLO.md', encoding='utf-8'):
        if line.startswith('### '):
            title = line[4:].strip()
        c = cells(line) if line.startswith('|') else []
        if len(c) == 4 and c[1] in 'LMP':
            found[re.sub(r'\s*\(.*', '', c[0])] = clean(c[3])
        elif len(c) == 5 and c[2] in 'LMP':
            found[c[1]] = clean(c[4])
        else:
            continue
        titles[title.split(':')[0]] = title.split(':', 1)[1].strip() if ':' in title else ''
    return found, titles


def video(job):
    folder, target = job
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', '24', '-pattern_type', 'glob', '-i', f'{folder}/*.jpg', '-c:v', 'libx264',
                    '-preset', 'slow', '-crf', '25', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', '-threads', '1', target], check=True)


moves = json.load(open(f'{WORK}/moves.json', encoding='utf-8'))
horde, (duel, titles) = horde_texts(), duel_texts()
missing = []
for move in moves:
    name = move['name']
    group = move['key'].split('/')[0]
    move['group'] = {'body': 'Corpo', 'signatures': 'Firme'}.get(group, move['element'])
    own = horde.get(name, {})
    move['italian'] = own.get('italian', '')
    move['text'] = SIGNATURES.get(name) or own.get('text', '')
    move['duel']['line'] = move['duel'].pop('text')
    move['duel']['text'] = duel.get(name, '')
    move['duel']['role'] = ROLES[move['duel']['role']]
    move['duel']['weight'] = WEIGHTS[move['duel']['weight']]
    move['clip'] = move.pop('key').replace('/', '_')
    if not move['text'] or not move['duel']['text']:
        missing.append(name)
    # Il danno scritto nel documento deve essere quello dei dati.
    said = re.search(r'[Dd]anno (\d+)', move['duel']['text'])
    if said and float(said.group(1)) != move['duel']['damage']:
        missing.append(f"{name}: danno {said.group(1)} nel documento, {move['duel']['damage']} nei dati")
if missing:
    sys.exit('Non torna: ' + ', '.join(missing))

os.makedirs(f'{OUT}/clips', exist_ok=True)
os.makedirs(f'{OUT}/sprites', exist_ok=True)
jobs = []
for move in moves:
    for mode in ('horde', 'duel'):
        folder = f"{WORK}/clips/{mode}/{move['clip']}"
        if not glob.glob(f'{folder}/*.jpg'):
            sys.exit(f'Manca il filmato {folder}')
        jobs.append((folder, f"{OUT}/clips/{move['clip']}_{mode}.mp4"))
with ThreadPoolExecutor(4) as pool:
    list(pool.map(video, jobs))
for name in sorted({row['file'] for move in moves for row in move['learners']}):
    Image.open(f'{REPO}/art/sprites/{name}_3.png').convert('RGBA').resize((96, 96), Image.LANCZOS).save(f'{OUT}/sprites/{name}.png', optimize=True)
with open(f'{OUT}/moves.json', 'w', encoding='utf-8') as file:
    file.write('[\n' + ',\n'.join(json.dumps(m, ensure_ascii=False) for m in moves) + '\n]\n')
page = open(f'{HERE}/wiki_mosse_template.html', encoding='utf-8').read()
open(f'{OUT}/index.html', 'w', encoding='utf-8').write(page.replace('{{TITLES}}', json.dumps(titles, ensure_ascii=False)))
print(len(moves), 'mosse,', len(jobs), 'filmati,', sum(os.path.getsize(t) for _, t in jobs) // 1024 // 1024, 'MB')
