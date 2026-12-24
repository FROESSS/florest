# O Orfanato das Coisas Perdidas

Survival horror / horror psicológico 2D top-down em pixel art, feito em **Godot 4.4.1 (estável)** com **GDScript**.
Você é **Elias**, 12 anos, que acorda num orfanato isolado e precisa sobreviver, investigar o **Projeto Lázaro** e decidir o destino do que restou dele.

- Plataforma principal: **Windows 10/11 64-bit** (ZIP portable com `Orfanato.exe`).
- Resolução interna: **640×360**, escala por múltiplos inteiros (pixel-perfect).
- Idioma inicial: **pt-BR**. Single-player.
- Arte e áudio: **100% procedurais e originais**, gerados em código (ver `docs/ASSET_LICENSES.md`). Nenhum asset de jogos comerciais. A camada de apresentação inclui microdetalhes ambientais e novos efeitos de metal, gotejamento, rádio e tecido.

## Estado real do projeto (v2.0.0)

| Área | Estado |
|---|---|
| 5 capítulos jogáveis (21 salas, objetivos, puzzles, documentos, memórias) | **Concluído** e percorrido de ponta a ponta por teste automatizado |
| 4 finais (Liberdade, Silêncio, Herdeiro, As Coisas Perdidas — secreto) | **Concluído**; condições em `docs/ENDINGS.md`, alcançabilidade testada |
| IA da Cuidadora (Patrol/Suspicious/Investigate/Search/Chase/Attack/Return) | **Concluído** e testado |
| IA do Morador (zonas, aviso de 3 s, surgimento justo, reação à luz, bloqueio/atração) | **Concluído** e testado |
| Salvamento v2 (user://) com migração de saves v1, checkpoints, configurações | **Concluído** e testado |
| Puzzles com estados (não iniciado/em andamento/resolvido/bloqueado), nunca de uso único; pistas distribuídas entre salas, dificuldade progressiva | **Concluído** e testado (dedução de cada solução verificada por teste) |
| Documentos/gravações reabríveis a qualquer momento, inspeção visual de objetos, acervo no diário | **Concluído** |
| Morte sem perder progresso, com retorno a ponto seguro (≥150 px de inimigos) | **Concluído** e testado em todas as salas |
| Estamina, ferimentos (4 níveis) e kits médicos (2 potências), armadilhas sinalizadas | **Concluído** e testado |
| Buracos persistentes do Morador (fuga, escavação, retorno justo, limite técnico) | **Concluído** e testado |
| Remapeamento de teclado e gamepad (2 entradas por ação, conflito/troca, restauração, persistência) | **Concluído** e testado (101 verificações) |
| História expandida (origem do Projeto, Clara, Marta, Morador, continuidade do orfanato): 23 documentos, 23 memórias | **Concluído** (ver `docs/NARRATIVE_BIBLE.md`) |
| Transições de capítulo (fim + título + descrição + som + autosave) | **Concluído** |
| Campanha de 100 capítulos (Sessões 2–11) | **100 capítulos implementados e percorridos por teste automatizado**, com 106 salas, sessões integradas, puzzles e objetivos de campo, seis evoluções e finalização da campanha |
| Modo **Campanha completa** (a decisão do cap. 5 leva à Sessão 2) e modo **História original** (5 capítulos + 4 finais, inalterado) | **Concluído** e testado |
| Evoluções (IMPULSO, RESSONÂNCIA, REFLEXO, DESCARGA, INSTINTO, RUPTURA) | **Seis evoluções desbloqueadas por marcos da campanha**, com energia, recarga e efeitos colaterais testados |
| Novos sistemas: objetos empurráveis, zonas de fumaça, câmeras (peek), inimigos humanos, armadilhas de campanha | **Concluído** e testado |
| Menu, pausa, inventário, diário, puzzles, acessibilidade | **Concluído** |
| Arte procedural, partículas, microdetalhes cinematográficos por material e áudio contextual/Foley sintetizado | **Concluído (nível protótipo avançado)**; ainda não é arte final desenhada à mão |
| Pipeline GitHub Actions (Windows) + Release | **Configurado, mas sem execução recente verificável**; a validação da main ainda precisa ser confirmada no Actions |
| Teste local do EXE exportado | Resultado histórico registrado; precisa ser repetido na revisão atual. Ainda sem teste manual com jogador humano ou gamepad físico documentado. |

Limitações conhecidas: ver `docs/TEST_PLAN.md` (seção "Limitações"). O estado momentâneo da IA reinicia ao reconstruir uma sala; o progresso persistente do Morador (fugas e buracos) é mantido. Progresso e decisões de desenvolvimento: `STATUS.md`.

## Controles

Teclas padrão (todas **remapeáveis** em Configurações → Controles):

| Tecla | Ação |
|---|---|
| WASD / Setas | mover (8 direções) |
| Shift | correr (mais ruído) |
| E | interagir / confirmar |
| F | lanterna (bateria limitada) |
| Tab | inventário |
| J | diário (documentos, memórias, objetivo) |
| H | usar kit médico |
| Q / R | usar / trocar evolução (quando houver) |
| Esc | pausa / voltar |

Controle Xbox: analógico esquerdo e D-pad movem; A interage; B usa kit; X abre inventário; Y alterna lanterna; LB corre; RB usa evolução; Start pausa. Os botões podem ser remapeados em **Configurações → Controles → Controle**. O analógico esquerdo permanece como movimento padrão.

A **Campanha completa** percorre as Sessões 2–11 (100 capítulos), com progressão automática entre sessões, marcos de evolução e desfecho na Sessão 11. A história original de cinco capítulos e seus quatro finais continuam disponíveis separadamente.

## Abrir no editor

1. Instale o **Godot 4.4.1 estável** (https://godotengine.org/download/archive/4.4.1-stable/).
2. Abra `project.godot`. Cena principal: `scenes/main/Main.tscn`. Renderer: Compatibility (OpenGL).
3. As ações de entrada são registradas por código em `SettingsManager` (não aparecem no mapa de entradas do editor).

## Executar localmente

```bash
godot --path .                       # joga
godot --headless --path . res://tests/TestRunner.tscn   # roda todos os testes
godot --headless --path . res://tests/TestRunner.tscn -- --suite=walkthrough   # uma suíte
```

## Estrutura

```
project.godot  export_presets.cfg  icon.svg
scenes/        Main, Game, MainMenu (cenas finas; a UI e as salas são montadas por código)
scripts/autoload/  GameManager, SaveManager, AudioManager, SceneManager, NarrativeManager,
                   InventoryManager, SettingsManager, LocalizationManager
scripts/world/     Game, Room, RoomNav (A*), Interactable, EffectRunner
scripts/player/    Player          scripts/enemies/  Caretaker, Resident
scripts/systems/   PixelArt, TileArt, GraphicsRefinement, AmbientDirector (arte e atmosfera)
scripts/ui/        HUD, diálogo, puzzles, livro (inventário/diário), memórias/cutscenes, pausa, menu, config
data/              items, documents, dialogue (memórias/cutscenes/escolhas), puzzles, chapters (5 JSON)
tests/             15 suítes automatizadas (última contagem documentada: **11.111 verificações OK, 0 falhas**; requer reexecução na revisão atual) + roteiro de QA
docs/              GDD, TECHNICAL_DESIGN, NARRATIVE_BIBLE, ENDINGS, ASSET_LICENSES, GRAPHICS_REFINEMENT, CAMPAIGN_IMPLEMENTATION, TEST_PLAN
tools/             capturas de tela (ShotRunner)
.github/workflows/windows-portable.yml
```

## Build Windows portable e Release

O workflow `Windows Portable` está configurado para a execução manual, pushes na `main` e tags `v*`. Ele baixa o Godot 4.4.1 e os export templates da fonte oficial (SHA-512 verificado), importa, roda os testes, exporta (`Orfanato.exe` com PCK embutido), monta o ZIP portable, executa um smoke test do EXE e publica o artefato. A configuração não substitui a verificação de uma execução concluída; consulte o histórico de Actions antes de distribuir. Em tags `v*` cria a GitHub Release com o ZIP e o checksum SHA-256.

- Manual: *Actions → Windows Portable → Run workflow*.
- Release: `git tag v2.0.0 && git push origin v2.0.0`.

## Licença

Código: MIT (`LICENSE`). Conteúdo (texto, arte e áudio procedurais): criado originalmente para este projeto.

## Campanha de 100 capítulos
O menu inicial tem **História original** (os 5 capítulos e os 4 finais) e **Campanha completa** (Sessões 1 → 11). A campanha jogável percorre as Sessões 2–11: **100 capítulos**, com passagem automática entre sessões e desfecho na Sessão 11. As Sessões 3–11 adicionam 90 áreas procedurais orientadas por dados. Consulte `docs/campanha/`, `docs/CAMPAIGN_IMPLEMENTATION.md` e `docs/PROGRESSO_CAMPANHA.md`.

## Estado de validação (revisão técnica)

A contagem de 11.111 verificações e o smoke test citados acima são resultados históricos documentados pelo projeto, não uma garantia de que a revisão atual passou. A campanha possui 100 registros no catálogo, mas a qualidade de cada capítulo ainda exige avaliação humana. Consulte STATUS.md, docs/CAMPANHA_AUDITORIA.md e docs/TEST_PLAN.md para as pendências de validação.
