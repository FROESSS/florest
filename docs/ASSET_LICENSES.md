# Assets, autoria e licenças

| Tipo | Origem | Licença |
|---|---|---|
| Sprites de personagens (Elias, Clara, Cuidadora, crianças) | Desenhados proceduralmente em `scripts/systems/pixel_art.gd` (original) | MIT (projeto) |
| Morador (criatura) | Procedural em `pixel_art.gd` (original) | MIT |
| Tilesets, paredes, pisos e props | Procedurais em `scripts/systems/tile_art.gd` (original) | MIT |
| Ilustrações de memórias/cutscenes | Desenhadas por código em `scripts/ui/memory_ui.gd` (original) | MIT |
| Efeitos sonoros, ambiências e "cantigas" | **Sintetizados** em `scripts/autoload/audio_manager.gd` (ondas, ruído filtrado, envelopes). Nenhuma amostra gravada | MIT |
| Ícone | `icon.svg` desenhado para o projeto | MIT |
| Fonte | Fonte padrão embutida do Godot Engine (Open Sans, OFL 1.1) | OFL / MIT (Godot) |
| Motor | Godot Engine 4.4.1 | MIT — https://godotengine.org/license |
| Textos, roteiro, enigmas | Escritos originalmente para o projeto | MIT |

**Referências:** "Decarnation" serviu apenas de inspiração de atmosfera/perspectiva. **Nenhum** código, sprite, música, mapa ou personagem de Decarnation ou de outros jogos comerciais foi usado.

Observação honesta: a arte e o áudio são procedurais, coerentes entre si e originais, mas não equivalem a arte desenhada à mão por estúdio. Para substituir por assets externos, registre autor, fonte e licença nesta tabela.

## Referência visual (rodada de aperfeiçoamento)
A imagem de referência enviada pelo autor (cena com vegetação orgânica, pisos variados e móveis) foi usada **somente** como referência de atmosfera e composição (pisos por cômodo, objetos acumulados, crescimento orgânico sobre o cenário). Nenhum pixel, sprite ou elemento foi copiado: toda a arte nova é procedural e original (`art_fx.gd`, `tile_art.gd`, `pixel_art.gd`).

| Acabamento visual procedural adicional | scripts/systems/graphics_refinement.gd | MIT |

## Rodada de acabamento audiovisual 2.1

- `scripts/systems/art_fx.gd`: passe determinístico de microdetalhes no piso por tema (vidro/arrasto no laboratório, umidade no orgânico, folhas no exterior, poeira e marcas nos demais ambientes). O passe não altera colisões nem navegação.
- `scripts/systems/tile_art.gd`: integra o passe com densidade configurável por sala (`micro_detail`).
- `scripts/autoload/audio_manager.gd`: novos efeitos sintetizados originais `metal_creak`, `pipe_drip`, `radio_static` e `cloth_rustle`.
- `scripts/systems/ambient_director.gd`: eventos ambientais remotos de metal, gotejamento e rádio, respeitando a lógica de distância e pausa já existente.
- Não foram adicionadas gravações, bibliotecas externas ou assets de terceiros.
