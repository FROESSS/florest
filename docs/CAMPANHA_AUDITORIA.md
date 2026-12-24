# Auditoria atual da campanha estendida

**Base documental:** campanha declarada com 100 capítulos catalogados em data/campaign/campaign.json, distribuídos pelas sessões 2 a 11. A presença dos registros e dos arquivos de dados não deve ser confundida com validação de qualidade narrativa, balanceamento ou playtest de cada capítulo.

## Estrutura confirmada no repositório

- data/campaign/campaign.json: catálogo com 100 capítulos.
- data/campaign/s02.json a s11.json: dados por sessão, incluindo capítulos, documentos, puzzles, memórias e cutscenes.
- docs/campanha/sessao_XX.md: fichas de planejamento e conteúdo por sessão.
- scripts/autoload/narrative_manager.gd: carregamento e integração da narrativa.
- tests/suite_campaign.gd: verificações automatizadas de catálogo, transições e percurso integrado.

## Modos de jogo

1. **História original:** campanha de cinco capítulos, preservando os quatro finais originais.
2. **Campanha completa:** continua após a decisão da Parte I e percorre as sessões 2 a 11.

A separação entre os dois modos é uma decisão intencional de compatibilidade narrativa.

## Limites da evidência

- Os dados catalogados demonstram a existência dos registros, não que todos os capítulos tenham sido avaliados por jogadores.
- Testes automatizados de transição não comprovam variedade, ritmo, clareza de objetivos ou balanceamento.
- A documentação histórica contém afirmações de fases antigas que não correspondem ao estado atual do catálogo. Este documento substitui essas afirmações antigas como referência de auditoria.
- A última contagem documentada de testes é histórica. Não há execução recente de GitHub Actions disponível para confirmar o estado atual da main.

## Próximas validações necessárias

1. Importar o projeto com Godot 4.4.1 e corrigir todos os erros e avisos relevantes.
2. Executar todas as suítes automatizadas em ambiente limpo.
3. Percorrer a campanha completa sem atalhos de teste.
4. Realizar playtest humano de cada sessão, avaliando progressão, orientação, dificuldade e repetição.
5. Verificar os quatro finais, as condições do final secreto e a migração de saves.
6. Exportar e testar o executável Windows em hardware real.

## Critério de conclusão

A campanha só deve ser considerada validada após testes automatizados reproduzíveis, playtest humano documentado e revisão narrativa das sessões. O número de capítulos no manifesto, isoladamente, não é critério de qualidade.