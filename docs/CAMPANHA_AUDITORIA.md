# Auditoria para a campanha de 100 capítulos

**Base auditada:** v1.1.0 (`main` @ 52845f9), ~6.900 linhas de GDScript, 13 suítes (2.617 verificações), CI Windows verde.

## O que já existe e será reutilizado
Salas por dados JSON (tema, blocos, barreiras, luzes, objetos, triggers, inimigos), `EffectRunner` (efeitos/condições/puzzles com estados), Cuidadora (7 estados) e Morador (buracos persistentes), estamina/ferimentos/kits, retorno seguro após a morte, save v2, remapeamento de teclas, transições de capítulo, documentos/memórias/gravações, testes (geometria, IA, walkthrough).

## Incompatibilidades e decisões de integração
| Ponto | Problema | Decisão |
|---|---|---|
| **Os 4 finais da Sessão 1 encerram o jogo**, mas o plano coloca os 4 finais na Sessão 11 | Dois conjuntos de finais | Dois modos de novo jogo: **História original** (5 capítulos + 4 finais, exatamente como na v1.1) e **Campanha completa**, onde a decisão do cap. 5 vira a *decisão da Parte I*: registra `arc1_<final>` e leva ao cap. 201 "Depois da Explosão". Os finais definitivos da campanha ficam na Sessão 11 (PLANEJADA) |
| Cap. 201 diz "Depois da Explosão" | Só o final SILÊNCIO tem explosão | O colapso do Nível B ocorre em todos os caminhos da Parte I; a escolha altera documentos/diálogos (`arc1_*`) e a origem de Elias |
| `GameManager.chapter` é 1–5 | Insuficiente para 100 capítulos | Capítulos 1–5 = legado; Sessão N>1, capítulo M = `N*100+M` (201…1110). Save aceita qualquer capítulo existente em `chapters_db` |
| `chapters_db` fixo em 5 arquivos | Não escala | Manifesto `data/campaign/campaign.json` + arquivos por sessão (`data/campaign/sNN_*.json`) |
| Transição usa `chapter_<n>` | Chaves numéricas pequenas | Cutscenes de capítulo geradas a partir dos dados quando não houver uma explícita |
| Evoluções inexistentes | Parte 3 exige 6 sistemas reais | Autoload `EvolutionManager` + energia, recarga, efeitos colaterais, aba no diário; bloqueio de desbloqueio na Sessão 2 por teste |
| Humanos organizados, câmeras, rádio, empurrar objetos | Não existem | Novos blocos de engine: objetos empurráveis, zonas de fumaça, `peek` de câmera, estilos de inimigos humanos, puzzles de sintonia |

## Escopo honesto desta rodada
Documentação e fichas dos **100 capítulos** (PLANEJADO), arquitetura de campanha, **Sessão 2 implementada** (10 capítulos jogáveis), sistema de **evoluções** (motor + testes) e controle de progresso. As Sessões 3–11 **não** estão implementadas e constam como PLANEJADO em `docs/PROGRESSO_CAMPANHA.md`.
