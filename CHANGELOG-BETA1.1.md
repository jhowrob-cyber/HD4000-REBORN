# Changelog — Beta 1.1

## Integração de drivers e WebGPU

- Adicionado o botão **DRIVERS HD 4000 PERFORMANCE** na tela Driver Toolkit. Ele permite localizar `CHEFIM-HD4000-INSTALAR.bat`, verifica os arquivos essenciais do pacote Ivy Bridge Enhanced/Mesa e só abre o instalador após confirmação explícita e UAC.
- A interface avisa que LLVMpipe/Lavapipe renderizam por software usando CPU e não aceleram a HD 4000. Também informa sobre INF modificado, assinatura de teste e reinicialização. Nenhum driver foi instalado nesta alteração.
- Adicionado **ABRIR NAVEGADOR WEBGPU** em Jogos e Perfis. Ele usa o teste existente com perfil separado do Brave, informa que o Brave precisa estar instalado e avisa que a compatibilidade varia por jogo/driver.
- Acrescentado o botão **TESTAR WEBGPU** ao lado do navegador; ele abre `https://webgpureport.org/` usando o mesmo perfil isolado e as flags WebGPU/D3D11. A confirmação explica que o site envia relatório anônimo das capacidades do navegador.
- O motor DX11 e seus parâmetros não foram alterados.

## Interfaces selecionáveis

- Adicionada em Ajustes a escolha entre Clássica 2.0 e Cockpit 3.0, cada uma com miniatura própria. A aplicação acontece na hora e fica persistida em `%LOCALAPPDATA%\HD4000-REBORN\launcher.ini`.
- Cockpit 3.0 usa cabeçalho compacto e navegação horizontal; o seletor nativo da janela do jogo é reposicionado junto com o layout.

## Interface nativa

- Reconstruído o launcher Win32 com banner, navegação lateral, cards de FPS, gráfico, perfis, controles do motor e rodapé de hardware.
- Banner limpo carregado via WIC: removida a etiqueta antiga de versão e os controles que estavam impressos na própria imagem. O arquivo de arte fica separado no pacote; o ícone original do executável foi preservado.
- Janela agora usa moldura nativa redimensionável do Windows, começa em 1280 × 700 de área útil e define mínimo de 800 × 600. Minimize, maximize/restaure e feche pela barra do sistema; o cabeçalho pode ser arrastado.
- Melhorada a interpolação do banner ao adaptar a imagem à janela.
- Seletor de jogo e atualização redesenhados para combinar com o tema escuro e azul.
- Corrigida a lista suspensa do seletor: ativado Common Controls v6 pelo manifesto, removida a opção incompatível `CBS_NOINTEGRALHEIGHT` e definidos cinco itens visíveis com altura legível. A seta agora abre um menu funcional.
- Criadas páginas para Jogos e Perfis, Performance, Driver Toolkit, Monitor, Ajustes, Shader Cache, Logs e Diagnósticos e Sobre.
- Alt + F4 continua fechando o launcher. Ctrl + Alt + Esc continua como Safe Exit da captura.

## Dados e componentes preservados

- Mantidos `LaunchConfig`, o ciclo do motor em `Capture.cpp`, `sample()`/`finish()`, captura WGC com fallback GDI, shaders, modo Quality, perfis por executável e controles existentes.
- Mantidos Driver Toolkit, monitor térmico, diretório de diagnósticos e backups do projeto. Nenhum parâmetro do driver ou chave do Registro foi alterado.
- Métricas sem fonte de dados real continuam como `N/D`; não foi adicionado histórico fictício.
- A compilação continua usando WIC (`windowscodecs.lib`) para carregar o banner.

## Refinamentos após a primeira captura

- Corrigida a moldura da janela: agora usa controles nativos para minimizar, maximizar/restaurar e fechar, com redimensionamento pelas bordas e mínimo configurado de 800 × 600.
- Aplicada interpolação HALFTONE ao banner e removido um controle estático que deixava artefato no canto superior.
- Trocados os caracteres de ícone sujeitos a falhas de fonte por desenhos vetoriais GDI no menu lateral, nos cards de métricas e no rodapé.
- Seletor de janela e seus botões redesenhados no mesmo tema azul escuro.
- Validação visual do seletor corrigido: popup real de 260 × 132 px com cinco itens. Captura em `VALIDACAO/seletor-janelas-aberto.jpg`; nenhum jogo estava aberto para teste de captura.
- Corrigida a reversão automática do modo sem bordas após 5 segundos sem quadros novos. Cenas paradas e backends que não notificam quadros repetidos agora mantêm a saída fullscreen até o atalho de alternância ou o Safe Exit.
- Corrigida a inicialização do WGC no launcher: a thread já estava em COM STA, mas a captura tentava mudá-la para MTA, provocando rejeição e fallback para GDI. Agora o WGC usa o apartamento STA existente.
- O seletor de backend identifica claramente o padrão automático (`AUTO: WGC → GDI`) e o modo forçado (`GDI (Manual)`). Ctrl+B continua alternando o backend durante a captura.
- Reteste com Netherworld Covenant: WGC aceitou cerca de 30 quadros/s, saída apresentou cerca de 60 FPS e os logs registraram zero quadros repetidos ou perdidos; captura encerrada com Safe Exit sem fechar o jogo.
- WGC deixa de incluir o cursor nos quadros capturados, quando a propriedade estiver disponível no Windows. O ponteiro normal e os controles do mouse são preservados; o usuário confirmou que a duplicação desapareceu.


## Teste WebGPU pelo site

A aba Jogos e Perfis inclui o botão **TESTAR WEBGPU**, que abre https://webgpureport.org/ no Brave isolado com as flags experimentais existentes. O launcher avisa que o site envia um relatório anônimo das capacidades do navegador. O botão **ABRIR NAVEGADOR WEBGPU** continua abrindo brave://gpu. O Brave precisa estar instalado.


## Crédito do desenvolvedor

- Padronizado o crédito exibido no launcher e nos documentos para **jhowrob**. Perfil GitHub: https://github.com/jhowrob-cyber. Repositório: https://github.com/jhowrob-cyber/HD4000-REBORN.

