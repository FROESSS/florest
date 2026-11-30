import sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
import gen_s02c as g
out = {"chapters": {str(k): v for k, v in g.CH.items()}, "docs": g.DOCS, "items": g.ITEMS, "puzzles": g.PUZ, "choices": g.CHO, "cutscenes": g.CUT, "memories": g.MEM}
json.dump(out, open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data/campaign/s02.json"), "w"), ensure_ascii=False, indent="\t")
print(len(g.CH), "capítulos", sum(len(c["rooms"]) for c in g.CH.values()), "salas")
