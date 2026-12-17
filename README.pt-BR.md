<div align="center">

<img src="docs/logo.png" alt="GreenVapor Linux" width="230" />

# GreenVapor Linux Manager (`gvlinux`)

**Gerenciador e instalador sem root (CLI + WebUI + painel dentro da Steam + Decky QAM) para SteamOS, Steam Deck, Legion Go, Bazzite, CachyOS e outros Linux.**

[English](README.md) | **Português (Brasil)** | [Capturas](#capturas-de-tela) | [Instalação](#instalação-rápida) | [Como funciona](#como-funciona) | [Comandos](#comandos-principais) | [Licença](#licença) | [Releases](https://github.com/vaporgreen/greenvapor-linux/releases/latest)

<br />

[![Latest Release](https://img.shields.io/github/v/release/vaporgreen/greenvapor-linux?style=flat-square&color=4caf50&label=release)](https://github.com/vaporgreen/greenvapor-linux/releases/latest)
[![Total Downloads](https://img.shields.io/github/downloads/vaporgreen/greenvapor-linux/total?style=flat-square&color=2e7d32&label=downloads)](https://github.com/vaporgreen/greenvapor-linux/releases)
[![License](https://img.shields.io/badge/license-All%20Rights%20Reserved%20%28personal%20use%29-c62828?style=flat-square)](LICENSE)
![Platform](https://img.shields.io/badge/platform-SteamOS%20%7C%20Linux%20x86__64-1a2416?style=flat-square)

</div>

---

## Capturas de tela

| WebUI — Painel e Doctor (`gvlinux gui`) | Estado do motor GreenTools |
| :---: | :---: |
| ![WebUI do GreenVapor Linux Manager](docs/webui.png) | ![Motor GreenTools](docs/webui-engine.png) |

| Loja Steam — Adicionar via GreenVapor | Modo Jogo do SteamOS — Decky Loader (`...`) |
| :---: | :---: |
| ![Adicionar via GreenVapor na Loja Steam](docs/store-add.png) | <img src="docs/decky-qam.png" alt="Plugin GreenVapor no Decky" width="260" /> |

<div align="center">
  <img src="docs/desktop-manager.png" alt="GreenVapor Manager dentro da Steam (Modo Desktop)" width="760" />
  <br/><sub>GreenVapor Manager dentro do cliente Steam — Modo Desktop</sub>
</div>

---

## Instalação rápida

```sh
curl -fsSL https://raw.githubusercontent.com/vaporgreen/greenvapor-linux/main/install.sh | sh
```

Veio de outra ferramenta (stm, luatools-moon / Lumen, headcrab)? Veja e arquive as sobras dela antes. É reversível e nunca mexe em jogos, saves nem `stplug-in/*.lua`:

```sh
gvlinux cleanup          # só mostra
gvlinux cleanup --yes    # arquiva
```

### Instalação offline / local (arquivos de uma release)

```sh
sh install.sh ./gvlinux-linux-amd64 ./greenvapor-linux-bundle-x64.tar.gz ./greenvapor-base-stack.tar.gz
```

### Desinstalar (mantém jogos, saves e scripts Lua)

```sh
curl -fsSL https://raw.githubusercontent.com/vaporgreen/greenvapor-linux/main/uninstall.sh | sh
```

Também dá para usar `gvlinux purge --yes` ou o botão **Uninstall / Purge** no `gvlinux gui`.

### Plugin do Decky Loader (menu `...` do Modo Jogo)

Baixe o **`GreenVapor.zip`** da [última release](https://github.com/vaporgreen/greenvapor-linux/releases/latest) e instale em **Decky Loader → Desenvolvedor → Instalar plugin a partir de ZIP**. Depois disso ele se atualiza junto com o `gvlinux`.

### Atualizações

O `gvlinux` procura release nova sozinho quando a Steam abre (no máximo a cada 6 horas) e confere cada download contra o `SHA256SUMS.txt`. Também dá para rodar `gvlinux update` ou apertar **Atualizar** no plugin do Decky.

---

## Como funciona

| Peça | O que é |
| --- | --- |
| **Motor GreenTools** (`GreenTools.so`) | Motor próprio, escrito do zero, carregado no cliente Steam 64-bit (`steamrt64`). Cuida da posse dos jogos que você adiciona, DLC, chaves de depot, downloads, conquistas na biblioteca, Compartilhamento Familiar e presença no perfil. Se ajusta sozinho a cada build nova da Steam e se confere a cada atualização dela (`gvlinux engine selfcheck`). |
| **Sidecar nativo** | Coloca o botão e o painel do GreenVapor dentro da Steam (Desktop e Modo Jogo): adicionar/remover jogos pela página da Loja, biblioteca, opções do motor, nuvem, fontes, diagnóstico. Substitui o Lumen/LuaTools, que não são mais usados. |
| **API GreenVapor** (`api.greenvapor.xyz`) | Servidor próprio de scripts de jogo, manifestos de depot e correções de jogos (sem login de terceiros). Outras fontes (GreenHill, Hubcap, personalizadas) entram com `gvlinux sources`. |
| **Doação de manifestos** | Ligada por padrão: quando você tem um jogo cujo manifesto falta para a comunidade, seu cliente manda o código curto que a Steam gera para ele, e o servidor busca o manifesto. Só jogos que você possui; desligue com `DonateManifestCodes: no` nas opções do motor. |
| **CloudRedirect (port 64-bit)** | Saves na nuvem para os jogos adicionados, no OneDrive, no Google Drive (com seu próprio client OAuth) ou numa pasta local. |
| **SLSsteam (só 32-bit)** | Vai só no pacote 32-bit, para clientes Steam antigos. O pacote 64-bit roda só com o motor: até a v1.10.3 também levava o SLSsteam como reserva, removido a partir da v1.11.0. O código-fonte dele e as nossas mudanças estão publicados sob AGPL v3 (veja [Licença](#licença)). |

O `install.sh` escolhe o pacote 64-bit em clientes `steamrt64` (SteamOS, Steam Deck, Legion Go, Bazzite, Linux atual) e o pacote 32-bit em clientes antigos `ubuntu12_32`.

---

## O que o `gvlinux` faz

- **Diagnóstico e reparo automático** (`doctor` / `fix`): confere o lançador, o motor, a injeção, a porta CEF (convivência com o Decky Loader na `8080`), o gancho do Modo Jogo, o CloudRedirect, os schemas de conquistas e sobras de outras ferramentas, e conserta o que é seguro consertar.
- **Jogos**: busca na Loja Steam e em jogos removidos, adicionar/remover por AppID, correções de jogos do nosso servidor, detecção de SteamStub e `--steamless` em 1 clique, ajudante do Proton para DLLs proxy (`WINEDLLOVERRIDES`) e executáveis alternativos — sempre mantendo as opções de inicialização que você já tinha.
- **Conquistas**: schemas locais (`gvlinux cheevo`) e a lista completa de conquistas na biblioteca da Steam para jogos adicionados.
- **Saves e segurança**: backup/restauração de saves do Proton, snapshots e rollback, `steam --vanilla`, pacote de suporte sem dados pessoais.
- **Idiomas**: Português (Brasil), English, Español; o painel dentro da Steam também tem Русский e 中文.

---

## Comandos principais

```sh
gvlinux gui                               # WebUI no navegador
gvlinux doctor                            # Diagnóstico completo
gvlinux fix                               # Reparo automático seguro
gvlinux cleanup [--yes]                   # Arquiva sobras de outras ferramentas (reversível)
gvlinux catalog search "Deadpool"         # Busca na Loja + jogos removidos, por nome ou AppID
gvlinux catalog add 224060                # Adiciona um jogo por AppID
gvlinux catalog remove 224060             # Remove
gvlinux sources list                      # Fontes de manifesto (API GreenVapor, GreenHill, Hubcap, personalizadas)
gvlinux engine status                     # Estado do motor GreenTools
gvlinux engine selfcheck                  # Confere o motor contra a sua build atual da Steam
gvlinux cheevo                            # Gera schemas de conquistas que faltam
gvlinux cloud                             # Estado do CloudRedirect e log recente
gvlinux cloud login gdrive|onedrive       # Entra num provedor de nuvem
gvlinux cloud gdrive-client import        # Usa seu próprio client OAuth do Google (recomendado)
gvlinux saves backup <appid>              # Backup do prefixo Proton + userdata + saves da nuvem
gvlinux saves restore <backup-id>         # Restaura um backup
gvlinux games                             # Jogos instalados + varredura de SteamStub
gvlinux steamless enable <appid>          # Põe --steamless mantendo as opções de inicialização
gvlinux proton scan [appid]               # Detecta DLLs proxy / .exe alternativos
gvlinux proton autofix <appid>            # Aplica os WINEDLLOVERRIDES que faltam
gvlinux presence on|off                   # Mostra jogos adicionados no perfil como atalhos não-Steam
gvlinux snapshot create "antes-upd"       # Snapshot de segurança
gvlinux rollback <snapshot-id>            # Restaura um snapshot
gvlinux support-bundle                    # .zip de diagnóstico para suporte (sem dados pessoais)
gvlinux update                            # Procura e instala a última release
gvlinux vanilla                           # Abre a Steam sem nenhum gancho
gvlinux purge --yes                       # Volta para a Steam original (mantém jogos e stplug-in)
```

---

## Licença

**Software próprio do GreenVapor — todos os direitos reservados (uso pessoal).** Veja [LICENSE](LICENSE) e [NOTICE](NOTICE).

- Você pode baixar e usar o `gvlinux` para uso pessoal, não comercial. O código-fonte dele não é publicado; este repositório traz os scripts de instalação/desinstalação, a documentação e o material AGPL abaixo.
- Copiar, portar, modificar ou redistribuir o software próprio do GreenVapor exige autorização por escrito da `vaporgreen`.

**Componentes de terceiros mantêm as próprias licenças** (detalhes no [NOTICE](NOTICE)):

- **SLSsteam / slsteam-moon** (pacote 32-bit; pacotes 64-bit até a v1.10.3) — GNU AGPL v3. Nossas mudanças estão em [`patches/`](patches/), e o código-fonte completo dos binários exatos que distribuímos vai anexado a toda release (a partir da v1.10.3) como `slsteam-greenvapor-source.tar.gz`.
- **CloudRedirect** — MIT ([LICENSE-MIT-CloudRedirect](LICENSE-MIT-CloudRedirect)).
- **Steamless** — atom0s.

## Créditos

O GreenVapor se apoia no trabalho de, e agradece a:

- **SLSsteam** — AceSLS; **slsteam-moon** — Rafie-kun, Swwapys
- **CloudRedirect** — Selectively11 / crghofficial, madoiscool, swwayps
- **Steamless** — atom0s
- **LuaTools / Lumen** — os projetos da comunidade que vieram antes do sidecar nativo
