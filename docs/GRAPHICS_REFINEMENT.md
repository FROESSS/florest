# Refinamento visual procedural

Esta rodada adiciona uma camada de acabamento aos gráficos existentes sem substituir a identidade visual ou alterar a lógica do jogo.

## O que mudou

- GraphicsRefinement concentra os passes adicionais de arte.
- Salas recebem variações determinísticas de superfície por tema: fibras e nós na madeira, riscos e fissuras em concreto, fragmentos no piso do laboratório, detalhes de vegetação no exterior e veios nas superfícies orgânicas.
- Paredes recebem bordas de luz, marcas de desgaste, rachaduras e pequenos detalhes de material.
- Personagens recebem variações internas de cor por material, com trama de tecido, vincos, luz na pele e mechas no cabelo.
- Props recebem acabamento orientado ao material, com desgaste em madeira e metal, realces de borda e rebites em objetos metálicos maiores.

## Compatibilidade

- Mantém viewport de 640 × 360, tiles de 16 × 16 e sprites de personagem de 32 × 32.
- Não altera colisões, navegação, posicionamento, IA, puzzles, dados de campanha ou salvamentos.
- Os detalhes são gerados por código e usam uma semente derivada da sala, do objeto e da animação. O mesmo cenário mantém o mesmo padrão visual entre execuções.
- O processamento ocorre ao gerar texturas e frames, não como um filtro executado a cada quadro do jogo.

## Intensidade

O acabamento de sala aceita detail_level em extra (padrão 1.0). Valores menores reduzem a quantidade de marcas; zero desativa o passe de sala. A geração de personagens e props usa intensidade fixa e conservadora para manter legibilidade em baixa resolução.

## Atmosfera dinâmica

`AmbientDirector` acrescenta poeira flutuante em quantidade limitada e eventos de áudio posicionais que variam por sala. A cor das partículas acompanha o tema visual; a opção de reduzir distorção desliga esse efeito. Os passos do jogador usam timbres diferentes em madeira, laboratório, exterior e superfícies orgânicas. A Cuidadora também reage mais rapidamente quando percebe ruídos repetidos na mesma região.

## Próximos passos de arte

A camada atual enriquece a arte procedural existente. Ela não substitui uma etapa futura de sprites autorais redesenhados em maior resolução, folhas de animação revisadas quadro a quadro ou direção de arte final.