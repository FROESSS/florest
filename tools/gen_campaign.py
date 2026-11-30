#!/usr/bin/env python3
"""Gera data/campaign/campaign.json, docs/campanha/sessao_XX.md e docs/PROGRESSO_CAMPANHA.md
a partir de tools/campaign_data.py e data/campaign/progress.json (estado real de cada capítulo)."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from campaign_data import SESSIONS, C
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
prog_path = os.path.join(root, "data/campaign/progress.json")
progress = json.load(open(prog_path)) if os.path.exists(prog_path) else {}
STATES = ["planejado", "implementado", "testado", "concluido"]
chapters = []
for s in range(2, 12):
    for n, (name, loc, play, obj, puz, thr, evo) in enumerate(C[s], 1):
        cid = "s%dc%02d" % (s, n)
        chapters.append({"id": cid, "chapter_id": s * 100 + n, "session": s, "number": n, "name": name, "location": loc,
            "gameplay": play, "objective": obj, "puzzle": puz, "threat": thr, "evolution": evo,
            "next": ("s%dc%02d" % (s, n + 1)) if n < 10 else (("s%dc01" % (s + 1)) if s < 11 else "fim"),
            "status": progress.get(cid, "planejado")})
json.dump({"sessions": {str(k): {"title": v[0], "identity": v[1]} for k, v in SESSIONS.items()}, "chapters": chapters},
          open(os.path.join(root, "data/campaign/campaign.json"), "w"), ensure_ascii=False, indent="\t")
os.makedirs(os.path.join(root, "docs/campanha"), exist_ok=True)
for s in range(2, 12):
    lines = ["# %s\n" % SESSIONS[s][0], "**Identidade:** %s\n" % SESSIONS[s][1]]
    if s == 2:
        lines.append("**Regra:** nenhuma evolução pode ser desbloqueada nesta sessão.\n")
    for c in [c for c in chapters if c["session"] == s]:
        lines += ["\n## %s — Capítulo %d: %s\n" % (c["id"], c["number"], c["name"]),
            "| Campo | Ficha |\n|---|---|",
            "| Identificador | `%s` (id numérico %d) |" % (c["id"], c["chapter_id"]),
            "| Localização | %s |" % c["location"],
            "| Duração estimada | 10–20 min |",
            "| Objetivo principal | %s |" % c["objective"],
            "| Objetivos secundários | documentos/gravações opcionais, recursos (pilhas, kits) e áreas secretas |",
            "| Jogabilidade principal | %s |" % c["gameplay"],
            "| Puzzles | %s |" % c["puzzle"],
            "| Inimigos / ameaças | %s |" % c["threat"],
            "| Evoluções utilizadas | %s |" % (c["evolution"] or "—"),
            "| Condição de conclusão | %s |" % c["objective"],
            "| Conexão com o seguinte | `%s` |" % c["next"],
            "| **Estado** | **%s** |" % c["status"].upper()]
    open(os.path.join(root, "docs/campanha/sessao_%02d.md" % s), "w").write("\n".join(lines) + "\n")
rows = ["# Progresso da campanha (100 capítulos)\n",
 "Estados: **PLANEJADO** (há especificação) → **IMPLEMENTADO** (versão funcional no jogo) → **TESTADO** (executado e verificado) → **CONCLUÍDO** (integrado, jogável, testado, sem problemas críticos conhecidos). Gerado por `tools/gen_campaign.py` a partir de `data/campaign/progress.json`; o teste `suite_campaign` garante que nenhum capítulo conste como implementado sem existir no jogo.\n",
 "A **Sessão 1** é a história original (5 capítulos, v1.0–v1.1), já publicada.\n",
 "| Sessão | Capítulo | Planejado | Implementado | Testado | Concluído |", "|---|---|---|---|---|---|"]
for c in chapters:
    i = STATES.index(c["status"])
    rows.append("| %d | %d — %s | ✔ | %s | %s | %s |" % (c["session"], c["number"], c["name"], "✔" if i >= 1 else "—", "✔" if i >= 2 else "—", "✔" if i >= 3 else "—"))
cnt = {s: sum(1 for c in chapters if c["status"] == s) for s in STATES}
rows.append("\n**Totais:** " + " · ".join("%s: %d" % (k, v) for k, v in cnt.items()))
open(os.path.join(root, "docs/PROGRESSO_CAMPANHA.md"), "w").write("\n".join(rows) + "\n")
print(cnt)
