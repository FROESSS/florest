# STATUS (atualizado a cada etapa)

Base de código: v2.0.0 declarada no projeto. Esta página contém histórico de etapas anteriores; os resultados de testes nela registrados são históricos e não substituem uma execução atual. A validação da revisão corrente deve ser feita com `godot --headless --path . res://tests/TestRunner.tscn`.

## Etapas
- [x] E1 Diagnóstico (ver histórico da conversa)
- [x] E2 Fundamentos: estados de puzzle, documentos reabríveis/inspeção, morte com retorno seguro (Recovery), save v2 (+migração v1). Testes: `tests/suite_e2.gd`
- [x] E3 Sobrevivência: estamina (18/s, exaustão, regen lenta sob perigo), ferimentos 0–3 (golpe do Morador fere; só ferimento grave + golpe = morte), kits pequeno/grande (H ou inventário), armadilhas sinalizadas, cura natural, 20 kits distribuídos. Testes: `tests/suite_e3.gd`
- [x] E4 Morador: buracos persistentes (cap 8/sala, 24 total, sem duplicar, sem cortar rotas), fuga por luz sustentada/golpe/tempo/zona/escondido, cava a cada 2ª fuga, retorno ≥18 s e ≥130 px com abertura sinalizada, intervalo encurta com mais buracos, save/load. Testes: `tests/suite_e4.gd`
- [x] E5 Visual: zonas de piso (tabuleiro/carpete/concreto), deterioração e rachaduras nas paredes, vigas/canos, teias, crescimento orgânico (tentáculos/veias) por sala, objetos soltos, props com sujeira/ferrugem e novos (mesa redonda, balcão, fogão, planta, buraco, armadilha, kit), sprites com rosto/sombreamento e caminhada/corrida de 6 quadros, Morador com mais detalhes + animação de afundar, lanterna com sombras (oclusores) e poeira. Referência de atmosfera: imagem enviada (sem copiar assets). Testes: `tests/suite_e5.gd`
- [x] E6 Narrativa e transições da história original: puzzles com pistas distribuídas, documentos e memórias; cartões de capítulo e autosave. A campanha estendida adiciona dez memórias e mantém o final secreto alcançável (23 memórias totais). Testes: `tests/suite_e6.gd`
- [x] E7 Remapeamento: 11 ações com 2 teclas, conflito/troca, Esc reservada, restaurar padrões, persistência (`[controls]` em settings.cfg) e UI. Testes: `tests/suite_e7.gd`
- [x] E8 Validação automatizada, exportação Windows 2.0.0, smoke test e ZIP portátil: concluídos. Bateria integrada: **11.111 verificações OK, zero falhas**.

## Decisões técnicas
- Morte NÃO recarrega save: preserva progresso e reposiciona Elias em ponto de recuperação (≥150 px de inimigos, ≥130 px de aberturas do Morador) — `scripts/systems/recovery.gd`; `recovery` por sala em JSON quando os spawns não bastam.
- `once` só vale para itens/baterias/escolhas; documentos, memórias e puzzles nunca são de uso único. Puzzle: `not_started→in_progress→solved|blocked`; `on_solved` roda uma vez, depois `repeat` (ou "Já resolvi isso.").
- Escolhas únicas guardam o índice em `choice_<id>` (pode ser 0: usar `flags.has`, não `has_flag`); `repeatable:true` permite reperguntar.
- Save v2: `puzzles`, `attempts`, `world`, `player`. `_migrate` converte v1.

- Tempo simulado em testes: com `Engine.time_scale=N`, delta físico = N/60 (não usar `get_physics_frames()/60` sem multiplicar).

## Problemas conhecidos
- Nenhum teste manual com jogador humano; áudio não ouvido.

## Próxima tarefa
Executar uma validação limpa com Godot 4.4.1: importação, parsing de todos os scripts, suíte completa, exportação Windows e smoke test. Corrigir qualquer falha encontrada; depois realizar playtest humano e validação com gamepad físico. Enquanto essas etapas não forem executadas, a main permanece em revisão e não deve ser declarada pronta.


## Rodada "100 capítulos" (campanha)
- [x] Fase 1 auditoria (`docs/CAMPANHA_AUDITORIA.md`) · [x] Fase 2 fichas dos 100 capítulos (`docs/campanha/sessao_XX.md`, `data/campaign/campaign.json`, gerados por `tools/gen_campaign.py` a partir de `tools/campaign_data.py` + `data/campaign/progress.json`)
- [x] Arquitetura: capítulos 1–5 = Sessão 1 (legado); Sessão N, cap. M = `N*100+M`; `NarrativeManager` carrega `data/campaign/sNN.json`; modo **História original** vs **Campanha completa** (a decisão do cap. 5 leva ao 201 via `arc1_*`); `session_end`; `peek`; objetos empurráveis; zonas de fumaça; inimigos humanos (`style`).
- [x] **Sessão 2 (201–210) implementada e TESTADA** (16 salas; geradas por `tools/gen_s02a/b/c.py` → `tools/build_s02.py` → `data/campaign/s02.json`). Estado: TESTADO (execução automatizada de ponta a ponta), não CONCLUÍDO (falta teste humano).
- [x] Evoluções (`EvolutionManager`, `data/evolutions.json`): seis habilidades com energia, recarga e efeitos colaterais; desbloqueios nos marcos 306, 407, 504, 508, 607 e 910. Sessão 2 permanece sem desbloqueios.
- [x] Sessões 3–11: 90 capítulos e 90 salas implementados por dados; percurso automatizado integrado à campanha 2–11.
- Como reconstruir/estender: atualizar o catálogo `data/campaign/campaign.json`, executar `tools/build_campaign_full.js`, corrigir/validar a geração, sincronizar fichas com `tools/sync_campaign_docs.js` e rodar a bateria completa antes de marcar progresso como testado.

## Rodada 1.3.0 — atmosfera, inteligência e gamepad
- [x] `AmbientDirector`: poeira procedural por tema, eventos sonoros posicionais limitados à sala e respeito às opções de acessibilidade.
- [x] Áudio contextual de passos por superfície (madeira, laboratório, exterior e orgânico), mantendo os mesmos raios de ruído.
- [x] Cuidadora reconhece ruídos repetidos na mesma região (janela de 5 s / 48 px) e passa a investigar mais cedo.
- [x] Remapeamento de gamepad na aba `Configurações → Controles → Controle`: botões principais/alternativos, detecção/troca de conflitos, persistência e analógico esquerdo para movimento.
- [x] Testes focados: `e7` 101 OK; `systems` 96 OK; `ai` 37 OK.
- [x] Suíte completa: 4.938 verificações OK, zero falhas; exportação Windows OK e smoke test do EXE com código 0.
- [ ] Falta validação presencial com controle físico e jogadores humanos.
- [x] Sessões 3–11 implementadas; 100 capítulos de campanha (Sessões 2–11) integrados.

## Rodada 2.0.0 — campanha completa
- [x] Sessões 3–11 adicionadas: 90 capítulos e 90 salas, usando os sistemas existentes de interação, IA, puzzles e arte procedural.
- [x] NarrativeManager carrega s02–s11; cartões de sessão salvam o progresso e avançam automaticamente.
- [x] Seis marcos de evolução implementados e testados; Sessão 2 permanece sem desbloqueios.
- [x] Percurso automatizado da expansão: 2.078 verificações OK, 0 falhas.
- [x] Bateria integrada: 11.111 verificações OK, zero falhas.
- [x] Build Windows 2.0.0 exportada; smoke test com código 0; ZIP portátil extraído e hash verificado.
- [ ] Validação humana e com gamepad físico continuam pendentes.

## Rodada 2.1 — acabamento audiovisual procedural
- [x] Passe de microdetalhes por material no piso, com semente por sala e densidade configurável; sem alterações em colisões/navmesh.
- [x] Quatro novas camadas Foley sintetizadas: metal rangendo, gotejamento de cano, rádio estático e tecido.
- [x] Diretor de atmosfera ampliado com eventos posicionais de metal, gotejamento e rádio.
- [ ] Importação, suíte automatizada e exportação Windows pendentes: computador X99-PC estava offline durante esta rodada; não declarar build 2.1 validada até executar Godot 4.4.1.


## Revisão técnica completa — dezembro de 2026

### Concluído nesta revisão remota
- [x] Auditoria estática da árvore do repositório e dos principais sistemas.
- [x] Reforço do SaveManager: validação de tipos internos, números finitos, tempo, posição, modo de campanha e nomes de slot permitidos.
- [x] Salvamento com arquivo temporário verificado, cópia de backup verificada, substituição com possibilidade de restauração e preservação do backup em caso de falha.
- [x] Testes adicionais para recuperação por backup, validação dos elementos internos e rejeição de slot inválido.
- [x] Workflow configurado para executar em pushes na main; falha explícita quando a importação do Godot retorna erro.
- [x] Limpeza de cinco arquivos Python bytecode versionados e atualização do .gitignore.
- [x] README, GDD, plano de testes e auditoria da campanha atualizados para distinguir estado documentado de validação efetiva.

### Correções adicionais feitas diretamente na main
- [x] SceneManager agora valida a existência da cena antes de iniciar a transição, verifica o retorno de `change_scene_to_file`, libera o bloqueio em caso de falha e informa sucesso/falha ao chamador.
- [x] Operações de menu, novo jogo e continuar são recusadas enquanto outra transição está ativa, evitando alteração de estado durante uma troca de cena.
- [x] SaveManager não substitui um backup recuperável por uma cópia de um save principal corrompido; a cópia de backup só é atualizada quando o principal passa pela validação completa.
- [x] Testes de regressão adicionados para concorrência de transições e preservação de backup.
- [ ] As novas alterações e os testes ainda não foram executados no Godot; não considerar aprovados até a reexecução.

- [x] NarrativeManager agora fecha arquivos JSON corretamente, trata falha de abertura e reconstrói os catálogos do zero em cada `load_all()`, evitando entradas obsoletas em recargas.
- [x] Suíte de dados ampliada para verificar recarga determinística e estrutura/referências das condições narrativas.
\n- [x] InventoryManager rejeita IDs vazios/inexistentes e garante limite mínimo positivo para itens empilháveis; testes de regressão adicionados.
\n- [x] SaveManager valida também estamina, ferimentos, exaustão, energia/evolução selecionada e a estrutura/limites dos buracos persistentes do mundo; testes de regressão adicionados.
- [x] NarrativeManager agora rejeita raízes e registros de catálogo com tipos incorretos, valida os objetos de salas/capítulos antes de mesclá-los e registra a origem dos dados inválidos em `load_errors`; testes isolados adicionados para catálogos malformados.
- [x] IA da Cuidadora reinicia corretamente a proteção de captura ao iniciar uma nova perseguição; regressão coberta na suíte de IA.
- [x] Morador no modo bloqueador só abandona o corredor quando existe rota válida até o ruído de atração; ruídos fora da navegação não removem mais a colisão; regressão adicionada.
- [x] Game mantém o bloqueio de troca de sala até terminar fade-in e autosave, evitando que chamadas concorrentes iniciem uma segunda carga enquanto a primeira ainda finaliza.

- [x] Player rejeita dano negativo/zero e não permite iniciar cura com duração não finita/não positiva ou valor de cura inválido; saída de esconderijo tolera objeto removido.
- [x] PuzzleUI valida o esquema de cada definição antes de construir a interface (código, ordenação e interruptores), rejeita IDs duplicados e impede resolver o mesmo puzzle mais de uma vez durante a animação de sucesso.
- [x] Testes de regressão adicionados para dano inválido e definições de puzzle malformadas.
- [x] SettingsManager normaliza volumes e velocidades não finitos, limita faixas válidas e garante que correr não fique mais lento que caminhar; teste de regressão adicionado.
- [x] Validação de puzzles também exige códigos não negativos, identificadores de ordenação textuais e valores de interruptores inteiros 0/1; regressões correspondentes adicionadas.
- [x] NarrativeManager agora valida o formato e os tipos de todas as listas/limites de condições antes de avaliá-las; condições malformadas falham de forma segura em vez de provocar conversões ou iterações inválidas. Testes de regressão adicionados.
- [x] EffectRunner verifica a existência e a estrutura do puzzle antes de marcar progresso ou contar tentativas; mecanismos ausentes/malformados não alteram o save. Regressão adicionada.
- [x] NarrativeManager valida a estrutura das escolhas (prompt, opções, textos, requisitos e efeitos); EffectRunner recusa escolhas malformadas e não executa opções bloqueadas, inclusive no modo de testes. Regressões adicionadas para requisitos não atendidos e esquemas inválidos.
- [x] PuzzleUI exige tipos estritos para quantidade de dígitos, solução numérica, IDs/rótulos de ordenação e rótulos/valores de interruptores; a auditoria estática das 85 definições do jogo-base e da expansão não encontrou incompatibilidades. Testes de regressão adicionados.
- [x] NarrativeManager rejeita campos desconhecidos em condições, preserva limites numéricos fracionários sem truncamento e EffectRunner não abre escolhas quando todas as opções estão bloqueadas. Auditoria estática de 116 objetos `requires`: nenhum campo desconhecido. Testes de regressão adicionados; o validador de dados também verifica requisitos das escolhas.
- [x] SettingsManager rejeita códigos de tecla negativos/inválidos e valores fracionários em configurações persistidas de teclado e gamepad; entradas corrompidas restauram os mapeamentos padrão. Testes de regressão adicionados.
- [x] EvolutionManager valida o schema de cada evolução antes de carregá-la, desbloqueá-la ou usá-la; energia não finita ou persistida com tipo inválido recebe valor seguro. Testes de regressão adicionados para as seis definições, campos incorretos e energia inválida.
- [x] EffectRunner registra efeitos com entradas não-objeto, rejeita condicionais com estrutura inválida antes de executá-las e protege a seleção do final contra índices negativos/fora dos limites; testes de regressão adicionados para os limites da escolha final.
- [x] EffectRunner rejeita objetos de interação inválidos, portas/efeitos malformados e gatilhos com efeitos fora do formato de lista antes de gravar flags; testes de regressão adicionados.
- [x] Suite de dados valida os campos `effects`, `requires` e `door` dos objetos sem acessar chaves ausentes, e confirma que destinos e spawns referenciados existem.
- [x] Auditoria dos eventos de sala: gatilhos, condições, retângulos, IDs únicos, barreiras dinâmicas, zonas de efeito e configurações de inimigos (spawn, zona de caça, patrulhas e aberturas) agora têm verificações automatizadas de estrutura e limites. Auditoria estática de 17 gatilhos, 4 barreiras, 7 zonas e 92 inimigos não encontrou coordenadas fora das salas; quatro inimigos do tipo hunter usam zona de caça em vez de tile inicial, conforme o comportamento previsto.
- [x] Validação de saves impede restaurar buracos persistentes sobre spawns, pontos de recuperação, aberturas dos inimigos, blocos, barreiras ou objetos fixos; teste de regressão cobre a proteção de spawn. A validação do save continua sendo uma verificação estrutural, sem substituir a validação de conectividade em runtime.
- [x] Auditoria de dados narrativos ampliada: valida recursivamente efeitos de puzzles e condicionais, requisitos de destino/spawn em portas, coordenadas de ruído/observação e valores numéricos usados por bateria, espera e tremor.
- [x] Suíte de dados ampliada para validar dimensões e spawns das salas, retângulos de blocos/barreiras/zonas de efeito e posições/raios/energias das luzes; auditoria estática dos 127 ambientes não encontrou anomalias nesses campos.
\n### Auditoria estática dos dados da campanha
- [x] Os dez arquivos de Sessões 2–11 e o catálogo principal são JSON válido; os 100 capítulos da expansão têm metadados correspondentes, sem IDs repetidos ou referências de progressão quebradas (o marcador final `fim` é terminal).
- [x] Os 106 ambientes da expansão têm sala inicial existente, dimensões/spawns válidos e 1.007 objetos com posições dentro dos limites declarados.
- [x] As 85 definições de puzzles do jogo-base e da expansão passam a validação estática de estrutura, tipos e soluções.
- [ ] Esta auditoria de dados não substitui o carregamento pelo Godot nem a execução da campanha; ambos continuam pendentes.

### Bloqueios para declarar a reformulação concluída
- [ ] Executar Godot 4.4.1 em ambiente limpo e corrigir erros de parsing/importação e testes.
- [ ] Verificar execução real do GitHub Actions. Não há execução recente disponível na consulta atual.
- [ ] Revisar e testar a campanha completa em execução real e com jogadores.
- [ ] Finalizar direção artística e animações; a arte atual continua procedural.
- [ ] Finalizar trilha, efeitos e avaliação humana do áudio.
- [ ] Validar gamepad físico, acessibilidade e diferentes resoluções.
- [ ] Fazer profiling, otimização, exportação Windows e smoke test em hardware real.

**Limitação operacional:** o computador X99-PC conectado ao Desktop Commander estava offline durante esta revisão. As alterações foram feitas pela integração GitHub; não foi possível executar Godot, abrir o jogo, renderizar capturas, ouvir o áudio ou fazer playtest. Portanto, a reformulação completa permanece em andamento e não deve ser marcada como pronta.

### Navegação de inimigos — revisão adicional
- [x] RoomNav rejeita origens e destinos fora dos limites da sala antes de procurar células livres; destinos externos não são mais projetados implicitamente para uma célula próxima da borda.
- [x] Suíte de IA ampliada com regressões para origem externa, destino externo distante e destino além da borda direita.
- [ ] Ainda é necessária execução no Godot para confirmar parsing e comportamento A* em runtime; a alteração não foi validada por execução nesta sessão.

### Navegação e colisões — testes adicionais
- [x] Suíte de IA verifica que uma grade livre permite rota e que uma barreira sólida contínua impede o caminho após reconstrução do A*.
- [x] Verificado também que coordenadas fora da grade continuam tratadas como sólidas.
- [ ] Recuperação de inimigos presos por colisões físicas ainda requer validação em execução no Godot; não foi declarada como aprovada.

### Persistência integrada de estado do mundo — revisão adicional
- [x] SaveManager valida os subsistemas aninhados do mundo antes de aplicá-los: posições de objetos empurráveis vinculadas a objetos reais e limites da sala, contador de fugas do Morador por sala compatível e contador de mortes.
- [x] GameManager reinicia o contador de mortes em novo jogo e restaura o valor persistido ao carregar um save.
- [x] Testes de regressão adicionados para estados inválidos/validos de objetos empurrados, registro de fugas, mortes e restauração de barreira dinâmica após carregar uma flag narrativa.
- [ ] Os testes novos ainda dependem de execução no Godot 4.4.1; validação estática do código não substitui a execução.

### Colisão física das aberturas do Morador
- [x] Camada física dedicada às aberturas persistentes: Elias continua impedido de caminhar sobre os buracos, mas Cuidadora/Morador não colidem com a abertura; o Morador pode emergir sem nascer dentro de uma colisão sólida.
- [x] Testes de regressão adicionados para a camada física do buraco, máscara do jogador e máscara do Morador.
- [ ] A interação física precisa ser confirmada na execução do Godot 4.4.1; os testes foram adicionados, mas ainda não executados.

### Revalidação de buracos persistidos
- [x] Room agora reconstrói primeiro paredes, objetos e barreiras; depois restaura buracos individualmente através das mesmas regras de conectividade usadas na escavação.
- [x] Registros antigos, inválidos ou que cortariam rotas são ignorados e removidos do estado em memória, sem bloquear a sala.
- [x] Teste de regressão cobre uma abertura que isolaria o corredor do refeitório e confirma que os spawns continuam conectados.
- [ ] A nova restauração ainda precisa ser executada no Godot 4.4.1 para validação de runtime.

- [x] Novo jogo limpa também estado residual de sessão, multiplicador de velocidade da IA, posição pendente, contadores e dados auxiliares usados pelos testes.
- [x] Modelo de persistência documentado: estados momentâneos das máquinas de IA reiniciam ao reconstruir a sala; contador de fugas do Morador, buracos e posições de objetos empurrados são persistidos.

### Recuperação após captura e autosave
- [x] Game agora aplica e persiste a recuperação do jogador capturado antes de reconstruir a sala; o autosave não registra estamina/ferimento anteriores à morte.
- [x] A ordem evita que o `_exit_tree()` adiado do jogador antigo sobrescreva o estado recuperado do novo jogador.
- [x] Regressões adicionadas para conteúdo do autosave e estado global após a destruição do jogador antigo.
- [ ] Execução dos testes no Godot 4.4.1 ainda pendente.

### Sincronização de atributos em transições de sala
- [x] Game sincroniza estamina, ferimentos e exaustão do Player ativo antes de enfileirar a sala antiga para destruição; o novo Player não inicia com dados de até um segundo atrás.
- [x] Teste de regressão usa transição real entre salas e confere os três atributos no novo Player.
- [ ] Execução no Godot 4.4.1 pendente.

### Integridade dos objetos empurráveis
- [x] Suíte de dados agora valida o tipo de `push`, a presença de `push_target`, coordenadas inteiras, flag associada e limites do destino.
- [x] Auditoria estática dos 127 ambientes encontrou 14 objetos empurráveis, todos com destino e flag válidos; nenhum `push_target` órfão ou malformado.
- [ ] A interação física e a progressão desses objetos ainda dependem do teste executado no Godot e de playtest.

### Proteção do catálogo de áudio
- [x] AudioManager rejeita nomes fora de `SOUND_NAMES` antes de criar players ou substituir ambiente/música; chamadas posicionais inválidas não criam nós sem stream.
- [x] Testes de regressão adicionados para stream inexistente, reprodução posicional e preservação do ambiente atual.
- [ ] Reprodução e mixagem continuam exigindo escuta real; o teste automatizado verifica apenas integridade de recursos e fluxo.

### Integridade das referências de áudio
- [x] Suíte de dados verifica nomes de sons usados por efeitos narrativos, cutscenes e ambientes contra `AudioManager.SOUND_NAMES`.
- [x] Auditoria estática de 256 referências em capítulos, diálogos e sessões 2–11 encontrou 14 sons distintos, todos presentes no catálogo; zero referências desconhecidas.
- [ ] A validação automatizada não substitui a escuta do mix, volumes e transições em execução.

### Cooldown persistente do Morador
- [x] O tempo restante da proteção mínima de 18 s após uma fuga agora é salvo e restaurado; salvar, trocar de sala ou sair da zona não zera o cooldown negativo.
- [x] SaveManager valida o cooldown como número finito entre 0 e 18 s; o estado transitório da IA continua reiniciando ao reconstruir a sala.
- [x] Testes adicionados para cooldown inválido/acima do limite e restauração do tempo restante após save/load.
- [ ] Execução no Godot 4.4.1 pendente.

### Pipeline Windows — integridade do manifesto
- [x] Workflow agora exige uma linha SHA-512 correspondente a cada pacote oficial do Godot antes de comparar o hash; ausência da entrada falha explicitamente.
- [ ] O workflow está ativo, mas ainda não há execução registrada para a main atual; a alteração precisa ser confirmada em uma execução real.
