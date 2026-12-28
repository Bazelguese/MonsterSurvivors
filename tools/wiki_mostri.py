# Genera la wiki dei mostri ("Bestiario delle linee"): una pagina HTML con una scheda per linea,
# letta da docs/MOSTRI.md (le schede) e data/monsters/*.tres (cosa c'è oggi nel gioco).
# Uso: python3 tools/wiki_mostri.py <cartella di uscita>
# Scrive <cartella>/index.html e <cartella>/sprites/ (gli sprite rimpiccioliti a 160 px).
# La pagina si pubblica come artifact: https://claude.ai/artifact/TrdmyPpdxb5ZwE7hEE9ve3 (36 linee dal 2026-12-26: quelle senza scheda in MOSTRI.md si mostrano col solo disegno, da LINEE_EVOLUTIVE.md)
import re, sys, html, glob, math, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
if __name__ == '__main__':
    OUT = sys.argv[1] if len(sys.argv) > 1 else sys.exit('Uso: python3 tools/wiki_mostri.py <cartella di uscita>')
md = open(f'{REPO}/docs/MOSTRI.md', encoding='utf-8').read()

PRE = ['furetto_mascherato', 'medusa_ciclope', 'talpa_geode', 'lumaca_felce', 'colibri_vortice', 'lemure',
       'tartaruga_cyborg', 'tasso_occhi', 'falena', 'scarabeo', 'barracuda', 'sfinge', 'coniglio', 'leone',
       'lombrico', 'squalo', 'agnello', 'scorpione', 'pipistrello', 'axolotl', 'cavalluccio', 'cervo',
       'scoiattolo', 'clamidosauro', 'elefante', 'pescepalla', 'upupa', 'formica', 'cuculo', 'martin', 'istrice',
       'lucciola', 'ghepardo', 'rana', 'gipeto', 'bruco',
       'grillo', 'canocchia', 'casuario', 'diavolo']  # sesto giro: le linee coi tre stadi scelti
lev = open(f'{REPO}/docs/LINEE_EVOLUTIVE.md', encoding='utf-8').read()
EL = {'Fuoco': 'fire', 'Acqua': 'water', 'Terra': 'earth', 'Natura': 'nature', 'Aria': 'air',
      'Fulmine': 'thunder', 'Metallo': 'metal', 'Corruzione': 'corr'}
STATS = ['Potenza', "Velocità d'attacco", 'Ricarica', 'Area', 'Portata', 'Velocità di movimento']


def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)
    t = re.sub(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])', r'<i>\1</i>', t)
    t = re.sub(r'`(.+?)`', r'<code>\1</code>', t)
    t = re.sub(r'\(([^()]*(?:Davide|Claude)[^()]*)\)', r'<span class="src">(\1)</span>', t)
    return t


def plain(t):
    return re.sub(r'[*`]', '', t)


# --- le tabelle riassuntive (ruolo breve per linea) ---
roles = {}
for m in re.finditer(r'^\| ([^|]+) \| ([^|]+) \| ([^|]+) \| (Campo|Attorno|Perimetro) \| ([^|]+) \|$', md, re.M):
    roles[m.group(2).strip()] = (m.group(4), m.group(5).strip().replace(' (bozza)', ''))

# --- le sezioni delle 16 linee ---
parts = re.split(r'^## (\d+)\. ', md, flags=re.M)
lines = []
for i in range(1, len(parts), 2):
    n = int(parts[i]); body = parts[i + 1]
    head = body.split('\n', 1)[0]
    body = re.split(r'\n## |\n# |\n---\n', '\n' + body.split('\n', 1)[1])[0]
    m = re.match(r'(.+?) — (.+?)(?::| \()', head)
    els = [e.strip() for e in re.split(r'/|→', m.group(1))]
    name = m.group(2).strip()
    rows = [(a.strip(), b.strip()) for a, b in re.findall(r'^\| ([^|]+?) \| (.+) \|$', body, re.M)
            if a.strip() not in ('Voce', '---')]
    asp = re.search(r'^Aspetto: (.+)$', body, re.M)
    notes = re.findall(r'^\*(Nel gioco.+)\*$', body, re.M) + re.findall(r'^> (\*\*Da riscrivere\*\*.+)$', body, re.M)
    know = re.findall(r'^- (.+)$', body.split('Da sapere:')[1], re.M) if 'Da sapere:' in body else []
    lines.append(dict(n=n, els=els, name=name, rows=rows, asp=asp.group(1) if asp else '', notes=notes,
                      know=know, draft='bozza' in head, pre=PRE[n - 1], stub=False))

# --- le linee che hanno solo il disegno (scheda delle mosse ancora da scrivere) ---
have = {L['n'] for L in lines}
for m in re.finditer(r'^## (\d+)b?\. (.+?) — (.+?)(?: \(|,|$)(.*)$', lev, re.M):
    n = int(m.group(1))
    if n in have or n > len(PRE) or re.match(r'^## \d+a\.', m.group(0)):
        continue
    body = lev[m.end():].split('\n## ', 1)[0]
    idea = re.search(r'^### L\'idea: (.+)$', body, re.M)
    lines.append(dict(n=n, els=[e.strip() for e in re.split(r'/|→', m.group(2))], name=m.group(3).strip(), rows=[],
                      asp='', notes=[], know=[], draft=False, pre=PRE[n - 1], stub=True,
                      idea=idea.group(1).strip() if idea else ''))
    have.add(n)
lines.sort(key=lambda L: L['n'])

# --- cosa c'è oggi nel gioco ---
def tname(p):
    s = open(f'{REPO}/' + p.replace('res://', ''), encoding='utf-8').read()
    m = re.search(r'^display_name = "(.*)"', s, re.M)
    return m.group(1) if m else p

game = {}
learn_lists = {}
for f in glob.glob(f'{REPO}/data/monsters/*.tres'):
    s = open(f, encoding='utf-8').read()
    ext = {m.group(2): m.group(1) for m in re.finditer(r'\[ext_resource type="Resource" path="([^"]+)" id="([^"]+)"\]', s)}
    subs = {m.group(1): m.group(2) for m in re.finditer(r'\[sub_resource type="Resource" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', s, re.S)}
    # Le firme che arrivano a ogni stadio (passo M4); le mosse d'inizio le
    # sceglie il giocatore (passo M5) e stanno con le liste qui sotto.
    def moves_of(listed):
        out = []
        for sub in re.findall(r'SubResource\("([^"]+)"\)', listed.group(0)) if listed else []:
            mv = re.search(r'^move = ExtResource\("([^"]+)"\)', subs.get(sub, ''), re.M)
            if mv and mv.group(1) in ext:
                out.append(tname(ext[mv.group(1)]))
        return out
    st = []
    for k in sorted(x for x in subs if x.startswith('stage')):
        v = subs[k]
        techs = moves_of(re.search(r'signatures = .*', v))
        # Le passive (una per tutta la partita) stanno nel mostro: si scrivono col primo stadio.
        pas = [tname(ext[p]) for p in ('passive_1', 'passive_2', 'passive_3') if p in ext] if not st else []
        st.append((re.search(r'display_name = "(.*)"', v).group(1), techs, pas))
    # Le liste di apprendimento (passo M31): gruppo d'inizio, a livello e da
    # obiettivo, con le mosse che non hanno ancora un file segnate.
    def entries(field):
        listed = re.search(rf'^{field} = .*', s, re.M)
        out = []
        for sub in re.findall(r'SubResource\("([^"]+)"\)', listed.group(0)) if listed else []:
            body = subs.get(sub, '')
            mv = re.search(r'^move = ExtResource\("([^"]+)"\)', body, re.M)
            name = tname(ext[mv.group(1)]) if mv and mv.group(1) in ext else (re.search(r'^planned_name = "(.*)"', body, re.M) or [None, '?'])[1]
            level = re.search(r'^level = (\d+)', body, re.M)
            count = re.search(r'^goal_count = (\d+)', body, re.M)
            text = re.search(r'^goal_text = "(.*)"', body, re.M)
            out.append(dict(name=name, has_file=bool(mv), level=int(level.group(1)) if level else 0,
                            goal=f'{count.group(1)} {text.group(1)}' if count and text else ''))
        return out
    learn_lists[f.split('/')[-1][:-5]] = dict(start=entries('start_moves'), level=entries('level_moves'),
                                              goal=entries('goal_moves'))
    game[f.split('/')[-1][:-5]] = st


def row(L, key):
    for a, b in L['rows']:
        if a.startswith(key):
            return b
    return ''


def first_bold(t):
    m = re.search(r'\*\*(.+?)\*\*', t)
    return plain(m.group(1)).rstrip('.:') if m else ''


def stats(L):
    t = row(L, 'Statistiche')
    return [int(re.search(re.escape(s) + r' (\d)', t).group(1)) for s in STATS]


def growth(L):
    t = row(L, 'Profilo di crescita')
    return [s for s in STATS if f'**{s}**' in t]


def stage_names(L):
    t = row(L, 'Nome')
    b = re.findall(r'\*\*(.+?)\*\*', t)
    return b[:3] if len(b) >= 3 else ['', '', '']


def aspect(t):
    m = re.match(r'`LINEE_EVOLUTIVE.md`, sezione \d+ \(', t)
    if not m:
        return t
    i, d = m.end(), 1
    while i < len(t) and d:
        d += {'(': 1, ')': -1}.get(t[i], 0); i += 1
    inner, rest = t[m.end():i - 1], t[i:].lstrip('. ')
    rest = re.sub(r'\s*Metodo delle mosse: `MOSSE.md`\.?', '', rest)
    return (inner[0].upper() + inner[1:] + '. ' + rest).strip()


def chips(els):
    return ''.join(f'<span class="el {EL[e]}">{e}</span>' for e in els)


def learn(t):
    keys = [("Gruppo d'inizio", r"\*\*Gruppo d'inizio\*\*"), ('A livello', r'\*\*A livello:\*\*'),
            ('Da obiettivo', r'\*\*Da obiettivo:\*\*'), ('Fuori', r'\*\*Fuori:\*\*')]
    pos = [(k, re.search(p, t)) for k, p in keys]
    if not all(m for _, m in pos):
        return f'<p>{inline(t)}</p>'
    intro = t[:pos[0][1].start()].strip()
    out = f'<p class="intro">{inline(intro)}</p><div class="learn">' if intro else '<div class="learn">'
    for j, (k, m) in enumerate(pos):
        end = pos[j + 1][1].start() if j + 1 < len(pos) else len(t)
        seg = t[m.end():end].strip()
        if k == "Gruppo d'inizio":
            seg = re.sub(r'^\([^)]*\):\s*', '', seg)
        items = re.split(r' · ', seg)
        li = ''.join(f'<li>{inline(x.strip().rstrip("."))}</li>' for x in items) if len(items) > 1 else f'<li>{inline(seg)}</li>'
        out += f'<div class="lcol {"out" if k == "Fuori" else ""}"><h5>{k}</h5><ul>{li}</ul></div>'
    return out + '</div>'


SKIP = ('Nome', 'Elementi', 'Statistiche', 'Profilo di crescita', 'Passiva', 'Firma', 'Mosse che può imparare')


def stub_section(L):
    sprites = ''.join(
        f'<figure><div class="plate"><img src="sprites/{L["pre"]}_{k + 1}.png" alt="{html.escape(L["name"])}, stadio {k + 1}" width="160" height="160" loading="lazy"></div>'
        f'<figcaption><b>Stadio {k + 1}</b><span></span></figcaption></figure>'
        + ('<div class="arrow" aria-hidden="true"></div>' if k < 2 else '') for k in range(3))
    return f'''
<section class="line" id="linea-{L["n"]}" style="--c:var(--{EL[L["els"][0]]})">
 <header class="lhead">
  <div class="ltitle"><span class="num"><span>{L["n"]}</span></span><div><h2>{html.escape(L["name"])}</h2>
  <p class="meta">{chips(L["els"])}<span class="badge todo">Scheda delle mosse da scrivere</span></p>
  <p class="role">{inline(L["idea"])}</p></div></div>
  <div class="evo">{sprites}</div>
 </header>
 <p class="note">{inline(f"Il disegno è fatto (`LINEE_EVOLUTIVE.md`, sezione {L['n']}); la scheda con zona, firme, passive, mosse e statistiche si scrive in `MOSTRI.md`.")}</p>
 <p class="top"><a href="#indice">Torna all'indice</a></p>
</section>'''


def section(L):
    if L.get('stub'):
        return stub_section(L)
    names = stage_names(L)
    st = stats(L); gr = growth(L)
    zone, role = roles.get(L['name'].split(' (')[0], ('', ''))
    if not zone:
        for k, v in roles.items():
            if k.split()[0].lower() in L['name'].lower():
                zone, role = v
    status = ('<span class="badge draft">Bozza di Claude, da rivedere</span>' if L['draft']
              else '<span class="badge ok">Decisa con Davide</span>')
    sprites = ''.join(
        f'<figure><div class="plate"><img src="sprites/{L["pre"]}_{k + 1}.png" alt="{html.escape(names[k])}, stadio {k + 1}" width="160" height="160" loading="lazy"></div>'
        f'<figcaption><b>{html.escape(names[k])}</b><span>Stadio {k + 1}</span></figcaption></figure>'
        + ('<div class="arrow" aria-hidden="true"></div>' if k < 2 else '') for k in range(3))
    bars = ''.join(
        f'<div class="bar{" up" if s in gr else ""}"><span class="bl">{s}</span><span class="track"><i style="width:{v * 20}%"></i></span><span class="bv">{v}</span></div>'
        for s, v in zip(STATS, st))
    firme = ''.join(f'<div class="card firma"><h5>{inline(a)}</h5><p>{inline(b)}</p></div>'
                    for a, b in L['rows'] if a.startswith('Firma'))
    pas = {1: [], 2: [], 3: []}
    for a, b in L['rows']:
        m = re.match(r'Passiva(?: stadio (\d))?', a)
        if m:
            pas[int(m.group(1) or 1)].append(b)
    pcols = ''.join(f'<div class="pcol"><h5>Stadio {k} · {html.escape(names[k - 1])}</h5>'
                    + ''.join(f'<p>{inline(x)}</p>' for x in pas[k]) + '</div>' for k in (1, 2, 3))
    facts = ''.join(f'<dt>{inline(a)}</dt><dd>{inline(b)}</dd>' for a, b in L['rows'] if not a.startswith(SKIP))
    gm = game.get(L['pre'])
    if gm:
        g = ''.join(f'<li><b>{html.escape(nm)}</b>: firme nuove {html.escape(", ".join(t)) or "nessuna"}; passive {html.escape(", ".join(p))}</li>' for nm, t, p in gm)
        lists = learn_lists.get(L['pre'], {})

        def names_of(items, extra):
            return ', '.join(html.escape(x['name']) + extra(x) + ('' if x['has_file'] else ' <i>(non ancora nel gioco)</i>')
                             for x in items) or 'nessuna'
        def at_level(x):
            return ' (%d)' % x['level'] if x['level'] else ''

        def at_goal(x):
            return ' (%s)' % html.escape(x['goal']) if x['goal'] else ''

        g += '<li><b>Gruppo d\'inizio</b> (se ne scelgono 2): %s</li>' % names_of(lists.get('start', []), lambda x: '')
        g += '<li><b>A livello</b>: %s</li>' % names_of(lists.get('level', []), at_level)
        g += '<li><b>Da obiettivo</b>: %s</li>' % names_of(lists.get('goal', []), at_goal)
        ingame = (f'<div class="game"><h4>Nel gioco oggi</h4><p>Nel gioco c\'è il metodo delle mosse: 4 posti per mostro, '
                  f'le firme arrivano allo stadio della scheda e non si tolgono, a inizio run si scelgono 2 mosse del gruppo d\'inizio; '
                  f'le mosse a livello e quelle da obiettivo si propongono alla pausa dopo (impara, sostituisci o rifiuta); '
                  f'le carte del level-up danno mosse nuove, potenziamenti di numeri e alterazioni. '
                  f'La meccanica della linea e le passive della scheda ci sono; le reazioni sono ancora le 12 di prima.</p><ul>{g}</ul></div>')
    else:
        ingame = '<div class="game"><h4>Nel gioco oggi</h4><p>Non ancora nel gioco: ci sono solo gli sprite. Arriva con le linee a due elementi.</p></div>'
    know = (f'<div class="know"><h4>Da sapere</h4><ul>{"".join(f"<li>{inline(k)}</li>" for k in L["know"])}</ul></div>'
            if L['know'] else '')
    mech = first_bold(row(L, 'Meccanica'))
    return f'''
<section class="line" id="linea-{L["n"]}" style="--c:var(--{EL[L["els"][0]]})">
 <header class="lhead">
  <div class="ltitle"><span class="num"><span>{L["n"]}</span></span><div><h2>{html.escape(L["name"])}</h2>
  <p class="meta">{chips(L["els"])}<span class="zone">{zone}</span>{status}</p>
  <p class="role">{html.escape(role)}{f" · meccanica: <b>{html.escape(mech)}</b>" if mech else ""}</p></div></div>
  <div class="evo">{sprites}</div>
 </header>
 <div class="lbody">
  <div class="colA">
   <p class="asp"><b>Aspetto.</b> {inline(aspect(L["asp"]))}</p>
   <dl class="facts">{facts}</dl>
  </div>
  <aside class="colB">
   <h4>Statistiche</h4><p class="small">Scala 1-5, 3 = media. In oro le due che crescono di più col livello.</p>
   <div class="bars">{bars}</div>
   {ingame}
  </aside>
 </div>
 <h3>Le due firme</h3><div class="firme">{firme}</div>
 <h3>Le passive <span class="small">(una sola per mostro)</span></h3><div class="pas">{pcols}</div>
 <h3>Le mosse che può imparare</h3>{learn(row(L, "Mosse che può imparare"))}
 {"".join(f'<p class="note">{inline(x)}</p>' for x in L["notes"])}
 {know}
 <p class="top"><a href="#indice">Torna all'indice</a></p>
</section>'''


# --- indice e anello delle zone ---
def zone_of(L):
    for k, v in roles.items():
        if k == L['name'] or k.split()[0].lower() in L['name'].lower():
            return v[0]
    return ''

for L in lines:
    L['zone'] = '' if L['stub'] else zone_of(L); L['names'] = stage_names(L)

cards = ''.join(
    f'<a class="icard{" d" if L["draft"] else ""}" href="#linea-{L["n"]}" style="--c:var(--{EL[L["els"][0]]})">'
    f'<span class="inum">{L["n"]}</span><img src="sprites/{L["pre"]}_3.png" alt="" width="72" height="72" loading="lazy">'
    f'<span class="iname">{html.escape(L["name"])}</span><span class="imeta">{chips(L["els"])}</span>'
    f'<span class="izone">{"scheda da scrivere" if L["stub"] else L["zone"]}{" · bozza" if L["draft"] else ""}</span></a>' for L in lines)

ring = {'Attorno': [], 'Campo': [], 'Perimetro': []}
for L in lines:
    ring.setdefault(L['zone'], []).append(L)
R = {'Attorno': 95, 'Campo': 185, 'Perimetro': 270}
svg = ['<svg viewBox="-330 -330 660 660" role="img" aria-label="Le tre zone: Attorno, Campo e Perimetro, con i mostri in ognuna">',
       '<circle r="315" class="z3"/><circle r="230" class="z2"/><circle r="140" class="z1"/>',
       '<text y="-292" class="zl">Perimetro</text><text y="-207" class="zl">Campo</text><text y="-117" class="zl">Attorno</text>',
       '<g class="tamer"><circle r="16"/><text y="38">domatore</text></g>']
for z, Ls in ring.items():
    if z not in R:
        continue
    k = len(Ls)
    for j, L in enumerate(Ls):
        a = -math.pi / 2 + (j + 0.5) * 2 * math.pi / k + (0.25 if z == 'Campo' else 0)
        x, y = R[z] * math.cos(a), R[z] * math.sin(a)
        sz = 66
        svg.append(f'<a href="#linea-{L["n"]}"><title>{html.escape(L["name"])}</title>'
                   f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{sz / 2 + 2}" class="dot{" dd" if L["draft"] else ""}" style="--c:var(--{EL[L["els"][0]]})"/>'
                   f'<image href="sprites/{L["pre"]}_1.png" x="{x - sz / 2:.0f}" y="{y - sz / 2:.0f}" width="{sz}" height="{sz}"/></a>')
svg.append('</svg>')
zcount = ' · '.join(f'{z} {len(v)}' for z, v in ring.items() if z in R)
nd = sum(1 for L in lines if not L['draft'] and not L['stub'])
nt = sum(1 for L in lines if L['stub'])

if __name__ == '__main__':
    os.makedirs(f'{OUT}/sprites', exist_ok=True)
    for p in PRE:
        for k in (1, 2, 3):
            Image.open(f'{REPO}/art/sprites/{p}_{k}.png').convert('RGBA').resize((160, 160), Image.LANCZOS).save(
                f'{OUT}/sprites/{p}_{k}.png', optimize=True)

    page = open(f'{HERE}/wiki_mostri_template.html', encoding='utf-8').read()
    page = (page.replace('{{RING}}', '\n'.join(svg)).replace('{{CARDS}}', cards)
            .replace('{{SECTIONS}}', ''.join(section(L) for L in lines))
            .replace('{{ND}}', str(nd)).replace('{{NB}}', str(len(lines) - nd - nt)).replace('{{NT}}', str(nt))
            .replace('{{NL}}', str(len(lines))).replace('{{NF}}', str(3 * len(lines)))
            .replace('{{DATE}}', __import__('datetime').date.today().strftime('%d/%m/%Y')).replace('{{ZONES}}', zcount))
    open(f'{OUT}/index.html', 'w', encoding='utf-8').write(page)
    print('linee', len(lines), 'decise', nd, 'zone', zcount, 'kB', len(page) // 1024)
