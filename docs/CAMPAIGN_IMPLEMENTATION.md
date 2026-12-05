# Implementação da campanha de 100 capítulos

## Estado

As Sessões 2–11 (100 capítulos) estão carregadas pelo jogo. A história original permanece separada e contém cinco capítulos. As Sessões 3–11 adicionam 90 capítulos com uma área de jogo por capítulo.

## Conteúdo gerado

- 90 salas navegáveis novas, construídas com grade, colisões, luz, decoração e temas existentes.
- Objetivos específicos do catálogo, saídas condicionadas e transições automáticas entre as sessões.
- Puzzles nos formatos código, ordenação e toggles; capítulos sem puzzle no catálogo usam uma tarefa de três sinalizadores.
- Documentos de pista e relatórios por capítulo, recursos de sobrevivência, esconderijos, ameaças e elementos contextuais, como fumaça, câmera e objetos empurráveis.
- Memórias em pontos de chegada e no desfecho; seis evoluções desbloqueadas em marcos definidos.
- A Sessão 11 termina na escolha do Projeto, preservando as quatro rotas de finalização existentes e os requisitos para o final secreto.

## Ferramentas de manutenção

- tools/build_campaign_full.js gera os arquivos JSON das Sessões 3–11 a partir de data/campaign/campaign.json.
- tools/repair_campaign_data.js aplica as regras estruturais adicionais, incluindo retorno seguro e ordenação não trivial nos puzzles.
- tools/sync_campaign_docs.js atualiza as fichas de sessão e o relatório de progresso a partir do catálogo e de progress.json.

Para reconstruir a campanha, rode os scripts nessa ordem. Só marque capítulos como testados depois da bateria automatizada terminar sem falhas.

## Verificação e limites

A suíte de campanha percorre os capítulos 301–1110 e verifica carregamento, transições, conclusão de objetivos, desbloqueios e estado final. As suítes de dados, geometria, sistemas, IA, recuperação, pistas, narrativa, save, evoluções e walkthrough cobrem as integrações com os sistemas existentes. A bateria integrada executada nesta revisão concluiu com 4.938 verificações OK e zero falhas. A suíte dedicada da expansão concluiu com 2.078 verificações OK e zero falhas.

Os cenários da expansão são gerados por dados e composição procedural. Eles não equivalem a 90 fases artesanais com layout totalmente independente. É recomendável uma sessão de playtest humano para equilíbrio, legibilidade dos puzzles e ritmo narrativo. O gamepad foi validado por eventos simulados; ainda falta a verificação com um controle físico.

## Quantitativos da expansão

- Sessões 3–11: 90 capítulos e 90 salas.
- 72 puzzles novos nos três formatos suportados pelo motor.
- 18 capítulos com tarefa de três sinalizadores quando o catálogo não especifica puzzle.
- 360 documentos novos e 10 memórias adicionais.
- Total do projeto: 105 capítulos carregados (cinco da história original e 100 da campanha). A campanha estendida usa 106 salas nas Sessões 2–11; somadas às 21 salas da história original, são 127 salas no projeto.