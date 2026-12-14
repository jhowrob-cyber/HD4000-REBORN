# Resultados de validação — Beta 1.1

Data: 14/12/2026 (America/Fortaleza)

## Integração de drivers e WebGPU

- Build x64 da fonte estável atualizada aprovada em VS Community 2026 / MSVC 19.52.37032.
- Conferência visual confirmou os botões de drivers e WebGPU dentro de seus painéis, sem cobrir o seletor de janela. As ações de página ficaram fora do rodapé de hardware.
- O botão de drivers abre seletor para `CHEFIM-HD4000-INSTALAR.bat`, valida arquivos Intel/Mesa essenciais e mostra aviso antes de solicitar administrador. O instalador não foi iniciado e nenhum driver/registro foi alterado.
- O pacote local encontrado contém o INF Intel e os componentes Mesa x64 esperados. LLVMpipe e Lavapipe são renderizadores CPU conforme aviso mostrado na interface.
- O botão WebGPU foi adicionado à tela Jogos e Perfis, usando o script já existente e perfil isolado do Brave. A interface informa que Brave precisa estar instalado. O browser experimental não foi iniciado durante esta validação.
- Os quatro shaders de Frame Generation ausentes no ZIP fonte desta pasta foram repostos na cópia de entrega a partir do pacote compilado Beta 1.1 correspondente, para preservar o carregamento dos shaders em runtime.

## Compilação

- **Aprovada.** Build x64 de `Capture.cpp` e `Reborn.rc` com Visual Studio Community 2026 / MSVC 19.52.37032.
- Link concluído com D3D11, DXGI, D3DCompiler, Win32, Windows App SDK/WinRT e WIC (`windowscodecs.lib`).
- Executável gerado e iniciado localmente.

## Interface em execução

- **Aprovada para abrir e renderizar.** Janela `HD 4000 REBORN 2.0 Beta 1.1`, área útil inicial 1280 × 700; captura da janela em 1282 × 732 pixels.
- Confirmados pela árvore de acessibilidade: minimizar, maximizar, restaurar e fechar; maximize/restaure, minimizar e fechar também foram exercitados.
- Janela configurada com `WS_OVERLAPPEDWINDOW`, dimensionamento pelas bordas e tamanho mínimo de 800 × 600. O layout usa escala a partir do canvas 1366 × 768.
- Seletor nativo abriu a lista em execução, exibindo cinco opções legíveis em popup de 260 × 132 px. O controle usa `CB_SETMINVISIBLE`, itens com altura definida e Common Controls v6 via manifesto; a versão anterior exibia apenas 1–2 px.
- A lista enumera janelas visíveis com área mínima. A seleção e a captura do Netherworld Covenant foram validadas na sessão descrita abaixo.
- Reteste real com `Netherworld Covenant.exe`: a falha inicial foi reproduzida. O launcher estava em COM STA, mas WGC solicitava MTA; a chamada era rejeitada, ocorria fallback para GDI e a captura repetia o mesmo quadro (cerca de 150 repetições/5 s, 0 upload novo).
- Corrigido o apartamento do WGC para STA. Na execução seguinte, WGC aceitou cerca de 30 quadros/s; a saída apresentou ~60 FPS com ~30 FPS de fonte e geração, sem repetições nem quadros perdidos nos intervalos registrados. A saída fullscreen permaneceu ativa.
- Ctrl+Alt+Esc encerrou a captura e retornou ao launcher; a janela do jogo permaneceu aberta. O teste ficou no menu do jogo, sem alterar comandos do mouse nem configurações do driver.
- Correção do cursor WGC compilada. O usuário testou a versão e confirmou que o cursor duplicado desapareceu; o ponteiro real e o controle do mouse continuaram funcionando.
- A interface agora chama o modo inicial de `AUTO: WGC → GDI`; `Ctrl+B` continua alternando manualmente WGC/GDI durante a captura. O modo alternativo aparece como `GDI (Manual)`.
- Banner PNG de 2170 × 333 px carregado por WIC e exibido sem a etiqueta antiga nem símbolos de janela embutidos. `Reborn.ico` mantido no executável.
- Adaptador identificado por DXGI: Intel(R) HD Graphics 4000; versão do driver `N/D` nesta consulta.
- FPS nativo fica `N/D` se ETW não fornecer amostras, e latência fica `N/D` pois o motor não mede latência fim a fim; nenhum valor é inventado.

Capturas: `VALIDACAO/interface-principal.jpg`, `VALIDACAO/seletor-janelas-aberto.jpg` e `VALIDACAO/netherworld-wgc-beta1.1.jpg`.

## Limites desta rodada

- ETW não conseguiu iniciar a sessão nativa (erro 5/acesso negado) e o FPS nativo permaneceu `N/D`; FPS de fonte e saída vieram das medições WGC/runtime.
- Foi testado o menu de Netherworld Covenant; gameplay e mudança de cenas ainda não foram testados.
- Crédito `jhowrob` associado ao perfil [github.com/jhowrob-cyber](https://github.com/jhowrob-cyber); endereço do perfil fornecido pelo usuário.
- Nenhum parâmetro do driver, chave de Registro ou arquivo de backup foi alterado.

## Revisão de janela e layout

- Captura atual da janela em execução: 1282 × 732 px (área útil inicial 1280 × 700).
- Os controles nativos Minimizar, Maximizar, Restaurar e Fechar foram verificados; comandos de minimizar, maximizar/restaurar e fechar foram exercitados.
- O layout foi ajustado para acompanhar o tamanho da área útil; o tamanho mínimo está definido em 800 × 600 px no tratamento `WM_GETMINMAXINFO`.
- O seletor foi recompilado e testado: popup com cinco itens visíveis. Captura em `VALIDACAO/seletor-janelas-aberto.jpg`.
- Modo sem bordas: não reverte mais após cinco segundos sem quadros novos. Testado com o Netherworld Covenant em saída 1366 × 768.
- WGC em STA: confirmado com janela do Netherworld Covenant. Fonte ~30 FPS, saída ~60 FPS, geração ~30 FPS no HUD e zero repetidos/perdidos no CSV; Safe Exit retornou ao launcher e preservou a janela do jogo.


## Teste WebGPU pelo site

A aba Jogos e Perfis inclui o botão **TESTAR WEBGPU**, que abre https://webgpureport.org/ no Brave isolado com as flags experimentais existentes. O launcher avisa que o site envia um relatório anônimo das capacidades do navegador. O botão **ABRIR NAVEGADOR WEBGPU** continua abrindo brave://gpu. O Brave precisa estar instalado.

## Verificação da inclusão do botão TESTAR WEBGPU

- MSVC x64 recompilou o executável após a alteração sem erros.
- Validado no código: o botão aponta para `https://webgpureport.org/`, passa o destino como argumento ao `WEBGPU-TESTE.bat` e usa o perfil Brave isolado com as mesmas flags experimentais.
- Validado no script: execução manual continua confirmando antes de abrir `brave://gpu`; chamada pelo launcher usa o destino confirmado na interface. Se Brave não estiver instalado, o script exibe instrução para instalar.
- O botão não foi acionado durante esta validação para evitar enviar o relatório anônimo ao site sem uma ação do usuário.
- Captura visual desta revisão não foi obtida: o launcher permaneceu em execução, mas o controle de janelas do ambiente não o expôs para captura. Os screenshots existentes deste projeto documentam a interface antes desta pequena alteração.

## Escolha de interface

- MSVC x64 compilou o launcher com as duas variantes e mini prévias na página Ajustes.
- O layout padrão continua Clássica 2.0. Cockpit 3.0 usa navegação superior, painel de captura à esquerda, métricas/gráfico no centro e controles à direita.
- A escolha é persistida em `%LOCALAPPDATA%\HD4000-REBORN\launcher.ini`; o combo de janelas e o botão atualizar mudam de posição ao alternar o layout.
- Inicialização do executável verificada: processo responsivo. A ferramenta de captura do ambiente não listou a janela do launcher; por isso, interação visual com os botões e screenshot real desta revisão não puderam ser confirmados aqui.