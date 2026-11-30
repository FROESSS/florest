import json
def O(id, kind, x, y, w=1, h=1, **kw):
    d = {"id": id, "kind": kind, "tile": [x, y]}
    if w != 1 or h != 1: d["size"] = [w, h]
    d.update(kw); return d
def door(id, x, y, to, spawn, name, kind="door", **kw):
    kw.setdefault("prompt", "Abrir")
    return O(id, kind, x, y, name=name, door={"to": to, "spawn": spawn}, **kw)
def doc(id, kind, x, y, name, docid, prompt="Ler", **kw):
    px = [8, 8] if kind in ("note", "photo") else None
    d = O(id, kind, x, y, name=name, prompt=prompt, effects=[{"doc": docid}], **kw)
    if px: d["px"] = px; d["solid"] = False
    return d
def txt(id, kind, x, y, name, text, w=1, h=1, prompt="Examinar", **kw):
    return O(id, kind, x, y, w, h, name=name, prompt=prompt, effects=[{"text": text}], **kw)
def kit(id, x, y, big=False):
    return O(id, "medkit", x, y, px=[10, 8], name="Kit médico", prompt="Pegar", solid=False, important=True, vanish_when_done=True, effects=[{"give": "kit_grande" if big else "kit_pequeno"}])
def batt(id, x, y, amt=40):
    return O(id, "battery", x, y, px=[6, 8], name="Pilhas", prompt="Pegar", solid=False, once=True, vanish_when_done=True, effects=[{"battery": amt}])
def hide(id, kind, x, y, w, h, name):
    return O(id, kind, x, y, w, h, name=name, prompt="Esconder-se", hide=True)
def light(x, y, r=80, e=0.6, color="#ffd9a0", flicker=False):
    d = {"tile": [x, y], "radius": r, "energy": e, "color": color}
    if flicker: d["flicker"] = True
    return d
def room(name, size, theme, ambient, sound, spawns, objects, **kw):
    d = {"name": name, "size": size, "theme": theme, "ambient": ambient, "ambient_sound": sound, "spawns": spawns, "objects": objects}
    d.update(kw); return d
def guard(id, x, y, patrol, style="vigia", **kw):
    d = {"id": id, "type": "caretaker", "tile": [x, y], "patrol": patrol, "style": style}
    d.update(kw); return d
