# STATUS (atualizado a cada etapa)

Base: v1.0.0 publicada. Esta rodada: correção/expansão (prompt de aperfeiçoamento). Testes: `godot --headless --path . res://tests/TestRunner.tscn`.

## Etapas
- [x] E1 Diagnóstico (ver histórico da conversa)
- [x] E2 Fundamentos: estados de puzzle, documentos reabríveis/inspeção, morte com retorno seguro (Recovery), save v2 (+migração v1). Testes: `tests/suite_e2.gd`
- [x] E3 Sobrevivência: estamina (18/s, exaustão, regen lenta sob perigo), ferimentos 0–3 (golpe do Morador fere; só ferimento grave + golpe = morte), kits pequeno/grande (H ou inventário), armadilhas sinalizadas, cura natural, 20 kits distribuídos. Testes: `tests/suite_e3.gd`
- [x] E4 Morador: buracos persistentes (cap 8/sala, 24 total, sem duplicar, sem cortar rotas), fuga por luz sustentada/golpe/tempo/zona/escondido, cava a cada 2ª fuga, retorno ≥18 s e ≥130 px com abertura sinalizada, intervalo encurta com mais buracos, save/load. Testes: `tests/suite_e4.gd`
- [x] E5 Visual: zonas de piso (tabuleiro/carpete/concreto), deterioração e rachaduras nas paredes, vigas/canos, teias, crescimento orgânico (tentáculos/veias) por sala, objetos soltos, props com sujeira/ferrugem e novos (mesa redonda, balcão, fogão, planta, buraco, armadilha, kit), sprites com rosto/sombreamento e caminhada/corrida de 6 quadros, Morador com mais detalhes + animação de afundar, lanterna com sombras (oclusores) e poeira. Referência de atmosfera: imagem enviada (sem copiar assets). Testes: `tests/suite_e5.gd`
- [x] E6 Narrativa e transições: puzzles com pistas em salas diferentes (dificuldade progressiva), 12 novos documentos (3 gravações), 3 memórias novas (13 no total; secreto exige ≥10), eventos ambientais, proposta de conexão no NARRATIVE_BIBLE, transições (cartão de fim + título + descrição + som + cena própria + autosave). Testes: `tests/suite_e6.gd`
- [x] E7 Remapeamento: 11 ações com 2 teclas, conflito/troca, Esc reservada, restaurar padrões, persistência (`[controls]` em settings.cfg) e UI. Testes: `tests/suite_e7.gd`
- [ ] E8 Validação e release

## Decisões técnicas
- Morte NÃO recarrega save: preserva progresso e reposiciona Elias em ponto de recuperação (≥150 px de inimigos, ≥130 px de aberturas do Morador) — `scripts/systems/recovery.gd`; `recovery` por sala em JSON quando os spawns não bastam.
- `once` só vale para itens/baterias/escolhas; documentos, memórias e puzzles nunca são de uso único. Puzzle: `not_started→in_progress→solved|blocked`; `on_solved` roda uma vez, depois `repeat` (ou "Já resolvi isso.").
- Escolhas únicas guardam o índice em `choice_<id>` (pode ser 0: usar `flags.has`, não `has_flag`); `repeatable:true` permite reperguntar.
- Save v2: `puzzles`, `attempts`, `world`, `player`. `_migrate` converte v1.

- Tempo simulado em testes: com `Engine.time_scale=N`, delta físico = N/60 (não usar `get_physics_frames()/60` sem multiplicar).

## Problemas conhecidos
- Nenhum teste manual com jogador humano; áudio não ouvido.

## Próxima tarefa
E8: validação final, versão 1.1.0, release.


## Rodada "100 capítulos" (campanha)
- [x] Fase 1 auditoria (`docs/CAMPANHA_AUDITORIA.md`) · [x] Fase 2 fichas dos 100 capítulos (`docs/campanha/sessao_XX.md`, `data/campaign/campaign.json`, gerados por `tools/gen_campaign.py` a partir de `tools/campaign_data.py` + `data/campaign/progress.json`)
- [x] Arquitetura: capítulos 1–5 = Sessão 1 (legado); Sessão N, cap. M = `N*100+M`; `NarrativeManager` carrega `data/campaign/sNN.json`; modo **História original** vs **Campanha completa** (a decisão do cap. 5 leva ao 201 via `arc1_*`); `session_end`; `peek`; objetos empurráveis; zonas de fumaça; inimigos humanos (`style`).
- [x] **Sessão 2 (201–210) implementada e TESTADA** (16 salas; geradas por `tools/gen_s02a/b/c.py` → `tools/build_s02.py` → `data/campaign/s02.json`). Estado: TESTADO (execução automatizada de ponta a ponta), não CONCLUÍDO (falta teste humano).
- [x] Evoluções (`EvolutionManager`, `data/evolutions.json`): IMPULSO, RESSONÂNCIA, REFLEXO, DESCARGA, INSTINTO, RUPTURA — motor, energia, recarga, efeitos colaterais, aba no diário, teclas Q/R; **bloqueadas na Sessão 2** (testado). Ainda NÃO há desbloqueio no jogo (Sessão 3 é planejada).
- [ ] Sessões 3–11 (90 capítulos): PLANEJADAS (fichas prontas, nada implementado).
- Como continuar: copiar o padrão `tools/gen_s02*.py` para a Sessão 3 (`data/campaign/s03.json`, adicionar a `CAMPAIGN_FILES`), marcar `progress.json`, rodar `tools/gen_campaign.py` e `suite_campaign`.

## Rodada 1.3.0 — atmosfera, inteligência e gamepad
- [x] `AmbientDirector`: poeira procedural por tema, eventos sonoros posicionais limitados à sala e respeito às opções de acessibilidade.
- [x] Áudio contextual de passos por superfície (madeira, laboratório, exterior e orgânico), mantendo os mesmos raios de ruído.
- [x] Cuidadora reconhece ruídos repetidos na mesma região (janela de 5 s / 48 px) e passa a investigar mais cedo.
- [x] Remapeamento de gamepad na aba `Configurações → Controles → Controle`: botões principais/alternativos, detecção/troca de conflitos, persistência e analógico esquerdo para movimento.
- [x] Testes focados: `e7` 101 OK; `systems` 96 OK; `ai` 37 OK.
- [x] Suíte completa: 4.938 verificações OK, zero falhas; exportação Windows OK e smoke test do EXE com código 0.
- [ ] Falta validação presencial com controle físico e jogadores humanos.
- [ ] Sessões 3–11 (90 capítulos) continuam planejadas; não foram adicionadas nesta rodada.
