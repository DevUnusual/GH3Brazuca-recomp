# GH3Brazuca-recomp

Recompilação estática do **GH3 Brazucas 1** (mod brasileiro do Guitar Hero III, PS2, `SLUS_216.72`) para PC
Windows, feita sobre o [ps2recomp](https://github.com/ran-j/ps2recomp). O jogo roda nativo, sem emulador,
em 60 FPS com escala interna de 1x a 4x (Vulkan).

**Nenhum arquivo do jogo está neste repositório.** Você precisa da sua própria imagem do disco
(`GH3 Brazucas 1.iso`). O executável é gerado a partir do seu disco na sua máquina.

## Requisitos

- Windows 10/11 x64
- [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/) com "Desenvolvimento para desktop com C++"
- [CMake](https://cmake.org/), [Git](https://git-scm.com/), [Python 3](https://www.python.org/) e [7-Zip](https://www.7-zip.org/)
  (`winget install Kitware.CMake Git.Git Python.Python.3.12 7zip.7zip`)
- GPU com Vulkan

## Compilar e jogar

1. Crie o launcher: dois cliques em **`Build_Launcher.bat`**, ou rode:

   ```powershell
   cmake -S launcher -B launcher\out -G "Visual Studio 17 2022" -A x64
   cmake --build launcher\out --config Release
   Copy-Item "launcher\out\Release\GH3 Brazucas.exe" .
   ```

2. Abra **`GH3 Brazucas.exe`**. Na primeira vez ele pede o seu `GH3 Brazucas 1.iso` e roda o `build.ps1` com ele
   numa janela própria. O script baixa o ps2recomp na revisão testada, aplica `patches/ps2recomp-gh3.patch`, extrai
   o disco para `gh3/iso/`, recompila o ELF para C++ e compila o jogo. A última etapa é longa (cerca de 9.500
   arquivos). Ao terminar, o launcher do jogo abre sozinho. Das próximas vezes ele abre direto.

Quem preferir pode compilar tudo pelo terminal (isso também cria o `GH3 Brazucas.exe`):

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1 -Iso "C:\caminho\GH3 Brazucas 1.iso"
```

O launcher abre com as opções:

- **Vídeo:** o padrão é GPU (Vulkan) com escala 2x (1280x896). CPU Software e escalas de 1x a 4x também estão
  disponíveis.
- **Ferramentas → Disco do jogo (ISO):** escolha o seu `GH3 Brazucas 1.iso`. Ele é extraído uma vez para `gh3/iso/`
  (precisa do 7-Zip). Se o disco ainda não estiver lá, **PLAY GAME** já abre essa escolha.
- **Controles:** escolha o controle, o layout (DualShock padrão ou guitarra de Xbox 360 / PS3), remapeie qualquer
  botão e teste a entrada.
- **Ferramentas → Adicionar à Steam:** feche a Steam antes. Cria o atalho "Guitar Hero III Brazucas" com a arte.
  "Game Directly" faz o atalho abrir direto no jogo (`--play`).

As configurações ficam em `gh3/ps2recomp_launcher.cfg`, os saves em `mc0/gh3_card.ps2` e o log da última execução
em `gh3/ps2recomp.log`. Para voltar às configurações padrão, apague o `gh3/ps2recomp_launcher.cfg`.
Durante o jogo, **F1** abre e fecha o painel de depuração do runtime.
`"GH3 Brazucas.exe" --hd` ativa o renderizador nativo experimental.

## Bugs conhecidos

- Plateia invisível.

## Conteúdo

- `patches/ps2recomp-gh3.patch` — todas as mudanças no runtime (GS Vulkan/D3D11, VU1, IOP, áudio, launcher).
- `recomp/gh3.toml`, `recomp/gh3_ghidra.csv` — configuração do recompilador e mapa de funções.
- `recomp/analyzer_starts.txt`, `recomp/ghidra_scripts/` — para regenerar o mapa de funções com Ghidra (opcional).
- `recomp/make_memcard.py` — cria um memory card vazio.
- `launcher/` — código do `GH3 Brazucas.exe` (define o ambiente e inicia o jogo, sem janela de console).
- `assets/launcher/` — arte de fundo e ícone do launcher.

Criadas pelo build (não fazem parte do repositório): `ps2recomp/` (runtime baixado, código gerado e executável),
`gh3/` (disco extraído, configurações e log) e `mc0/` (memory card).

## Licença

GPLv3, a mesma do ps2recomp. Guitar Hero é marca da Activision; GH3 Brazucas é um mod de fãs. Projeto sem fins
lucrativos e sem afiliação com nenhum dos dois.
