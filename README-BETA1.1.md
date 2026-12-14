# HD 4000 REBORN 2.0 — Beta 1.1

Interface Win32 nativa. O motor de captura e os componentes de Frame Generation existentes foram mantidos.

## Executável

- `Upscaler/HD4000-REBORN.exe` — versão x64 compilada com Visual Studio Community 2026 / MSVC 19.52.37032.
- Compile novamente em Windows com Windows SDK e MSVC usando `Upscaler/COMPILAR-2.0.bat`.
- Mantenha banner, shaders e scripts junto do executável dentro do pacote.
- O ícone original `Upscaler/Reborn.ico` foi preservado.

## Janela e interface

A janela inicia com área útil de 1280 × 700, pode ser redimensionada pelas bordas e tem tamanho mínimo de 800 × 600. A barra nativa do Windows oferece minimizar, maximizar/restaurar e fechar; o cabeçalho também pode ser arrastado. O banner PNG separado não contém o selo de versão antigo nem os símbolos de controle da janela. O layout escala com o tamanho disponível.

Na página **Ajustes**, o usuário escolhe entre **Clássica 2.0** (banner e menu lateral) e **Cockpit 3.0** (cabeçalho compacto e navegação horizontal), com mini prévias e aplicação imediata. A seleção fica salva em `%LOCALAPPDATA%\HD4000-REBORN\launcher.ini` e é restaurada na próxima abertura. O menu abre as páginas Principal, Jogos e Perfis, Performance, Driver Toolkit, Monitor, Ajustes, Shader Cache, Logs e Diagnósticos e Sobre. No painel principal, escolha uma janela de jogo detectada e atualize a lista pelo botão ao lado. A interface permite alterar resolução de saída, limite de FPS, perfil, Frame Generation, perfil adaptativo, proteção e backend. O padrão é `AUTO: WGC → GDI`; se WGC não iniciar, tenta GDI. `GDI (Manual)` força GDI. Durante a captura, Ctrl+B alterna entre WGC e GDI. Tela cheia e Smart FPS ficam em Ajustes.

FPS nativo e de saída só são exibidos com amostras reais do runtime/ETW. Latência fica `N/D` pois o motor atual não mede latência end-to-end. Sem uma janela de jogo válida, as métricas ficam `N/D`.

Ctrl + Alt + Esc continua sendo o Safe Exit da captura.

## Drivers HD 4000 Performance e WebGPU

Na página **Driver Toolkit**, o botão **DRIVERS HD 4000 PERFORMANCE** permite selecionar o `CHEFIM-HD4000-INSTALAR.bat` do pacote Ivy Bridge Enhanced 2026. O launcher verifica a presença do instalador Intel, do INF e dos componentes Mesa antes de exibir um aviso e solicitar elevação pelo UAC. O driver só é instalado se o usuário confirmar também no instalador existente.

O pacote Mesa associado é experimental: LLVMpipe (OpenGL) e Lavapipe (Vulkan) são renderizadores de software que usam a CPU; eles não aceleram a HD 4000. O pacote inclui um INF modificado e pode exigir modo de assinatura de teste e reinicialização. O HD 4000 REBORN não instala nem altera o driver silenciosamente; faça backup e use o pacote somente se confiar na origem.

Em **Jogos e Perfis**, **ABRIR NAVEGADOR WEBGPU** executa `WEBGPU-TESTE.bat`, abrindo o Brave em um perfil isolado com flags WebGPU/D3D11 e `brave://gpu`. Requer que o Brave esteja instalado. O botão ao lado, **TESTAR WEBGPU**, abre `https://webgpureport.org/` no mesmo perfil isolado; a confirmação informa que o site envia um relatório anônimo dos recursos do navegador. O script aplica as flags só nessa execução e não altera a configuração global do navegador. É um caminho experimental para jogos WebGPU compatíveis; não inicia um jogo específico e não garante suporte ou desempenho na HD 4000. Mantenha `WEBGPU-TESTE.bat` ao lado do executável ou na pasta pai.

## Créditos e licenças

- Feito por **jhowrob**. Perfil: [github.com/jhowrob-cyber](https://github.com/jhowrob-cyber). Repositório: [HD4000-REBORN](https://github.com/jhowrob-cyber/HD4000-REBORN).
- Agradecimento especial ao ChatGPT — OpenAI pela colaboração técnica.
- O componente C++/WinRT usado pelo projeto é distribuído sob MIT: [repositório](https://github.com/microsoft/cppwinrt) · [licença](https://github.com/microsoft/cppwinrt/blob/master/LICENSE).
- Win32, WIC, Direct3D 11, DXGI, D3DCompiler e Windows Graphics Capture são APIs do Windows SDK.
- Projeto independente, sem vínculo oficial com a Intel.

Consulte `CHANGELOG-BETA1.1.md` e `RESULTADOS-TESTE-BETA1.1.md`.

## Modo tela cheia

A opção em Ajustes abre a saída em janela sem bordas no monitor da janela selecionada. Ela permanece aberta mesmo quando não há quadros novos; use Shift+F9 para alternar durante a captura. A saída é click-through para manter o controle do mouse sobre o jogo. Ctrl+Alt+Esc encerra a captura com segurança.

WGC no launcher usa o apartamento COM STA já inicializado pelo launcher. Isso evita a rejeição da captura e a repetição de um quadro GDI antigo em jogos como Netherworld Covenant.

No WGC, o cursor é excluído do quadro capturado quando o Windows oferece essa propriedade. Assim o ponteiro real aparece uma vez só e o controle do mouse permanece com o jogo.


## Teste WebGPU pelo site

A aba Jogos e Perfis inclui o botão **TESTAR WEBGPU**, que abre https://webgpureport.org/ no Brave isolado com as flags experimentais existentes. O launcher avisa que o site envia um relatório anônimo das capacidades do navegador. O botão **ABRIR NAVEGADOR WEBGPU** continua abrindo brave://gpu. O Brave precisa estar instalado.
