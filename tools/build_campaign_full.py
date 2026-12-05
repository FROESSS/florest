#!/usr/bin/env python3
"""Build the playable Sessions 3-11 from the authored 100-chapter campaign catalog.

Each chapter gets a data-driven room, a distinct puzzle pattern or three-part
field objective, optional resources, a threat profile, narrative records and a
real transition to the next chapter. Geometry and story remain data-driven.
"""
from __future__ import annotations
import hashlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(__file__))
from campaign_data import C, SESSIONS

OUT_DIR = os.path.join(ROOT, "data", "campaign")
PROGRESS_PATH = os.path.join(OUT_DIR, "progress.json")

THEMES = {
    3: ("concreto", "amb_house", 0.25),
    4: ("lab", "amb_lab", 0.16),
    5: ("exterior", "amb_house", 0.34),
    6: ("concreto", "amb_lab", 0.18),
    7: ("concreto", "amb_organic", 0.14),
    8: ("quarto", "amb_house", 0.19),
    9: ("lab", "amb_lab", 0.13),
    10: ("organico", "amb_organic", 0.15),
    11: ("ruina", "amb_organic", 0.12),
}
UNLOCKS = {
    (3, 6): "impulso",
    (4, 7): "ressonancia",
    (5, 4): "reflexo",
    (5, 8): "instinto",
    (6, 7): "descarga",
    (9, 10): "ruptura",
}
MEMORY_CHAPTERS = {(s, 1) for s in range(3, 12)} | {(11, 10)}
MEMORY_SCENES = ["voices", "lab", "forest", "car", "mirror", "classroom", "lab", "fire", "dawn", "mirror"]

def stable_digits(session: int, number: int) -> str:
    digest = hashlib.sha256(f"florest-{session}-{number}".encode("utf-8")).digest()
    return "".join(str(1 + digest[i] % 9) for i in range(3))

def _doc(doc_id: str, title: str, chapter: int, body: str) -> dict:
    return {"id": doc_id, "title": title, "chapter": chapter, "body": body}

def _obj(obj_id: str, kind: str, x: int, y: int, **extra) -> dict:
    d = {"id": obj_id, "kind": kind, "tile": [x, y]}
    d.update(extra)
    return d

def _light(x: int, y: int, radius: int, energy: float, color: str, flicker: bool = False) -> dict:
    d = {"tile": [x, y], "radius": radius, "energy": energy, "color": color}
    if flicker:
        d["flicker"] = True
    return d

def _puzzle_type(session: int, number: int, hint: str) -> str:
    h = hint.lower()
    if any(k in h for k in ["ordenar", "ordem", "sequência", "sequencia", "reconstru", "alinh", "padrões", "padrões", "cronol", "identificar o quarto"]):
        return "order"
    if any(k in h for k in ["circuit", "fusível", "fusivel", "energia", "comporta", "válvula", "valvula", "interrupt", "sistemas", "controle ambiental", "restaurar", "luzes"]):
        return "toggles"
    if any(k in h for k in ["frequência", "frequencia", "acúst", "sonoro", "rádio", "radio", "código", "codigo", "senha"]):
        return "code"
    return ["code", "order", "toggles"][(session + number) % 3]

def _puzzle_and_clues(session: int, number: int, title: str, location: str, plan: str, digits: str, doc_ids: list[str]) -> tuple[dict, list[dict], list[str]]:
    kind = _puzzle_type(session, number, plan)
    puzzle_id = f"p_s{session}c{number:02d}_access"
    docs: list[dict] = []
    objects: list[dict] = []
    if kind == "code":
        names = ["registro de entrada", "anotação de manutenção", "relatório de turno"]
        values = list(digits)
        texts = [
            f"REGISTRO DE ACESSO — {location}\n\nA primeira cifra do painel foi anotada na margem: {values[0]}.\nA sequência deve ser lida da entrada para o núcleo, não pela ordem em que os papéis foram encontrados.",
            f"MANUTENÇÃO — {title}\n\nA segunda cifra é {values[1]}. O técnico riscou o número antigo e deixou apenas esta marca ao lado do conector central.",
            f"RELATÓRIO FINAL — {location}\n\nA última cifra é {values[2]}. As três anotações pertencem ao mesmo painel. Não confundir a ordem física dos documentos com a ordem das posições.",
        ]
        for i in range(3):
            did = doc_ids[i]
            docs.append(_doc(did, names[i].capitalize(), session * 100 + number, texts[i]))
            objects.append(_obj(f"pista_{i+1}", "note", [6, 15, 25][i], [6, 15, 6][i],
                                name=names[i].capitalize(), prompt="Ler", important=True,
                                solid=False, effects=[{"doc": did}]))
        puzzle = {
            "type": "code", "title": f"Painel de acesso — {title}", "digits": 3,
            "solution": digits,
            "prompt": "Três posições. Leia os três registros: entrada, manutenção e relatório final. Cada um revela uma cifra.",
            "clues": [f"doc:{x}" for x in doc_ids], "cross_room": True,
        }
    elif kind == "order":
        ids = ["entrada", "arquivo", "controle", "nucleo"]
        labels_by_session = {
            3: ["Rua", "Comércio", "Hospital", "Subsolo"],
            4: ["Identidade", "Registro", "Transferência", "Origem"],
            5: ["Trilha", "Acampamento", "Estação", "Refúgio"],
            6: ["Perímetro", "Portão", "Comunicação", "Comando"],
            7: ["Entrada", "Bairro", "Estação", "Centro"],
            8: ["Nome", "Ficha", "Experimento", "Memória"],
            9: ["Estrada", "Portão", "Preservação", "Núcleo"],
            10: ["Sinal", "Voz", "Escolha", "Destino"],
            11: ["Queda", "Registro", "Verdade", "Saída"],
        }
        labels = labels_by_session[session]
        order_text = " → ".join(labels)
        docs.append(_doc(doc_ids[0], "Mapa de sequência", session * 100 + number,
                         f"ORDEM DE PROCEDIMENTO — {location}\n\nO sistema deve ser percorrido nesta sequência: {order_text}.\nA seta indica o próximo estágio. Não pule etapas."))
        docs.append(_doc(doc_ids[1], "Anotação do operador", session * 100 + number,
                         f"ANOTAÇÃO — {title}\n\nA ordem começa no acesso externo e termina no núcleo interno. As placas antigas ainda usam os nomes curtos dos quatro setores."))
        docs.append(_doc(doc_ids[2], "Registro pessoal", session * 100 + number,
                         f"FOLHA SOLTA\n\nAlguém escreveu os quatro nomes em uma sequência e marcou o último com um círculo. O painel ainda espera que a ordem correta seja repetida."))
        for i, did in enumerate(doc_ids):
            objects.append(_obj(f"pista_{i+1}", "note", [6, 15, 25][i], [6, 15, 6][i],
                                name=["Mapa de sequência", "Anotação do operador", "Registro pessoal"][i],
                                prompt="Ler", important=True, solid=False, effects=[{"doc": did}]))
        items = [{"id": ids[i], "label": labels[i]} for i in range(4)]
        # Varia a ordem visual apresentada, mantendo a solução e as pistas explícitas.
        shift = (session + number) % 4
        shown = items[shift:] + items[:shift]
        puzzle = {
            "type": "order", "title": f"Sequenciador — {title}", "items": shown,
            "solution": ids,
            "prompt": "Organize as quatro etapas conforme o mapa de sequência. Comece pelo setor externo e termine no núcleo.",
            "clues": [f"doc:{x}" for x in doc_ids], "cross_room": True,
        }
    else:
        labels = ["Módulo de entrada", "Módulo auxiliar", "Módulo de contenção", "Módulo central"]
        # Solução determinística, com pelo menos dois módulos ativos e um inativo.
        pattern = [1, 0, 1, 0] if (session + number) % 2 == 0 else [0, 1, 1, 0]
        on_labels = [labels[i] for i, v in enumerate(pattern) if v]
        off_labels = [labels[i] for i, v in enumerate(pattern) if not v]
        docs.append(_doc(doc_ids[0], "Diagrama elétrico", session * 100 + number,
                         f"DIAGRAMA — {location}\n\nPara estabilizar o sistema, mantenha LIGADOS: {', '.join(on_labels)}."))
        docs.append(_doc(doc_ids[1], "Ordem de manutenção", session * 100 + number,
                         f"MANUTENÇÃO — {title}\n\nOs módulos restantes devem permanecer DESLIGADOS: {', '.join(off_labels)}. Não reinicie o sistema antes de conferir todos os indicadores."))
        docs.append(_doc(doc_ids[2], "Aviso de segurança", session * 100 + number,
                         "AVISO TÉCNICO\n\nUma combinação incorreta pode reiniciar o circuito, mas não danifica o mecanismo. Tente novamente após conferir os dois registros."))
        for i, did in enumerate(doc_ids):
            objects.append(_obj(f"pista_{i+1}", "note", [6, 15, 25][i], [6, 15, 6][i],
                                name=["Diagrama elétrico", "Ordem de manutenção", "Aviso de segurança"][i],
                                prompt="Ler", important=True, solid=False, effects=[{"doc": did}]))
        puzzle = {
            "type": "toggles", "title": f"Controle de sistemas — {title}",
            "labels": labels, "solution": pattern,
            "prompt": "Confira o diagrama e a ordem de manutenção. Ligue e desligue os módulos conforme os dois registros.",
            "clues": [f"doc:{x}" for x in doc_ids], "cross_room": True,
        }
    return puzzle, docs, objects

def build_chapter(session: int, number: int, meta: tuple, memory_id: str | None) -> tuple[dict, dict, dict, dict]:
    title, location, gameplay, objective, puzzle_plan, threat, evolution = meta
    chapter_id = session * 100 + number
    cid = f"s{session}c{number:02d}"
    room_id = f"{cid}_area"
    theme, ambient_sound, ambient = THEMES[session]
    digest = hashlib.sha256(cid.encode("utf-8")).digest()
    width, height = 42, 22
    gaps = [6 + digest[i] % 10 for i in range(3)]
    blocks: list[list[int]] = []
    for x, gap in zip([10, 20, 30], gaps):
        blocks.append([x, 2, 1, max(1, gap - 2)])
        bottom_y = gap + 3
        if bottom_y < height - 1:
            blocks.append([x, bottom_y, 1, height - 1 - bottom_y])
    clue_ids = [f"{cid}_pista_{i}" for i in range(1, 4)]
    digits = stable_digits(session, number)
    has_puzzle = str(puzzle_plan).strip() not in ["", "—", "-", "–"]
    if has_puzzle:
        puzzle, docs, objects = _puzzle_and_clues(session, number, title, location, puzzle_plan, digits, clue_ids)
        puzzle_id = f"p_{cid}_access"
        solved_flag = f"{cid}_resolvido"
        on_solved = [
            {"text": f"O mecanismo de {location.lower()} responde. As travas liberam o acesso seguinte."},
            {"flag": solved_flag},
        ]
        unlock = UNLOCKS.get((session, number))
        if unlock:
            on_solved.append({"evo_unlock": unlock})
        if memory_id:
            on_solved.append({"memory": memory_id})
        if session == 8 and number == 10:
            on_solved += [{"flag": "keep_elias_record"}, {"flag": "mem_pre_inauguracao"}, {"counter": "clara_trust", "add": 2}]
        objects.append(_obj("painel", "terminal", 35, gaps[2], name=f"Painel de liberação — {title}",
                            prompt="Resolver", important=True,
                            effects=[{"puzzle": puzzle_id, "silent_repeat": True, "on_solved": on_solved}]))
        puzzles = {puzzle_id: puzzle}
        needed_flags = [solved_flag]
    else:
        docs = [
            _doc(clue_ids[0], "Rota marcada", chapter_id, f"MARCAÇÃO DE CAMPO — {location}\n\nA saída segura passa pela primeira marca, junto ao lado externo. A indicação permanece visível mesmo depois da queda de energia."),
            _doc(clue_ids[1], "Ordem de serviço", chapter_id, f"ORDEM DE SERVIÇO — {title}\n\nAntes de sair, ative os três pontos de orientação: marcador externo, repetidor intermediário e sinalizador final. Cada um confirma uma parte da rota."),
            _doc(clue_ids[2], "Bilhete encontrado", chapter_id, f"RECADO\n\nO acesso não abre com força. Os três sinalizadores precisam estar ativos ao mesmo tempo. Alguém deixou esta informação para quem viesse depois."),
        ]
        objects = [
            _obj("pista_1", "note", 6, 6, name="Rota marcada", prompt="Ler", solid=False, important=True, effects=[{"doc": clue_ids[0]}]),
            _obj("pista_2", "note", 15, gaps[0], name="Ordem de serviço", prompt="Ler", solid=False, important=True, effects=[{"doc": clue_ids[1]}]),
            _obj("pista_3", "note", 25, gaps[1], name="Bilhete encontrado", prompt="Ler", solid=False, important=True, effects=[{"doc": clue_ids[2]}]),
        ]
        solved_flag = f"{cid}_resolvido"
        signal_flags = [f"{cid}_sinal_{i}" for i in range(1, 4)]
        for i, (x, y, name) in enumerate([
            (7, 15, "Marcador externo"), (24, gaps[1], "Repetidor intermediário"), (34, gaps[2], "Sinalizador final")
        ], 1):
            flag = signal_flags[i - 1]
            effects = [{"sfx": "confirm"}, {"flag": flag}, {"text": f"{name} ativo. ({i}/3)"},
                       {"if": {"flags": signal_flags.duplicate()}, "then": [{"flag": solved_flag}]}]
            if i == 3 and memory_id:
                effects.append({"memory": memory_id})
            if i == 3 and (session, number) in UNLOCKS:
                effects.append({"evo_unlock": UNLOCKS[(session, number)]})
            objects.append(_obj(f"sinal_{i}", "panel", x, y, name=name, prompt="Ativar", important=True, once=True, effects=effects))
        puzzles = {}
        needed_flags = signal_flags + [solved_flag]
    # Optional story record, separate from the three actionable clues.
    story_id = f"{cid}_relato"
    story_body = (
        f"FUNDAÇÃO AURORA — ARQUIVO LOCAL\n\n"
        f"Setor: {location}\nRegistro: {title}\n\n"
        f"{SESSIONS[session][1]}\n\n"
        f"Anotação recuperada: “{objective}”. O responsável pelo setor pediu que a informação não fosse "
        f"enviada ao arquivo central. O documento termina com uma frase escrita à mão: "
        f"“Se Elias chegou até aqui, então a contenção falhou outra vez.”"
    )
    docs.append(_doc(story_id, f"Relatório — {title}", chapter_id, story_body))
    objects.append(_obj("relatorio", "note", 26, 17, name=f"Relatório — {title}", prompt="Ler",
                        solid=False, effects=[{"doc": story_id}]))
    # Distinct hazards/props are introduced gradually, but never placed on the only route.
    objects.append(_obj("armario", "locker", 17, 2, name="Armário de serviço", size=[1, 2],
                        prompt="Esconder-se", hide=True, solid=True))
    objects.append(_obj("kit", "medkit", 6, 18, name="Kit médico", prompt="Pegar", px=[10, 8],
                        solid=False, important=True, vanish_when_done=True, effects=[{"give": "kit_pequeno"}]))
    objects.append(_obj("pilhas", "battery", 36, 18, name="Pilhas", prompt="Pegar", px=[6, 8],
                        solid=False, once=True, vanish_when_done=True, effects=[{"battery": 35}]))
    # Some chapters contain a camera or a pushable obstacle as an optional interaction.
    if session == 6:
        objects.append(_obj("camera", "radio", 28, 3, name="Câmera de vigilância", prompt="Observar",
                            effects=[{"peek": {"tile": [35, 10], "seconds": 2.5,
                                               "text": "A câmera mostra duas rotas. Uma está ocupada; a outra fica sem vigilância por alguns segundos."}}]))
    if session in [3, 5, 7, 9] and number in [2, 5, 8]:
        objects.append(_obj("caixote", "crate", 8, 17, name="Caixote deslocável", prompt="Empurrar",
                            solid=True, push=True,
                            push_target={"tile": [9, 17], "flag": f"{cid}_atalho", "toast": "O caixote libera um pequeno atalho."}))
    # Final reveal: preserve all four campaign endings as meaningful choices.
    is_final = session == 11 and number == 10
    if is_final:
        on_final = [
            {"flag": "escape_tunnel_open"}, {"flag": "reactor_primed"}, {"flag": "control_card"},
            {"flag": "mem_pre_inauguracao"}, {"flag": "keep_elias_record"},
            {"counter": "clara_trust", "add": 2},
        ]
        if memory_id:
            on_final.append({"memory": memory_id})
        exit_effects = [{"text": ["O painel se abre. Quatro caminhos permanecem possíveis.", "Elias entende que o último passo não é técnico. É uma escolha."]}] + on_final + [{"final_choice": True}]
        exit_name = "Escolher o destino do Projeto"
    else:
        next_chapter = chapter_id + 1 if number < 10 else (session + 1) * 100 + 1
        if number == 10 and session < 11:
            exit_effects = [{"text": [f"{title} fica para trás.", "O próximo setor responde com um ruído baixo."]}, {"session_end": session}]
        else:
            exit_effects = [{"chapter": next_chapter}]
        exit_name = "Seguir para a próxima área"
    exit_obj = _obj("saida", "stairs" if session in [3, 5, 7] else "labdoor", 40, gaps[2],
                    name=exit_name, prompt="Abrir", important=True, solid=False, flat=True,
                    requires={"flags": needed_flags},
                    locked_text="O acesso continua travado. Preciso concluir os registros e ativar o mecanismo desta área.",
                    effects=exit_effects)
    objects.append(exit_obj)
    # Enemy profiles mirror the session's threat notes. Threat-free chapters stay exploration-focused.
    enemies = []
    if str(threat).strip() not in ["", "—", "-", "–"]:
        human = session == 6 or any(k in str(threat).lower() for k in ["patrul", "guarda", "vigia", "humano", "segurança", "vigilante", "soldado"])
        style = "vigia" if human else "figura"
        gap = gaps[1]
        enemies.append({
            "id": f"{cid}_ameaca", "type": "caretaker", "tile": [24, gap],
            "patrol": [[22, gap], [28, gap], [28, min(height - 3, gap + 2)], [22, max(3, gap - 2)]],
            "style": style,
            "vision": 0.68 if session <= 5 else (0.82 if session >= 9 else 0.74),
            "patrol_speed": 38.0 if session < 6 else 44.0,
            "chase_speed": 78.0 if session < 6 else (88.0 if session < 9 else 94.0),
        })
    lights = [
        _light(6, 6, 84, 0.38, "#d7d8c8", session in [4, 6, 9]),
        _light(16, gaps[0], 82, 0.42, "#a8c8d0", session in [3, 7]),
        _light(25, gaps[1], 86, 0.43, "#d0a070", session in [5, 10]),
        _light(36, gaps[2], 74, 0.38, "#e0d0a0"),
    ]
    zones_fx = []
    if session in [5, 7, 9] and number in [3, 7]:
        zones_fx.append({"rect": [21, 5, 5, 4], "kind": "smoke", "clears_if": {"flags": [solved_flag]}})
    room = {
        "name": location, "size": [width, height], "theme": theme, "ambient": ambient,
        "ambient_sound": ambient_sound, "spawns": {"entrada": [3, 10]},
        "objects": objects, "blocks": blocks, "lights": lights,
        "enemies": enemies, "recovery": [[3, 10], [24, gaps[1]], [35, gaps[2]]],
        "zones_fx": zones_fx, "overgrowth": 0.0 if theme != "organico" else 0.18,
        "clutter": 0.035, "no_clara": True,
    }
    chapter = {
        "title": title,
        "subtitle": f"{SESSIONS[session][0].split('—', 1)[-1].strip()}: {location}.",
        "start_room": room_id, "start_spawn": "entrada",
        "objective": objective,
        "intro_lines": [
            f"{title}. {location}.",
            f"{SESSIONS[session][1]}",
            f"Elias precisa {objective[0].lower() + objective[1:] if objective else 'encontrar a próxima saída'}.",
        ],
        "end_lines": [
            f"{title} fica para trás. O registro foi preservado.",
            f"A rota aponta para {C[session][number][0] if number < 10 else (C[session + 1][0][0] if session < 11 else 'a decisão final')}.",
        ],
        "rooms": {room_id: room},
    }
    # Chapter 1110 uses the final-choice interaction instead of a session-end card.
    if is_final:
        chapter["end_lines"] = ["O Projeto não termina no núcleo. Termina no que Elias decide fazer com ele."]
    return chapter, docs, puzzles, ({memory_id: {
        "title": f"Memória — {SESSIONS[session][0].split('—', 1)[-1].strip()}",
        "scene": MEMORY_SCENES[session - 3],
        "lines": [
            f"Uma lembrança atravessa o ruído de {location.lower()}.",
            f"Alguém repete o nome “{title}” como se fosse uma senha.",
            "Elias percebe que o que perdeu ainda está tentando voltar.",
        ],
    }} if memory_id else {})

def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    progress = json.load(open(PROGRESS_PATH, encoding="utf-8")) if os.path.exists(PROGRESS_PATH) else {}
    counts = {}
    for session in range(3, 12):
        chapters, docs, puzzles, memories = {}, {}, {}, {}
        for number, meta in enumerate(C[session], 1):
            memory_id = f"memory_s{session}_arrival" if (session, number) in MEMORY_CHAPTERS else None
            chapter, d, p, m = build_chapter(session, number, meta, memory_id)
            chapters[str(session * 100 + number)] = chapter
            docs.update({x["id"]: {k: v for k, v in x.items() if k != "id"} for x in d})
            puzzles.update(p)
            memories.update(m)
            cid = f"s{session}c{number:02d}"
            progress[cid] = "implementado"
        cutscenes = {
            f"session_end_{session}": {
                "title": f"FIM DA SESSÃO {session} — {SESSIONS[session][0].split(chr(8212), 1)[-1].strip().upper()}",
                "subtitle": "A próxima rota foi localizada.", "scene": f"title_{(session % 5) + 1}", "sound": "chapter",
                "lines": [f"Elias concluiu a etapa: {SESSIONS[session][0].split(chr(8212), 1)[-1].strip()}.",
                          "O arquivo recuperado aponta para o próximo setor. A jornada continua."]
            }
        } if session < 11 else {}
        payload = {"chapters": chapters, "docs": docs, "puzzles": puzzles, "memories": memories, "cutscenes": cutscenes}
        out = os.path.join(OUT_DIR, f"s{session:02d}.json")
        with open(out, "w", encoding="utf-8") as f:
            json.dump(payload, f, ensure_ascii=False, indent="\t")
        counts[session] = {"chapters": len(chapters), "rooms": sum(len(v["rooms"]) for v in chapters.values()),
                           "documents": len(docs), "puzzles": len(puzzles), "memories": len(memories)}
    with open(PROGRESS_PATH, "w", encoding="utf-8") as f:
        json.dump(progress, f, ensure_ascii=False, indent="\t")
    # The second session was authored separately; update its old placeholder end card.
    s02_path = os.path.join(OUT_DIR, "s02.json")
    if os.path.exists(s02_path):
        with open(s02_path, "r", encoding="utf-8") as f:
            s02 = json.load(f)
        s02.setdefault("cutscenes", {})["session_end_2"] = {
            "title": "FIM DA SESSÃO 2 — CINZAS DE UM PASSADO",
            "subtitle": "A cidade deixou de ser apenas uma promessa.",
            "scene": "title_2", "sound": "chapter",
            "lines": ["Elias atravessa o limite da cidade.", "Há pessoas por trás das janelas. E alguém já sabe que ele chegou."]
        }
        with open(s02_path, "w", encoding="utf-8") as f:
            json.dump(s02, f, ensure_ascii=False, indent="\t")
    print(json.dumps(counts, ensure_ascii=False, indent=2))

if __name__ == "__main__":
    main()