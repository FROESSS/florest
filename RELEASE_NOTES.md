## O Orfanato das Coisas Perdidas v2.0.0 — campanha completa

Como jogar: extraia o ZIP portátil e execute Orfanato.exe. A campanha completa está disponível no menu inicial.

### Campanha
- As Sessões 3–11 adicionam 90 novos capítulos e 90 salas navegáveis.
- A campanha principal percorre 100 capítulos nas Sessões 2–11, além da história original de cinco capítulos.
- Cada fim de sessão exibe o cartão de encerramento, salva o progresso e avança automaticamente para a sessão seguinte.
- Os novos capítulos contêm 72 puzzles (código, ordenação e toggles), 18 objetivos de três sinalizadores, 360 documentos e 10 memórias adicionais.
- Foram integrados objetivos, recursos de sobrevivência, esconderijos, ameaças, fumaça, câmera e objetos empurráveis conforme as fichas.
- As seis evoluções desbloqueiam nos marcos 306, 407, 504, 508, 607 e 910.
- A Sessão 11 conduz à escolha final, mantendo as quatro rotas de finalização e os requisitos do final secreto.

### Sistemas e qualidade
- Remapeamento de teclado e gamepad, com alternativas, conflitos, troca de botões e persistência.
- Atmosfera procedural por sala, áudio contextual por piso e reação da Cuidadora a ruídos repetidos.
- Bateria completa executada nesta revisão: **4.938 verificações OK, zero falhas**; a suíte de expansão de campanha, executada à parte, aprovou 2.078 verificações.

### Escopo e limitações
- As 90 salas novas são construídas proceduralmente e por dados a partir dos sistemas existentes; não são fases artesanais desenhadas individualmente.
- Arte e áudio continuam procedurais, em nível de protótipo avançado.
- Não houve playtest humano nesta rodada. O gamepad passou por eventos simulados; ainda falta validação com controle físico.

---

## O Orfanato das Coisas Perdidas v1.3.0 — atmosfera, IA e controles

**Como jogar:** baixe o ZIP, extraia tudo numa pasta e execute `Orfanato.exe`. Não precisa instalar nada.

**Novidades da v1.3.0**
- **Remapeamento de gamepad:** nova aba **Controle** em Configurações → Controles, com dois botões por ação, detecção de conflitos, troca de atribuições e salvamento. Analógico esquerdo continua disponível para movimento; D-pad e botões são remapeáveis.
- **Atmosfera dinâmica:** poeira procedural por tema e eventos sonoros posicionais com intervalos variáveis. Respeita pausa, perseguição, esconderijo e a opção de reduzir distorção.
- **Áudio por superfície:** passos diferentes em madeira, piso de laboratório, cascalho e superfícies orgânicas.
- **Cuidadora mais contextual:** ruídos repetidos na mesma região em até cinco segundos aceleram a investigação.
- Versão do executável e do projeto atualizada para 1.3.0.

**Verificação desta rodada:** suíte completa: 4.938 verificações OK, 0 falhas (inclui controles 101, sistemas 96 e IA 37). Exportação Windows concluída; smoke test do EXE encerrou com código 0.

**Limitações conhecidas**
- O remapeamento do gamepad foi testado por eventos simulados; falta validar com um controle físico.
- Não houve teste manual com jogadores humanos.
- As Sessões 3–11 da campanha de 100 capítulos continuam planejadas, não implementadas.
- Arte e áudio continuam procedurais; a direção visual foi melhorada, mas ainda não equivale a arte final de estúdio.

**Conteúdo geral**
- 5 capítulos originais e 10 capítulos da Sessão 2.
- 4 finais na História original.
- Arte e áudio originais gerados proceduralmente.
- Windows 10/11 64-bit, Godot 4.4.1, renderizador Compatibility.

---

## O Orfanato das Coisas Perdidas v1.2.0 — release portátil para Windows

**Como jogar:** baixe o ZIP, extraia tudo numa pasta e execute `Orfanato.exe`. Não precisa instalar nada.

**Requisitos:** Windows 10/11 64-bit, GPU com OpenGL 3.3, ~200 MB livres.

**Novidades da v1.2.0**
- **Campanha completa:** novo modo no menu. A decisão do capítulo 5 leva à **Sessão 2 — Cinzas de um Passado**, com **10 capítulos jogáveis** (16 salas): ruínas, mata, comunicação, estrada, posto de observação, vila, cabana de Clara, casa dos desaparecidos, transmissor de emergência e entrada da cidade.
- **Fichas técnicas dos 100 capítulos** e controle de progresso honesto em `docs/` (as Sessões 3–11 estão **planejadas, não implementadas**).
- **Evoluções** (IMPULSO, RESSONÂNCIA, REFLEXO, DESCARGA, INSTINTO, RUPTURA): motor completo com energia, recarga e efeitos colaterais (ainda sem desbloqueio no jogo: começa na Sessão 3).
- Novos sistemas: objetos empurráveis, fumaça, câmeras, inimigos humanos.
- A **História original** continua exatamente como na v1.1.

**Novidades da v1.1.0**
- Morte sem perder progresso (retorno a um ponto seguro); puzzles nunca ficam trancados por cancelar/errar; documentos e gravações podem ser relidos sempre.
- Puzzles mais difíceis, com pistas espalhadas por salas e capítulos diferentes (dedutíveis).
- **Estamina**, **ferimentos** e **kits médicos**; armadilhas sinalizadas.
- **Morador**: cria buracos permanentes ao fugir, que tornam a casa mais perigosa; retorna sempre com aviso.
- Visual mais rico: pisos por cômodo, paredes deterioradas, crescimento orgânico, props detalhados, sprites melhores, sombras da lanterna.
- História expandida (origem do Projeto Lázaro, Clara, Marta, o Morador, por que o orfanato continua) e transições entre capítulos.
- **Remapeamento de teclas**.
- Saves antigos (v1) são migrados automaticamente.

**Conteúdo geral**
- 5 capítulos jogáveis e conectados (21 salas), com puzzles, documentos, memórias e escolhas persistentes.
- 4 finais (um deles secreto), com condições baseadas em exploração e escolhas.
- A Cuidadora (IA com 7 estados) e o Morador (surgimento justo com aviso).
- Salvamento em `%APPDATA%`, checkpoints automáticos, configurações de áudio/tela/acessibilidade.
- Arte e áudio 100% procedurais e originais.

**Verificação:** os testes automatizados (dados, geometria, sistemas, IA, finais, save/load e um roteiro que completa o jogo) rodam na CI antes do build; o EXE exportado passa por um smoke test no runner Windows.

**Limitações conhecidas**
- Arte procedural de nível protótipo avançado (não é arte final de estúdio).
- Não houve teste manual de jogabilidade por pessoas; o balanceamento é estimado por simulação.
- Sem gamepad; idioma apenas pt-BR. Android fica para uma etapa futura.

Controles padrão (remapeáveis): WASD/Setas mover · Shift correr · E interagir · F lanterna · Tab inventário · J diário · H kit médico · Esc pausa.