"""Le due tavole coi momenti: python3 momenti.py"""
from tavola import *
def page(name, title, idea_, shots, out):
    cw = 760; ch = 428; gap = 30; rows = -(-len(shots) // 3); p = Page(190 + rows * (ch + 160) + 10); p.d.text((40, 34), title, font=big, fill=(238, 232, 220)); p.d.text((44, 122), idea_, font=idea, fill=(206, 172, 150))
    for i, (src, head, text) in enumerate(shots):
        x = 40 + (i % 3) * (cw + gap); y = 190 + (i // 3) * (ch + 160); im = Image.open(src if isinstance(src, str) else "an/%s_%05d.jpg" % (name, round(src * 24))).convert("RGB").resize((cw, ch), Image.LANCZOS); p.im.paste(im, (x, y)); p.cap(x, y + ch + 8, head, text, cw)
    p.im.save(out, quality=88); print(out, p.im.size)
page("coro", "IL CORO, IN MOVIMENTO", "Chi guardano è chi colpiranno.", [
 (1.0, "Aspetta", "Trentotto maschere, la stessa faccia. Guardano te."), (7.4, "Si voltano", "Tutte insieme. Una è in ritardo: guarda ancora te."), (12.4, "Canone", "Tre gruppi di voci, tre colpi."),
 (17.6, "Abbraccio", "Gli si mettono attorno, a un palmo."), (22.4, "Metà vita", "La stoffa cade. Loro no."), (25.6, "Di schiena", "Si mettono in fila, senza farsi vedere."),
 (27.8, "Il volto", "Voltandosi fanno la pelle; di schiena, il buio."), (30.6, "Colpisce", "La bocca si apre girando le maschere."), (33.6, "Dopo", "Sorride."),
 (36.6, "La fine", "Smettono di guardarti, una alla volta."), (39.1, "L'ultima", "Quella in ritardo."), ("en/enigma.jpg", "L'enigma", "Una sola è diversa: è l'elemento con cui cominciare.")], "m_coro.jpg")
page("giostra", "LA GIOSTRA, IN MOVIMENTO", "C'è sempre un posto vuoto.", [
 (2.2, "Gira", "I corpi vanno in tondo. Le teste no."), (7.8, "Cammina", "Tre passi da granchio, senza smettere di girare."), (12.2, "Galoppo", "Una si stacca col suo palo. Torna all'indietro."),
 (18.0, "Tre lampade", "Una per giro. Alla terza colpisce tutti."), (19.7, "Tutti in carrozza", "I pali si aprono."), (22.0, "Uno dei tuoi cade", "Il posto vuoto passa dietro la colonna..."),
 (25.8, "Il posto vuoto", "...e torna occupato."), (27.5, "Metà vita", "Si ferma. Per la prima volta non ti guardano."), (28.3, "Scatto", "Di nuovo su di te, tutte insieme."),
 (31.0, "Al contrario", "Gira all'indietro, e anche la musica."), (38.0, "L'ultimo giro", "Le luci si spengono una a una."), (42.0, "La fine", "Le teste guardano avanti.")], "m_giostra.jpg")
