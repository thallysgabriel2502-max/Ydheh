# Island Survival RPG (Godot 4.2+)

### Construção e rotação livre

No menu **Construir**, escolha fundação, parede, porta, janela, telhado, fogueira, bancada ou horta. Ao posicionar uma peça, a barra de construção oferece rotação para a esquerda/direita no passo escolhido (15°, 45° ou 90°), giro rápido de 90° e alternância entre **Encaixe** e **Livre**. O modo Livre permite posicionar a peça fora da grade; o Encaixe ajuda a alinhar as peças. A tecla **Q** também gira no passo selecionado.


Jogo 3D de sobrevivência em **primeira pessoa**, feito para Android (funciona também no PC para testes).

## Como abrir
1. Instale o **Godot 4.2 ou superior** (versão padrão, GDScript).
2. Abra o Godot > Importar > selecione `project.godot` desta pasta.
3. Aperte F5 para jogar. A cena principal é `scenes/main.tscn`.
   Todo o mundo é gerado por código (terreno, árvores, animais, interface), então não há assets externos.

## Exportar para Android
1. Editor > Gerenciar Modelos de Exportação > baixe os templates.
2. Instale JDK 17 e Android SDK (Editor > Configurações do Editor > Exportar > Android).
3. Projeto > Exportar > Adicionar > Android. Marque "Use Gradle Build" se quiser AAB.
4. O projeto já está em landscape, renderizador Mobile e com compressão ETC2/ASTC ativa.
   Para aparelhos muito fracos, troque em Configurações do Projeto > Renderização para "Compatibilidade".

## Controles (celular)
- Lado esquerdo: joystick (toque e arraste). Lado direito livre: arraste para olhar.
- Botões: ATACAR (segure ~0,6 s para ataque forte), PULO, AGIR, CORRER (liga/desliga), ABAIX. (liga/desliga).
- Barra de cima: Mochila, Fabricar, Construir, Status, Mapa, Opções. Barra de baixo: acesso rápido (6 slots).

## Controles (PC, para testar)
WASD mover, Shift correr, Ctrl agachar, Espaço pular, E agir, F atacar, 1-6 barra rápida,
I mochila, C fabricar, B construir, M mapa, J diário, Q girar peça, Esc fecha menu.
Arrastar com o mouse = olhar.

## Primeiros passos no jogo
1. Abra o caixote perto da praia. Colete fibra/frutas dos arbustos (AGIR) e pedras soltas.
2. Fabricar: martelo, machado de pedra, picareta de pedra. Corte árvores com ATACAR.
3. Construir > fogueira, depois fundação, paredes, porta e telhado (tábuas: fabrique com madeira).
4. Beba água doce nos lagos (olhe para a água e AGIR). Pesque com a vara. Cozinhe carne/peixe na fogueira.
5. Ache os 4 documentos nas ruínas para descobrir a história da ilha. Barcos liberam ilhotas.

## Estrutura
`scripts/`: game_data (itens/receitas/missões), save_system, main (mundo, clima, construção, mapa, save),
player (movimento, sobrevivência, inventário, combate, pesca, construção), hud (interface mobile),
resource_node (recursos), piece (construções), animal (IA), boat (barcos).

## Salvamento
Automático a cada 60 s, ao pausar o app e ao sair. Arquivo: `user://island_save.json`. Configurações: `user://settings.cfg`.


## Atualização de conteúdo mobile
- Mantidos o renderizador Mobile, os controles por toque, o joystick virtual e a interface adaptada a celulares.
- Adicionadas pedrinhas pequenas espalhadas pela faixa de praia; podem ser recolhidas com a interação de mão e fornecem 1–2 pedras sem picareta.
- Ampliada a fauna com raposas, cervos, esquilos, galinhas e tartarugas, além dos animais já existentes.
- Modelos dos animais receberam formas arredondadas, olhos, orelhas, patas e caudas simples, mantendo baixo custo de renderização.


## Atualização de conteúdo — arquipélago e progressão
- Adicionadas quatro ilhas temáticas navegáveis: floresta, deserto, selva e ilha cristalina/nevada, com mapa ampliado para mostrar o arquipélago.
- Adicionada água com ondulação animada, reflexos especulares e variação de cor por ângulo, usando shader leve para o renderizador Mobile.
- Adicionada uma entrada de caverna com depósitos de carvão, cobre, ouro e diamante.
- Adicionada uma fábrica/forja próxima ao ponto inicial; use-a para fabricar as novas espadas e portais.
- Novos equipamentos: espadas de pedra, cobre, ferro e diamante. Novos minérios: cobre, ouro e diamante, além do ferro e carvão existentes.
- Portais fabricáveis: Portal da Floresta, Portal do Deserto e Portal Cristalino. Fabrique na fábrica, selecione o item na mochila e use-o para viajar ao destino temático.
- Novos animais: cabra, pato, urso, papagaio e pinguim. Os animais recebem identificação com nome acima deles.
- O menu antes chamado Diário agora aparece como Status, com cartões coloridos para força, velocidade/energia, fome, sobrevivência, pesca, coleta e construção. O progresso das missões exibe recompensas e concede itens ao concluir.
- Mantidos controles de toque, joystick, botões de ação, orientação horizontal e renderizador Mobile. A geometria adicional foi mantida simples para reduzir o custo em aparelhos Android.

## Atualização visual 2 — edição de ambiente e fauna
- Os animais agora usam corpo, peito, focinho, olhos e detalhes específicos por espécie, com patas em cápsulas contínuas presas ao tronco e animação de caminhada. A malha, o posicionamento e a colisão das ilhas usam a mesma função de altura para evitar desníveis entre chão e objetos.
- O terreno usa variação procedural de granulação e relevo por shader, sem exigir arquivos de textura adicionais.
- Foram incluídas folhas de relva instanciadas em alta quantidade, com movimento de vento e paletas diferentes para floresta, deserto, selva e ilha fria. O volume visível é ajustado automaticamente pelo perfil gráfico.
- O mar recebeu ondas com normais animadas, brilho ajustável e espuma sutil. A luz solar muda de temperatura ao longo do dia e a intensidade do vento aumenta durante a chuva.
- Pequenos vaga-lumes aparecem à noite em áreas de floresta e selva.
- O perfil inicial foi definido como **Ultra realista**. Em aparelhos que aquecerem ou perderem fluidez, selecione **Semi realista alto** ou **Semi realista baixo** em Opções.
- O projeto continua usando Godot 4, renderizador Mobile, orientação horizontal e controles por toque.

> Esta edição foi validada quanto à estrutura do arquivo ZIP. Ainda precisa ser aberta e executada no Godot/Android para verificar o resultado visual e o desempenho no aparelho.
