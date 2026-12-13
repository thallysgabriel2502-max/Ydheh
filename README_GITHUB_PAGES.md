# Publicar Island Survival no GitHub Pages

Este pacote inclui o projeto Godot e uma automação para exportar o jogo como Web e publicar o resultado no GitHub Pages.

## Publicação

1. Crie um repositório no GitHub (por exemplo `island-survival`).
2. Envie **todo o conteúdo desta pasta** para a raiz do repositório, incluindo a pasta oculta `.github`.
3. No GitHub, abra **Settings → Pages** e em **Build and deployment → Source** selecione **GitHub Actions**.
4. Abra a aba **Actions**. A automação `Exportar e publicar no GitHub Pages` será iniciada após o envio para `main` ou `master`. Se necessário, use **Run workflow**.
5. Quando os dois trabalhos terminarem com sucesso, o endereço do jogo aparecerá em **Settings → Pages** e no resumo da execução.

## Importante sobre os gráficos

- O projeto original continua configurado com o renderizador **Mobile** para Android.
- Na automação Web, uma cópia temporária da configuração troca o renderizador para **Compatibility**, necessário para exportação em navegador WebGL 2. Isso não altera os arquivos do repositório nem a configuração Android.
- O jogo 3D pode ter desempenho diferente conforme navegador, GPU e aparelho. Para celular, teste primeiro no Chrome atualizado e use os perfis gráficos mais baixos se necessário.
- O fluxo usa Godot 4.2.2 e os templates de exportação fornecidos pela imagem de CI.

## Teste local

Abra o projeto no Godot 4.2.2, instale os templates de exportação correspondentes e exporte o preset **Web** para `build/index.html`.

> A exportação e a publicação precisam ser executadas pelo GitHub Actions. Este pacote contém a automação, mas não contém uma compilação Web já gerada. A primeira execução no GitHub é a validação real do build.
