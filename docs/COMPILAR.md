# Como compilar o HD 4000 REBORN no Windows

## Requisitos

- Windows 10/11 x64.
- Visual Studio Community ou Build Tools com a carga **Desenvolvimento para desktop com C++**.
- MSVC x64, Windows 10/11 SDK, `rc.exe` e `vswhere.exe`.

## Passos

1. Baixe e extraia o ZIP **Codigo-Fonte**. Não compile de dentro do ZIP.
2. No Visual Studio Installer, confirme a carga de trabalho **Desenvolvimento para desktop com C++** e um Windows SDK instalados.
3. Abra **x64 Native Tools Command Prompt for VS** (Prompt de Comando nativo x64 do Visual Studio).
4. Entre na pasta `Upscaler` dentro do código-fonte:

   ```bat
   cd /d "C:\caminho\para\HD4000-REBORN\Upscaler"
   ```

5. Execute o script de build:

   ```bat
   COMPILAR-2.0.bat
   ```

6. Ao aparecer **Compilacao concluida**, o executável `HD4000-REBORN.exe` estará na própria pasta `Upscaler`. Mantenha com ele o banner, os shaders e os scripts necessários ao runtime.

O script inicializa o ambiente MSVC x64, compila `Reborn.rc` para preservar o ícone e compila/linka `Capture.cpp` contra as bibliotecas do Windows SDK. O build é x64 e usa `/O2` e runtime estático `/MT`.

## Se houver erro

- `cl não é reconhecido`: abra o prompt **x64 Native Tools** ou instale a carga de trabalho C++.
- `rc não é reconhecido`: instale o Windows SDK pelo Visual Studio Installer.
- Erro de biblioteca WinRT/WGC: selecione um Windows SDK recente na instalação do Visual Studio.
- O script pausa ao final para manter a mensagem de erro ou sucesso visível.

## Referências

- Script de compilação: [`Upscaler/COMPILAR-2.0.bat`](../Upscaler/COMPILAR-2.0.bat)
- Resultado de validação: [`RESULTADOS-TESTE-BETA1.1.md`](../RESULTADOS-TESTE-BETA1.1.md)

