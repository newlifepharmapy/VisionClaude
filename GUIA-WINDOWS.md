# VisionClaude sem Mac: guia para Windows

Este guia cobre o caminho "Mac na nuvem + Windows":

- O **app do iPhone** é compilado em um Mac do GitHub (GitHub Actions) e sai como `.ipa` sem assinatura.
- Você **assina e instala** o `.ipa` pelo Windows com o Sideloadly, usando seu Apple ID.
- O **servidor** (Claude Code + canal VisionClaude) roda direto no Windows, sem WSL.

Arquivos adicionados ao projeto original:

| Arquivo | Para que serve |
|---|---|
| `.github/workflows/build-ipa.yml` | Compila o app e gera o `.ipa` |
| `windows/setup-windows.ps1` | Prepara o servidor no Windows |
| `windows/start-windows.ps1` | Inicia o servidor |

> **Estado dos testes.** O servidor de canal foi testado em Linux e responde normalmente. Os scripts de PowerShell e o workflow foram escritos a partir do código, mas **não foram executados**: não há Mac nem Windows no ambiente onde foram preparados. Espere ajustar algum detalhe na primeira execução.

---

## Parte 0 — Conta de desenvolvedor na Meta (comece por aqui)

O Modo Desenvolvedor dos óculos exige conta de desenvolvedor verificada em <https://wearables.developer.meta.com/>. A verificação pode demorar, então inicie antes de tudo.

## Parte 1 — Gerar o `.ipa` no GitHub

1. Crie uma conta em <https://github.com> (se não tiver) e um repositório novo, vazio. Público ou privado, tanto faz; o privado consome a cota gratuita de minutos de Mac.
2. Instale o Git para Windows (<https://git-scm.com/downloads/win>) ou o GitHub Desktop.
3. Na pasta do projeto (onde está este guia), envie tudo para o repositório:

   ```powershell
   git init
   git add .
   git commit -m "VisionClaude"
   git branch -M main
   git remote add origin https://github.com/SEU_USUARIO/SEU_REPO.git
   git push -u origin main
   ```

4. No site do repositório: aba **Actions** → **Build unsigned IPA** → **Run workflow**.
   - `team_id`: deixe vazio na primeira vez.
   - `bundle_id`: algo único, como `com.seunome.visionclaude`.
5. Aguarde o fim (alguns minutos). Na página da execução, em **Artifacts**, baixe `VisionClaude-unsigned-ipa`. Vem um `.zip`; dentro dele está o `VisionClaude-unsigned.ipa`.

Se a compilação falhar, abra o passo em vermelho e copie as últimas linhas do erro.

## Parte 2 — Instalar no iPhone pelo Windows

1. Instale o **iTunes** e o **iCloud** pelo site da Apple (as versões da Microsoft Store costumam dar problema com o Sideloadly).
2. Instale o **Sideloadly** (<https://sideloadly.io>).
3. No iPhone: ative **Ajustes → Privacidade e Segurança → Modo Desenvolvedor** (o aparelho reinicia). Se a opção não aparecer, ela surge depois da primeira tentativa de instalação.
4. Conecte o iPhone por cabo de dados, desbloqueie e toque em **Confiar**.
5. No Sideloadly: arraste o `.ipa`, informe seu Apple ID e clique em **Start**.
   - Em **Advanced options**, defina o **bundle ID** igual ao que usou no workflow, se a opção estiver disponível.
   - O Sideloadly pede a senha do Apple ID. É uma ferramenta de terceiros; muita gente usa um Apple ID criado só para isso.
6. No iPhone: **Ajustes → Geral → VPN e Gerenciamento de Dispositivo** → toque no seu Apple ID → **Confiar**.

Com Apple ID gratuito o app vale **7 dias**. Para renovar, conecte o iPhone e repita o passo 5 com o mesmo Apple ID e o mesmo bundle ID (as configurações do app são mantidas).

### Team ID (se o registro dos óculos falhar)

O app grava o Apple Team ID dentro de si na compilação, e na primeira vez ele vai vazio. Se **Connect Glasses via Meta AI** falhar:

1. Descubra seu Team ID (10 letras/números). Ele costuma aparecer no log do Sideloadly durante a instalação, e também como sufixo do bundle ID que o Sideloadly gera.
2. Rode o workflow de novo preenchendo `team_id`.
3. Reinstale o novo `.ipa` pelo Sideloadly.

## Parte 3 — Servidor no Windows

1. Instale o **Claude Code** (PowerShell), abra um PowerShell novo e rode `claude` uma vez para entrar na conta. Mantenha atualizado: versões antigas tinham um defeito de canais no Windows.

   ```powershell
   irm https://claude.ai/install.ps1 | iex
   ```

2. Instale o **Bun** e abra um PowerShell novo:

   ```powershell
   powershell -c "irm bun.sh/install.ps1 | iex"
   ```

3. Na pasta do projeto:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\windows\setup-windows.ps1
   powershell -ExecutionPolicy Bypass -File .\windows\start-windows.ps1
   ```

4. Aceite o aviso de **canal de desenvolvimento** do Claude Code (Enter).
5. Quando o Windows perguntar sobre o firewall, permita o **bun** em **redes privadas**. Se o seu Wi-Fi estiver marcado como rede pública, mude para privada em Configurações → Rede e Internet → Wi-Fi → propriedades da rede.
6. Abra <http://localhost:18790>: o painel mostra o **IP do PC** e o **token**.

Se o iPhone não conectar e o aviso do firewall não tiver aparecido, crie a regra em um PowerShell **como administrador**:

```powershell
New-NetFirewallRule -DisplayName "VisionClaude 18790" -Direction Inbound -Protocol TCP -LocalPort 18790 -Action Allow -Profile Private
```

## Parte 4 — Óculos e conexão

1. No app **Meta AI**: Configurações → Informações do app → toque 5 vezes na versão → ligue o **Developer Mode** dos óculos.
2. Desligue os óculos pela **chave**, espere 5 segundos e ligue.
3. No app **VisionClaude** → Settings:
   - **Host:** IP do PC (não use `localhost`)
   - **Port:** `18790`
   - **Channel Token:** o do painel
   - Toque em **Connect** e permita **Rede Local**. Deve aparecer o ponto verde.
4. Toque em **Connect Glasses via Meta AI** e aprove no Meta AI. Escolha **Meta Ray-Ban** como câmera.
5. Com os óculos no rosto e as hastes abertas, pergunte: *"What am I looking at?"*

## Cuidados

- **Não abra a porta 18790 no roteador.** A conexão não é criptografada. Para usar fora de casa, use Tailscale (seção "Away from home" do `README.md`).
- **Não rode o Claude Code com permissões desativadas.** Quem tiver o token, ou falar perto dos óculos, poderia executar comandos no PC.
- O PC precisa ficar **ligado**, com o `start-windows.ps1` rodando. O script pede ao Windows para não suspender por inatividade; fechar a tampa de um notebook ainda suspende.
- O PC e o iPhone precisam estar no **mesmo Wi-Fi** (ou no Tailscale).

## Problemas comuns

| Problema | O que fazer |
|---|---|
| Workflow falha em "Selecionar Xcode" | A imagem do GitHub mudou. Veja a lista de Xcodes no log e avise. |
| Sideloadly não vê o iPhone | Cabo de dados, iPhone desbloqueado, "Confiar", iTunes da Apple instalado. |
| App fecha ao abrir depois de uma semana | Assinatura gratuita expirou. Reinstale pelo Sideloadly. |
| "Connecting…" sem ponto verde | IP errado, redes diferentes, firewall do Windows ou Rede Local negada no iPhone. |
| Conecta, mas o Claude não responde | Atualize o Claude Code (`claude update`) e reinicie o `start-windows.ps1`. |
| Registro dos óculos falha | Developer Mode ligado no Meta AI? Depois, veja "Team ID" acima. |
| "Device unavailable" | Desligue e ligue os óculos pela chave e selecione Meta Ray-Ban de novo. |
