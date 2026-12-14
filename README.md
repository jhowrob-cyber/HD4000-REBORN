# HD 4000 REBORN 2.0 — Beta 1.1

Launcher Windows nativo em C++ para capturar uma janela de jogo, redimensionar e apresentar a imagem em uma saída sem bordas. O projeto inclui captura WGC com fallback GDI, shaders experimentais de Frame Generation e uma interface Win32 leve.

**Feito por [jhowrob](https://github.com/jhowrob-cyber)** · [Código-fonte](https://github.com/jhowrob-cyber/HD4000-REBORN) · [Baixar a versão compilada](https://github.com/jhowrob-cyber/HD4000-REBORN/releases/latest)

> O repositório é privado no momento. A página e os downloads só podem ser acessados por você e pelos colaboradores autorizados. Para liberar o download ao público, o repositório precisa ser tornado público.

## O que o programa faz no PC

1. Enumera janelas de jogo visíveis e captura a janela escolhida usando **Windows Graphics Capture (WGC)**. Se WGC não iniciar, o modo automático tenta **GDI**; também é possível selecionar GDI manualmente.
2. Envia os quadros capturados ao pipeline existente em **Direct3D 11**. Os shaders aplicam o perfil espacial selecionado e podem gerar quadros intermediários quando Frame Generation está ligado.
3. Apresenta o resultado em uma janela sem bordas, click-through, dimensionável até o monitor selecionado. O launcher e o Safe Exit (`Ctrl` + `Alt` + `Esc`) permanecem disponíveis.

O launcher não injeta código no jogo, não altera os arquivos do jogo e não muda parâmetros do driver. Captura, cópia, shaders e apresentação consomem recursos do PC e o resultado depende do jogo, do backend e do driver. Frame Generation pode aumentar a fluidez visual, mas não aumenta o FPS nativo que o jogo renderiza e não garante menor latência. Latência fim a fim ainda não é medida pelo runtime.

O FPS nativo, o FPS de saída e o estado do hardware aparecem somente quando o runtime ou ETW consegue medi-los. Se a fonte não estiver disponível, a interface mostra `N/D`; não substitui valores por estimativas.

### Driver Toolkit e WebGPU

- **DRIVERS HD 4000 PERFORMANCE** abre o seletor para um pacote de driver escolhido pelo usuário. O pacote de driver não está incluído no download do launcher. A instalação pede confirmação e pode solicitar elevação; faça backup e só instale pacotes cuja origem você confia. LLVMpipe/Lavapipe são renderizadores de software e usam CPU.
- **ABRIR NAVEGADOR WEBGPU** e **TESTAR WEBGPU** usam o Brave com perfil e flags experimentais separados. O Brave precisa estar instalado; o launcher não altera as configurações globais do navegador. O teste abre [webgpureport.org](https://webgpureport.org/), que envia um relatório anônimo das capacidades do navegador.

## Capturas reais

Interface Beta 1.1 em execução:

![Painel do HD 4000 REBORN Beta 1.1](VALIDACAO/interface-principal.jpg)

Teste com Netherworld Covenant no menu. O HUD da captura registrou fonte de 30 FPS, geração de aproximadamente 30 FPS e saída de 60 FPS. O FPS DXGI nativo aparece como `N/D`; esta imagem não representa uma medição de gameplay:

![Netherworld Covenant com WGC e Frame Generation](VALIDACAO/netherworld-wgc-beta1.1.jpg)

## Captura versus saída: dados registrados

As dez linhas de `Compilado/capture-gdi.csv` registram dez intervalos de aproximadamente cinco segundos, backend WGC, limite de 60 FPS e saída 1366 × 768. A média observada foi **26,3 FPS capturados** e **52,7 FPS apresentados**; os registros somam **zero quadros perdidos e zero repetidos**. O gráfico compara a entrada e a saída medidas durante o uso do programa; **não é um benchmark comparando o jogo sem e com o programa**.

![Gráfico dos FPS capturados e apresentados em dez registros WGC](docs/fps-captura-vs-saida.svg)

O relatório de validação descreve também o reteste de Netherworld Covenant: cerca de 30 FPS de fonte e cerca de 60 FPS de saída no menu do jogo. A compilação atual não dispõe de uma rodada de FPS nativo, na mesma cena, sem o programa para uma comparação independente.

## Baixar e executar

Baixe o ZIP **HD4000-REBORN-Beta1.1-Compilado.zip** na página de [releases](https://github.com/jhowrob-cyber/HD4000-REBORN/releases/latest), extraia tudo para uma pasta e execute `HD4000-REBORN.exe`. Mantenha o executável junto com banner, shaders, scripts e demais arquivos do pacote.

Requisitos: Windows 10/11 x64, driver gráfico compatível com Direct3D 11. O Brave é opcional e necessário apenas para os botões WebGPU. A interface funciona a partir de 800 × 600; a captura de jogo exige uma janela visível compatível.

## Como compilar no Visual Studio

![Tutorial ilustrado para compilar no Windows com MSVC](docs/compilar-projeto.svg)

Veja o passo a passo em [docs/COMPILAR.md](docs/COMPILAR.md). O script oficial do projeto é `Upscaler/COMPILAR-2.0.bat` e usa MSVC x64, Windows SDK e `rc.exe` para compilar o recurso do ícone.

## Segurança, limites e créditos

- Projeto independente, sem vínculo oficial com a Intel.
- Não instala nem altera drivers automaticamente; o pacote de driver é externo e exige confirmação separada.
- Safe Exit: `Ctrl` + `Alt` + `Esc`. Alternância WGC/GDI durante a captura: `Ctrl` + `B`.
- Créditos e validações: [CHANGELOG](CHANGELOG-BETA1.1.md) e [RESULTADOS-TESTE](RESULTADOS-TESTE-BETA1.1.md).
- Agradecimento especial ao ChatGPT — OpenAI pela colaboração técnica.
- C++/WinRT usado pelo projeto: [repositório](https://github.com/microsoft/cppwinrt), licença [MIT](https://github.com/microsoft/cppwinrt/blob/master/LICENSE). Win32, WIC, Direct3D 11, DXGI, D3DCompiler e WGC são APIs do Windows SDK.

