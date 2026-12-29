# Genera il "Registro del domatore": un'app web stile apparecchio portatile in pixel art,
# per sfogliare le linee di mostri come un bestiario da tasca: le 40 con gli sprite e, in fondo, le bozze
# di art/concept/bozze/ (ritagliate dallo sfondo con tools/sprite_pipeline.py; schede dal README della cartella).
# Legge gli stessi dati della wiki (tools/wiki_mostri.py: docs/MOSTRI.md e docs/LINEE_EVOLUTIVE.md)
# e la tabella di debolezze, resistenze e reazioni da docs/DESIGN.md.
# Per le linee che sono già nel gioco (data/monsters/) prende i dati veri dai file .tres,
# facendoli leggere a Godot con tools/dex_export.gd (nomi, statistiche, passive, mosse coi numeri,
# frasi del duello); --no-game salta questo passo e usa solo i documenti.
# Con --idle-project <checkout> registra anche i movimenti dei mostri con lo scheletro (tools/dex_idle/,
# lanciato in un checkout con gli scheletri, anche questo stesso: --idle-project .), quello da fermo e l'attacco, e li mette nella
# scheda come animazioni (l'attacco parte cliccando il mostro); --idle-frames <cartella> riusa
# fotogrammi già registrati (<cartella>/stand/<scheletro>/ e <cartella>/hit/<scheletro>/).
# Lo sfondo è la radura del duello: la fotografa Godot (scenes/tests/test_duel_scenery.tscn, con
# xvfb-run); --backdrop <png> usa una foto già fatta.
# Uso: python3 tools/dex_mostri.py <cartella di uscita> [--no-game] [--idle-project <checkout> | --idle-frames <cartella>] [--backdrop <png>]
# Scrive <cartella>/index.html (da tools/dex_mostri_template.html), lines.json, types.json, sprites/,
# idle/, attack/ e lo sfondo (backdrop.jpg, stage.jpg).
# La pagina è l'artifact https://claude.ai/artifact/Hwch7rQggfccAJByvctih2 (si ripubblicano tutti i file della cartella).
import json, os, re, shutil, subprocess, sys, tempfile
from PIL import Image

sys.argv, ARGS = sys.argv[:1], sys.argv[1:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wiki_mostri as w  # noqa: E402

if not ARGS:
    sys.exit('Uso: python3 tools/dex_mostri.py <cartella di uscita> [--no-game]')
OUT = ARGS[0]
USE_GAME = '--no-game' not in ARGS


def arg_after(flag):
    return ARGS[ARGS.index(flag) + 1] if flag in ARGS and ARGS.index(flag) + 1 < len(ARGS) else ''


IDLE_PROJECT = arg_after('--idle-project')
IDLE_FRAMES = arg_after('--idle-frames')
BACKDROP = arg_after('--backdrop')
IDLE_PIXELS = 250
REPO = w.REPO
ORDER = ['Fuoco', 'Acqua', 'Terra', 'Natura', 'Aria', 'Fulmine', 'Metallo', 'Corruzione']
FILES = {'Fuoco': 'fire', 'Acqua': 'water', 'Terra': 'earth', 'Natura': 'nature', 'Aria': 'air',
         'Fulmine': 'lightning', 'Metallo': 'metal', 'Corruzione': 'corruption'}


def txt(t):
    """Testo semplice: via asterischi e apici del markdown."""
    return re.sub(r'\s+', ' ', re.sub(r'[*`]', '', t)).strip()


def learn(t):
    keys = [("Gruppo d'inizio", r"\*\*Gruppo d'inizio\*\*"), ('A livello', r'\*\*A livello:\*\*'),
            ('Da obiettivo', r'\*\*Da obiettivo:\*\*'), ('Fuori', r'\*\*Fuori:\*\*')]
    pos = [(k, re.search(p, t)) for k, p in keys]
    if not t or not all(m for _, m in pos):
        return [{'title': '', 'items': [txt(t)]}] if t else []
    out = []
    for j, (k, m) in enumerate(pos):
        end = pos[j + 1][1].start() if j + 1 < len(pos) else len(t)
        seg = t[m.end():end].strip()
        if k == "Gruppo d'inizio":
            seg = re.sub(r'^\([^)]*\):\s*', '', seg)
        parts = re.split(r' · |(?<=\)), (?=[*`]*[A-Z])', seg)
        out.append({'title': k, 'items': [txt(x).rstrip('.') for x in parts if txt(x)]})
    return out


LEV = open(f'{REPO}/docs/LINEE_EVOLUTIVE.md', encoding='utf-8').read()
BOZZE = f'{REPO}/art/concept/bozze'
BOZZE_README = open(f'{BOZZE}/README.md', encoding='utf-8').read()
# Le bozze: sigla, elemento, nome, prefisso dei file, dove sta la scheda (titolo da cercare).
DRAFTS = [('40B', 'Natura', 'Cactus proliferante', 'cactus', 'Alternativa in bozza — Cactus proliferante'),
          ('41', 'Aria', 'Calamaro volante', 'calamaro', '41. Aria — Calamaro volante'),
          ('42', 'Fulmine', 'Rana pescatrice', 'rana_pescatrice', '42. Fulmine — Rana pescatrice'),
          ('43A', 'Metallo', 'Chitone di magnetite', 'chitone', '43A. Chitone di magnetite'),
          ('43B', 'Metallo', 'Vespa iridescente', 'vespa', '43B. Vespa iridescente'),
          ('44', 'Corruzione', 'Planaria', 'planaria', '44. Corruzione — Planaria'),
          ('45B', 'Fuoco', 'Fregata dal cuore ardente', 'fregata', '45B. Fuoco — Fregata dal cuore ardente'),
          ('46A', 'Acqua', 'Ragno palombaro', 'ragno', '46A. Acqua — Ragno palombaro'),
          ('46B', 'Acqua', 'Megattera delle maree', 'megattera', '46B. Acqua — Megattera delle maree'),
          ('47A', 'Terra', 'Granchio scultore', 'granchio', '47A. Terra — Granchio scultore'),
          ('47C', 'Terra', 'Ratto canguro', 'ratto_canguro', '47C. Terra — Ratto canguro'),
          ('48A', 'Aria', 'Serpente delle correnti', 'serpente', '48A. Aria — Serpente delle correnti'),
          ('49A', 'Fulmine', 'Geco elettrostatico', 'geco', '49A. Fulmine — Geco elettrostatico'),
          ('50A', 'Corruzione', 'Stella canestro', 'stella_canestro', '50A. Corruzione — Stella canestro')]


RESTYLED = f'{BOZZE}/restyling'
RESTYLE = {('talpa_geode', 3): '03_drusore.png', ('tartaruga_cyborg', 3): '07_fortezzuga.png',
           ('coniglio', 3): '13_coniglio.png', ('lombrico', 3): '15_lombrico.png',
           ('cavalluccio', 3): '21_cavalluccio.webp', ('cuculo', 2): '29_cuculo_2.webp',
           ('cuculo', 3): '29_cuculo_3.png', ('martin', 3): '30_martin_pescatore.png',
           ('gipeto', 3): '35_gipeto.webp'}


def section_of(title):
    """Il testo sotto un titolo, nel README delle bozze o in LINEE_EVOLUTIVE.md."""
    for doc in (BOZZE_README, LEV):
        m = re.search(r'^#{2,3} ' + re.escape(title) + r'.*$', doc, re.M)
        if m:
            return re.split(r'\n#{2,3} |\n---\n', doc[m.end():], maxsplit=1)[0]
    return ''


def idea_of(body):
    """L'idea della bozza: le frasi dei paragrafi di testo, senza le note di lavoro (immagini, ritocchi, scelte)."""
    notes = ('immagin', 'ritocc', 'variante', 'versione', 'bozza', 'davide', 'in chat', 'proposta per', 'proposte',
             'nessuno sprite', 'nessun inserimento', 'da valutare', 'da decidere', 'da controllare', 'da provare',
             'scelta resta', 'natura pura', 'prima di un', 'corrett')
    out = []
    for p in body.split('\n\n'):
        p = p.strip()
        if not p or p.startswith(('|', '!', '[', '#', '**')):
            continue
        p = txt(re.sub(r'\[([^]]+)\]\([^)]+\)', r'\1', p))
        out += [x for x in re.split(r'(?<=\.) ', p) if x and not any(n in x.lower() for n in notes)]
    return ' '.join(out[:3])


def zone_in(body):
    m = re.search(r'(?:Zona[^*\n]*\*\*|[Pp]roposta per (?:il |l\')?|sul |nel )(Campo|Attorno|Perimetro)', body)
    m = m or re.search(r'\((Campo|Attorno|Perimetro)\)', body)
    return m.group(1) if m else ''


lines = []
for L in w.lines:
    rec = {'n': L['n'], 'name': L['name'], 'els': L['els'], 'sprite': L['pre'], 'stub': L['stub'],
           'draft': L['draft'], 'zone': L.get('zone', ''), 'names': L['names']}
    if L['stub']:
        rec['idea'] = txt(L.get('idea', ''))
        body = LEV.split(f"\n## {L['n']}. ", 1)[1].split('\n## ', 1)[0] if f"\n## {L['n']}. " in LEV else ''
        rec['zone'] = rec['zone'] or zone_in(body)
    else:
        zone, role = w.roles.get(L['name'].split(' (')[0], ('', ''))
        if not zone:
            for k, v in w.roles.items():
                if k.split()[0].lower() in L['name'].lower():
                    zone, role = v
        rec['zone'] = rec['zone'] or zone
        rec['role'] = txt(role)
        rec['stats'] = w.stats(L)
        rec['growth'] = w.growth(L)
        rec['mech'] = w.first_bold(w.row(L, 'Meccanica'))
        rec['aspect'] = txt(w.aspect(L['asp']))
        rec['signatures'] = [{'title': txt(a), 'text': txt(b)} for a, b in L['rows'] if a.startswith('Firma')]
        pas = {'1': [], '2': [], '3': []}
        for a, b in L['rows']:
            m = re.match(r'Passiva(?: stadio (\d))?', a)
            if m:
                pas[m.group(1) or '1'].append(txt(b))
        rec['passives'] = pas
        rec['moves'] = learn(w.row(L, 'Mosse che può imparare'))
        rec['facts'] = [{'label': txt(a), 'text': txt(b)} for a, b in L['rows']
                        if a.startswith(('Ruolo e zona', 'Movimento', 'Attacco base', 'Meccanica', 'Stato', 'Evoluzione'))]
    lines.append(rec)

# --- le bozze: solo disegno e idea ---
for k, (no, el, name, pre, title) in enumerate(DRAFTS):
    body = section_of(title)
    lines.append({'n': len(w.lines) + 1 + k, 'no': no, 'name': name, 'els': [el], 'sprite': pre, 'stub': True,
                  'draft': True, 'zone': zone_in(body), 'names': ['', '', ''], 'idea': idea_of(body), 'sketch': True})

# --- tipi: debolezze, resistenze e reazioni dal design ---
design = open(f'{REPO}/docs/DESIGN.md', encoding='utf-8').read()
weak, resist = {}, {}
for m in re.finditer(r'^\| (\w+) \| ([^|]+) \| [^|]+ \| ([^|]+) \|$', design, re.M):
    if m.group(1) in ORDER:
        weak[m.group(1)] = [x.strip() for x in m.group(2).split(',') if x.strip() in ORDER]
        resist[m.group(1)] = [x.strip() for x in m.group(3).split(',') if x.strip() in ORDER]
reactions = []
for m in re.finditer(r'^\| (\w+) \+ (\w+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \|(?: ([^|]+) \|)?$', design, re.M):
    a, b = m.group(1), m.group(2)
    if a in ORDER and b in ORDER:
        reactions.append({'a': a, 'b': b, 'times': txt(m.group(3)), 'name': txt(m.group(4)),
                          'effect': txt(m.group(5)), 'price': txt(m.group(6) or '')})
colors = {}
for e, f in FILES.items():
    s = open(f'{REPO}/data/types/{f}.tres', encoding='utf-8').read()
    r, g, b, _ = map(float, re.search(r'color = Color\(([^)]+)\)', s).group(1).split(','))
    colors[e] = '#%02x%02x%02x' % (round(r * 255), round(g * 255), round(b * 255))
assert len(weak) == 8 and len(reactions) == 28, (len(weak), len(reactions))
types = {'order': ORDER, 'colors': colors, 'weak': weak, 'resist': resist, 'reactions': reactions,
         'weakness': 1.5, 'resistance': 0.5}

# --- i dati veri del gioco, letti da Godot ---
game = {}
if USE_GAME:
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.abspath(f'{OUT}/_game.json')
    r = subprocess.run([f'{REPO}/tools/godot.sh', '--headless', '--path', REPO, '--script', 'res://tools/dex_export.gd', '--', tmp],
                       capture_output=True, text=True, timeout=900)
    if not os.path.exists(tmp):
        sys.exit('Godot non ha scritto i dati del gioco:\n' + r.stdout[-2000:] + r.stderr[-2000:])
    game = json.load(open(tmp, encoding='utf-8'))
    os.remove(tmp)
    for L in lines:
        g = game['lines'].get(L['sprite'])
        if g:
            L['game'] = g
            L['names'] = [st['name'] for st in g['stages']]
            L['zone'] = g['zone']
    gt = game['types']
    same = all(set(gt['weak'][e]) == set(weak[e]) and set(gt['resist'][e]) == set(resist[e]) for e in ORDER)
    gk = {frozenset((x['a'], x['b'])): x for x in gt['reactions']}
    for x in reactions:
        g = gk.get(frozenset((x['a'], x['b'])))
        x['game_name'] = g['name'] if g else ''
        x['game_text'] = g['text'] if g else ''
        same = same and g is not None and g['name'] == x['name']
    types['game'] = {'weak': gt['weak'], 'resist': gt['resist'], 'same': same,
                     'weakness': gt['weakness'], 'resistance': gt['resistance']}

os.makedirs(f'{OUT}/sprites', exist_ok=True)
# Le bozze non hanno sprite: si ritagliano dallo sfondo con la pipeline degli sprite, in una cartella a parte.
cut = tempfile.mkdtemp(prefix='dex_bozze_')
os.makedirs(f'{cut}/in')
# I restyling approvati (art/concept/bozze/restyling/) prendono il posto del disegno di quello stadio;
# il nome comincia per rs_ perché la pipeline non ci applichi i ritocchi pensati per il disegno di prima.
for L in lines:
    for k in (1, 2, 3):
        if (L['sprite'], k) in RESTYLE:
            Image.open(f'{RESTYLED}/{RESTYLE[L["sprite"], k]}').convert('RGB').save(f'{cut}/in/rs_{L["sprite"]}_{k}.png')
            L.setdefault('restyled', []).append(k)
for L in lines:
    if L.get('sketch'):
        for k in (1, 2, 3):
            src = next(f for f in os.listdir(BOZZE) if re.fullmatch(re.escape(L['sprite']) + f'_{k}\\.(png|webp)', f))
            Image.open(f'{BOZZE}/{src}').convert('RGB').save(f'{cut}/in/{L["sprite"]}_{k}.png')
if os.listdir(f'{cut}/in'):
    subprocess.run([sys.executable, f'{REPO}/tools/sprite_pipeline.py', f'{cut}/in', f'{cut}/out'], check=True,
                   capture_output=True, text=True)
for L in lines:
    for k in (1, 2, 3):
        folder = f'{cut}/out' if L.get('sketch') or (L['sprite'], k) in RESTYLE else f'{REPO}/art/sprites'
        pre = 'rs_' if (L['sprite'], k) in RESTYLE else ''
        Image.open(f'{folder}/{pre}{L["sprite"]}_{k}.png').convert('RGBA').resize((192, 192), Image.LANCZOS).save(
            f'{OUT}/sprites/{L["sprite"]}_{k}.png', optimize=True)
# --- il movimento "fermo" dei mostri con lo scheletro ---
frames_dir = IDLE_FRAMES
if IDLE_PROJECT:
    here = os.path.dirname(os.path.abspath(__file__))
    frames_dir = tempfile.mkdtemp(prefix='dex_idle_')
    copied = []
    for name in ('dex_idle_film.gd', 'dex_idle_film.tscn'):
        dest = os.path.join(IDLE_PROJECT, 'tools', name)
        shutil.copy(os.path.join(here, 'dex_idle', name), dest)
        copied.append(dest)
    try:
        # Prima l'importazione: coi file nuovi non ancora importati il registratore resta fermo senza dire niente.
        subprocess.run([os.path.join(IDLE_PROJECT, 'tools', 'godot.sh'), '--headless', '--path', IDLE_PROJECT, '--import'],
                       capture_output=True, text=True, timeout=1800)
        subprocess.run(['xvfb-run', '-a', '-s', '-screen 0 800x800x24', os.path.join(IDLE_PROJECT, 'tools', 'godot.sh'),
                        '--path', IDLE_PROJECT, 'res://tools/dex_idle_film.tscn', '--', f'--out={frames_dir}'],
                       capture_output=True, text=True, timeout=3000)
    finally:
        for dest in copied:
            os.remove(dest)
ROLES = {'stand': 'idle', 'hit': 'attack'}
if frames_dir:
    for role, folder in ROLES.items():
        here_dir = os.path.join(frames_dir, role)
        if not os.path.isdir(here_dir):
            continue
        os.makedirs(f'{OUT}/{folder}', exist_ok=True)
        for rig in sorted(d for d in os.listdir(here_dir) if os.path.isdir(os.path.join(here_dir, d))):
            base, stage = rig.rsplit('_', 1)
            if (base, int(stage)) in RESTYLE:
                continue  # lo scheletro è ancora quello del disegno di prima: si vede il disegno nuovo, fermo
            secs, count, room = open(os.path.join(here_dir, rig + '.txt')).read().split()[:3]
            names = sorted(os.listdir(os.path.join(here_dir, rig)))
            ims = [Image.open(os.path.join(here_dir, rig, x)).convert('RGBA').resize((IDLE_PIXELS, IDLE_PIXELS), Image.LANCZOS) for x in names]
            sprite = base  # il registratore chiama le cartelle col nome del disegno
            step = round(float(secs) * 1000 / int(count))
            # L'attacco si vede una volta sola (loop=1); quello da fermo si ripete.
            ims[0].save(f'{OUT}/{folder}/{sprite}_{stage}.webp', save_all=True, append_images=ims[1:],
                        duration=step, loop=0 if role == 'stand' else 1, quality=80, method=5)
            for L in lines:
                if L['sprite'] == sprite:
                    L['room'] = float(room)
                    if role == 'stand':
                        L.setdefault('idle', []).append(int(stage))
                    else:
                        L.setdefault('attack', {})[stage] = step * len(ims)
    for L in lines:
        if 'idle' in L:
            L['idle'] = sorted(L['idle'])

# --- lo sfondo: la radura del duello ---
shot = BACKDROP
if not shot and USE_GAME and shutil.which('xvfb-run'):
    shot = os.path.abspath(f'{OUT}/_radura.png')
    subprocess.run(['xvfb-run', '-a', '-s', '-screen 0 1920x1080x24', f'{REPO}/tools/godot.sh', '--path', REPO,
                    '--resolution', '1920x1080', 'res://scenes/tests/test_duel_scenery.tscn', '--', f'--shot={shot}'],
                   capture_output=True, text=True, timeout=600)
shutil.rmtree(cut, ignore_errors=True)
if shot and os.path.exists(shot):
    im = Image.open(shot).convert('RGB').resize((1920, 1080))
    # Tutta la radura dietro l'apparecchio; un riquadro col prato e l'orizzonte dietro il mostro.
    im.resize((1280, 720), Image.LANCZOS).save(f'{OUT}/backdrop.jpg', quality=82, optimize=True)
    im.crop((600, 330, 1350, 1080)).resize((500, 500), Image.LANCZOS).save(f'{OUT}/stage.jpg', quality=85, optimize=True)
    if shot.endswith('_radura.png'):
        os.remove(shot)
else:
    print('Sfondo non fatto: il registro resta col fondo scuro.')

with open(f'{OUT}/lines.json', 'w', encoding='utf-8') as f:
    f.write('[\n' + ',\n'.join(json.dumps(L, ensure_ascii=False) for L in lines) + '\n]\n')
with open(f'{OUT}/types.json', 'w', encoding='utf-8') as f:
    json.dump(types, f, ensure_ascii=False, indent=1)
page = open(f'{os.path.dirname(os.path.abspath(__file__))}/dex_mostri_template.html', encoding='utf-8').read()
open(f'{OUT}/index.html', 'w', encoding='utf-8').write(page)
print('linee', len(lines), 'animati', sum(len(L.get('idle', [])) for L in lines), 'attacchi', sum(len(L.get('attack', {})) for L in lines), 'dal gioco', sum(1 for L in lines if 'game' in L), 'reazioni', len(reactions),
      'tabella del gioco uguale al design' if types.get('game', {}).get('same') else 'tabella del gioco DIVERSA (o non letta)',
      'kB dati', os.path.getsize(f'{OUT}/lines.json') // 1024)
