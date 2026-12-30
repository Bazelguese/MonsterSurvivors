# Le due parti del Registro del domatore che non sono i mostri: la wiki e le mosse.
# - wiki(): legge la copia della "Wiki delle mosse" in docs/nuovo_sistema/ e la divide in voci (una per titolo ##),
#   con i collegamenti fra le pagine e i nomi delle mosse che portano alla loro scheda.
# - moves(): unisce i dati delle mosse scritti da scenes/tests/move_showcase.tscn (--data=) con le voci della wiki,
#   e fa i filmati MP4 dai fotogrammi (--out=, --mode=horde|duel).
# La usa tools/dex_mostri.py con --moves <cartella di lavoro> (vedi lì).
import glob, html, json, os, re, subprocess, unicodedata
from concurrent.futures import ThreadPoolExecutor
import markdown

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIKI = f'{REPO}/docs/nuovo_sistema'
GROUPS = {'fire': 'Fuoco', 'water': 'Acqua', 'earth': 'Terra', 'nature': 'Natura', 'air': 'Aria', 'lightning': 'Fulmine',
          'metal': 'Metallo', 'corruption': 'Corruzione', 'body': 'Corpo', 'common': 'Comuni', 'signatures': 'Firme'}
ROLES = ['Prepara', 'Spinge', 'Chiude']
WEIGHTS = ['leggera', 'media', 'pesante']
# Le voci della wiki dei mostri hanno a volte un nome diverso da quello della linea.
MONSTER_NAMES = {'montone': 'agnello'}


def slug(text):
    text = unicodedata.normalize('NFKD', text.replace('’', "'")).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+', '-', text).strip('-')


def flat(text):
    return text.replace('’', "'").lower()


def _pages():
    # L'ordine è quello della tabella del LEGGIMI, che è anche la prima pagina.
    order = ['LEGGIMI.md'] + re.findall(r'\]\(([\w]+\.md)\)', open(f'{WIKI}/LEGGIMI.md', encoding='utf-8').read())
    rest = sorted(os.path.basename(p) for p in glob.glob(f'{WIKI}/*.md') if os.path.basename(p) not in order)
    return [f for f in dict.fromkeys(order + rest) if os.path.exists(f'{WIKI}/{f}')]


def _split(text):
    # (titolo della pagina, testo prima della prima voce, [(titolo della voce, testo)])
    lines = text.split('\n')
    title = next((l[2:].strip() for l in lines if l.startswith('# ')), '')
    lines = [l for l in lines if not l.startswith('# ')]
    intro, voci, cur = [], [], None
    for l in lines:
        if l.startswith('## '):
            cur = [l[3:].strip(), []]
            voci.append(cur)
        elif cur:
            cur[1].append(l)
        else:
            intro.append(l)
    intro = '\n'.join(intro)
    intro = re.sub(r'^\*Copia della wiki[^\n]*\*\s*$', '', intro.strip(), flags=re.M).strip()
    return title, intro, [(t, '\n'.join(b).strip()) for t, b in voci]


class _Linker:
    # Mette i collegamenti nell'HTML di una voce: le pagine .md diventano voci della wiki, i nomi delle mosse
    # portano alla loro scheda (mai dentro i titoli, i collegamenti che ci sono già e il nome della voce stessa).
    def __init__(self, anchors, move_names):
        self.anchors = anchors
        self.moves = move_names
        names = sorted(move_names, key=len, reverse=True)
        self.rx = re.compile(r'(?<![\w’\'-])(' + '|'.join(re.escape(n) for n in names) + r')(?![\w’-])') if names else None

    def link(self, page, own, text_html):
        def href(m):
            target = m.group(1)
            f, _, frag = target.partition('#')
            f = f or page
            vid = self.anchors.get((f, frag)) or self.anchors.get((f, ''))
            return f'href="#w/{vid}" data-w="{vid}"' if vid else 'href="#"'
        out = re.sub(r'href="([\w]*\.md(?:#[^"]*)?|#[^"]+)"', href, text_html)
        if not self.rx:
            return out
        parts = re.split(r'(<[^>]+>)', out)
        depth, res = 0, []
        for p in parts:
            if p.startswith('<'):
                tag = re.match(r'</?(\w+)', p)
                name = tag.group(1).lower() if tag else ''
                if name in ('a', 'h1', 'h2', 'h3', 'h4', 'h5', 'code'):
                    depth += -1 if p.startswith('</') else 1
                res.append(p)
            elif depth > 0 or not p.strip():
                res.append(p)
            else:
                res.append(self.rx.sub(lambda m: m.group(1) if m.group(1) == own
                                       else f'<a href="#m/{self.moves[m.group(1)]}" data-mv="{self.moves[m.group(1)]}">{m.group(1)}</a>', p))
        return ''.join(res)


def wiki(move_names=None):
    # move_names: {nome della mossa: chiave del file}. Torna {'pages': [...], 'voci': [...]}.
    move_names = move_names or {}
    pages, raw, anchors = [], [], {}
    for f in _pages():
        title, intro, voci = _split(open(f'{WIKI}/{f}', encoding='utf-8').read())
        pid = slug(f[:-3])
        page = {'id': pid, 'title': title, 'file': f, 'voci': []}
        if intro:
            voci = [('In breve', intro)] + voci
        for k, (t, body) in enumerate(voci):
            vid = f'{pid}--{slug(t) or k}'
            while any(v[0] == vid for v in raw):
                vid += '-2'
            raw.append((vid, pid, t, body, f))
            page['voci'].append(vid)
            anchors.setdefault((f, ''), vid)
            anchors[(f, slug(t))] = vid
            for h in re.findall(r'^#{3,6} (.+)$', body, re.M):
                anchors.setdefault((f, slug(h)), vid)
        pages.append(page)
    linker = _Linker(anchors, move_names)
    md = markdown.Markdown(extensions=['tables', 'sane_lists'])
    voci = []
    for vid, pid, t, body, f in raw:
        md.reset()
        body = re.sub(r'^(#{3,6}) ', lambda m: '#' * (len(m.group(1)) - 1) + ' ', body, flags=re.M)
        h = md.convert(body)
        h = linker.link(f, t, h)
        text = re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', h))).strip()
        voci.append({'id': vid, 'page': pid, 'title': t, 'html': h, 'text': text[:6000]})
    return {'pages': pages, 'voci': voci}


def monster_voci(wk, lines):
    # {numero della linea: voce della pagina "Mostri"}
    found = {}
    for v in wk['voci']:
        if v['page'] != 'mostri':
            continue
        key = MONSTER_NAMES.get(flat(v['title']), flat(v['title']))
        for L in lines:
            if L['sprite'] == key or flat(L['name']).startswith(key):
                found.setdefault(L['n'], v['id'])
                break
    return found


def move_voci(wk, moves):
    # {chiave della mossa: voce della wiki che ha il suo nome come titolo}
    by_title = {}
    for v in wk['voci']:
        by_title.setdefault(v['title'], v['id'])
    return {m['key']: by_title.get(m['name'], '') for m in moves}


def lead(wk, vid):
    # Le prime righe di una voce, prima del primo titolo: (dove sta, [paragrafi]).
    v = next((x for x in wk['voci'] if x['id'] == vid), None)
    if not v:
        return '', []
    top = v['html'].split('<h2', 1)[0]
    paras = [re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', p))).strip() for p in re.findall(r'<p>(.*?)</p>', top, re.S)]
    paras = [p for p in paras if p]
    status = paras.pop(0) if paras and len(paras[0]) < 90 and not paras[0].endswith('.') else ''
    return status, paras[:3]


FPS = 24
PACK = 8  # mosse per file: l'artifact tiene al massimo 512 file, e i filmati sono 338


def _video(job):
    # Un filmato da solo, con un quarto di secondo fermo in fondo: se la pagina ricomincia un attimo tardi,
    # si vede l'ultimo fotogramma e non l'inizio della mossa dopo.
    folder, target = job
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', str(FPS), '-pattern_type', 'glob', '-i', f'{folder}/*.jpg',
                    '-vf', 'tpad=stop_mode=clone:stop_duration=0.25', '-c:v', 'libx264', '-preset', 'slow', '-crf', '27',
                    '-pix_fmt', 'yuv420p', '-r', str(FPS), '-an', '-threads', '1', target], check=True)


def _duration(path):
    out = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def moves(work, out):
    # Legge <work>/moves.json e <work>/clips/<horde|duel>/<chiave con _>/*.jpg; scrive <out>/clips/<modo>_<NN>.mp4,
    # ognuno con PACK mosse di fila. Per ogni mossa: clips = {modo: [file, inizio, fine]} (secondi).
    import tempfile, shutil
    data = json.load(open(f'{work}/moves.json', encoding='utf-8'))
    os.makedirs(f'{out}/clips', exist_ok=True)
    tmp = tempfile.mkdtemp(prefix='dex_clips_')
    rows, jobs = [], []
    for m in data:
        key = m['key']
        group = key.split('/')[0]
        if group == 'test':
            continue
        d = m['duel']
        row = {'key': key, 'name': m['name'], 'element': m['element'], 'color': '#' + m['color'] if m['color'] else '',
               'group': GROUPS.get(group, m['element']), 'gesture': m['gesture'], 'part': m['part'], 'facts': m['facts'],
               'damage': m['damage'], 'dps': m['dps'], 'cooldown': m['cooldown'], 'range': m['range'], 'radius': m['radius'],
               'width': m['width'], 'angle': m['angle'], 'duration': m['duration'], 'shape': m['shape'],
               'learners': m['learners'], 'alterations': m['alterations'], 'caster': m['clip_monster'],
               'duel': {'weight': WEIGHTS[d['weight']], 'role': ROLES[d['role']], 'text': d['text'], 'damage': d['damage'],
                        'hits': d['hits'], 'focus': d['focus'], 'closes': d['closes']}, 'clips': {}}
        for mode in ('horde', 'duel'):
            folder = f'{work}/clips/{mode}/{key.replace("/", "_")}'
            frames = sorted(glob.glob(f'{folder}/*.jpg'))
            if frames:
                row['clips'][mode] = [f'{tmp}/{mode}_{len(rows):03d}.mp4', len(frames) / FPS]
                jobs.append((folder, row['clips'][mode][0]))
        rows.append(row)
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(_video, jobs))
    for mode in ('horde', 'duel'):
        have = [r for r in rows if mode in r['clips']]
        for n in range(0, len(have), PACK):
            name = f'{mode}_{n // PACK + 1:02d}'
            listing = f'{tmp}/{name}.txt'
            t = 0.0
            with open(listing, 'w') as f:
                for r in have[n:n + PACK]:
                    path, length = r['clips'][mode]
                    f.write(f"file '{path}'\n")
                    r['clips'][mode] = [name, round(t, 3), round(t + length, 3)]
                    t += _duration(path)
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy',
                            '-movflags', '+faststart', f'{out}/clips/{name}.mp4'], check=True)
    shutil.rmtree(tmp, ignore_errors=True)
    return rows
