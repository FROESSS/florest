# Plano de testes

## Automatizados (`godot --headless --path . res://tests/TestRunner.tscn`)
| Suíte | O que verifica |
|---|---|
| `data` | JSON válido; recarga determinística dos catálogos; 5 capítulos; referências cruzadas de itens, documentos, memórias, puzzles, escolhas, portas/spawns, objetos empurráveis, sons, cutscenes, finais e condições narrativas |
| `geometry` | Todas as 21 salas constroem; spawns livres e alcançáveis; todo objeto interativo e esconderijo é alcançável (com/sem barreiras); saída de esconderijo livre; patrulhas e aberturas válidas |
| `systems` | Inventário (incluindo rejeição de IDs inexistentes); flags/condições; UI real dos puzzles; movimento e colisões; lanterna/bateria; esconderijo; interação real; catálogo de áudio, partículas ambientais, acessibilidade, preservação da navegação e bloqueio de transições de cena concorrentes |
| `ai` | Cuidadora: patrulha, ruído isolado/repetido, investigação, busca, visão, perseguição, captura e esconderijos; Morador: aviso, surgimento justo, luz, bloqueio/atração |
| `endings` | Tabela de condições dos 4 finais e consequências (docs/ENDINGS.md) |
| `save` | Ida e volta, tipos, backup, recuperação de arquivo corrompido, preservação de backup válido ao salvar sobre principal corrompido, validação de buracos/objetos empurrados/estado do Morador/mortes, novo jogo sem estado residual, versão futura, itens desconhecidos, configurações |
| `e2` | Estados de puzzle (cancelar/errar/sair e voltar/resolvido/bloqueado), releitura de documentos e inspeção, morte sem perder progresso, ponto de retorno seguro em todas as salas, preservação de atributos em transições de sala, save v2 e migração v1 |
| `e3` | Estamina (consumo, exaustão, recuperação, ritmo sob perigo), ferimentos 0–3, kits, cura natural, golpes do Morador, armadilhas, persistência, recuperação gravada no autosave após morte, distribuição de kits |
| `e4` | Buracos do Morador: regras de criação e restauração (sem duplicar, espaçamento, limite 8/24, conectividade), persistência/save, contador de fugas e cooldown mínimo persistidos após fuga, ao salvar IA ativa e ao sair da zona de caça, posição de objetos empurrados, barreiras após load, camadas de colisão jogador/IA, ciclo fuga→cavar→retorno justo, acúmulo, luz sustentada |
| `e5` | Acabamento visual: paleta/variação das 21 texturas de sala, ausência de props genéricos, 6 quadros de caminhada/corrida, silhuetas distintas |
| `e6` | Pistas distribuídas, dedutibilidade, nenhum documento/memória órfão (23 memórias), história gradual e transições de capítulo |
| `e7` | Remapeamento de teclado e gamepad: InputMap, conflitos/trocas, Esc, alternativas, persistência, corrupção segura, UI das duas abas e analógico esquerdo |
| `campaign` | 100 capítulos catalogados e carregados; 105 capítulos totais (5 originais + 100 de campanha); 90 salas novas para 100 capítulos da campanha; fichas e progresso sincronizados; decisão do cap. 5 → 201; Sessões 2–11 percorridas automaticamente; conclusão e cartões de sessão; puzzles/objetivos, seis marcos de evolução, finalização e requisito secreto |
| `evo` | As 6 evoluções: regras de desbloqueio por sessão, energia/recarga, efeito e efeito colateral de cada uma, aba do diário, persistência |
| `walkthrough` | Joga os 5 capítulos de ponta a ponta (6 variantes) com as interações reais, confirma portas trancadas, progresso, 10 memórias e que **os 4 finais** são alcançáveis |

O workflow (`windows-portable.yml`) está configurado para rodar essas suítes em Windows em pushes na main, execução manual e tags v*. A configuração não comprova uma execução bem-sucedida: consulte o histórico do GitHub Actions. A importação do projeto deve falhar explicitamente quando o Godot retornar código diferente de zero.

## Roteiro manual (para quem for jogar)
1. Novo jogo → mover/colidir → pegar lanterna → ligar/desligar (F) → Tab/J.
2. Esconder-se (armário) com a Cuidadora longe; com ela te vendo entrar (deve capturar).
3. Cap. I completo: desenhos → caixa de música (3142) → secretaria → fuga pelo salão.
4. Salvar (Esc) em slot; sair; Carregar; Continuar.
5. Configurações: volumes, tela cheia, escala, legendas, reduções de flashes/tremor/distorção.
6. Cap. II–V conforme `docs/NARRATIVE_BIBLE.md`; checar os 4 finais conforme `docs/ENDINGS.md`.

## Walkthrough interno (códigos e rotas)
Caixa de música `3142` · alçapão `271` (diário de Lia + legendas das escadas) · terminal `0712` (memorando, na cirurgia) · cofre `1403` (carta de inauguração, cap. I) · fusíveis: só os de número par (2 e 4) · brinquedos urso→trem→boneca→bola (lembrança + diário de Marta) · válvulas 3→1→2 (manual no reator) · prontuários na ordem do livro de matrícula (L-01, L-04, L-07, L-11).

## Limitações conhecidas
- O remapeamento do gamepad foi validado por testes simulados; ainda falta confirmação manual com um controle físico. O analógico esquerdo mantém o mapeamento padrão de movimento.
- Nenhum teste manual com jogadores humanos; balanceamento (bateria, velocidades, tempos) foi calibrado por simulação.
- Arte/áudio procedurais (nível protótipo avançado).
- O estado momentâneo das máquinas de IA reinicia ao reconstruir uma sala; o contador de fugas do Morador e os buracos escavados são persistidos. Suporte a gamepad ainda precisa de teste manual em hardware; só pt-BR.
- Em CI/headless não há avaliação perceptiva de renderização nem áudio real. O som ainda precisa ser ouvido por avaliadores humanos.
- A última contagem de 11.111 verificações é histórica e deve ser revalidada após alterações no código.
- O catálogo contém 100 capítulos da campanha estendida, mas variedade, ritmo, balanceamento e clareza de cada sessão exigem playtest humano.
- A bateria atual inclui casos automatizados para recuperação e preservação de backup, validação dos campos internos e rejeição de nomes de slot não permitidos; todos ainda precisam ser reexecutados no Godot 4.4.1 após as alterações remotas.