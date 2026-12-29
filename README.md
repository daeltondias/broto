# 🌱 Broto

Rastreador de hábitos feito com Flutter, para **Android**, **iOS** e **web**.

## Telas

| Início | Resumo | Agenda | Novo hábito |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/inicio.png" alt="Tela Início" width="200"> | <img src="docs/screenshots/resumo.png" alt="Tela Resumo" width="200"> | <img src="docs/screenshots/agenda.png" alt="Tela Agenda" width="200"> | <img src="docs/screenshots/novo-habito.png" alt="Tela Novo hábito" width="200"> |

## Funcionalidades

- Criar, editar e excluir hábitos (ícone, cor, meta e dias da semana)
- Marcar tarefas concluídas
- Sequência de dias (atual e recorde), geral e por hábito
- Calendário de progresso diário, semanal e mensal
- Lembretes por notificação
- Resumo dos últimos 30 dias

Os dados ficam salvos somente no aparelho (ou no navegador). Não há servidor nem login.

> **Lembretes na web:** o navegador não agenda notificações, então os avisos só
> aparecem enquanto o app está aberto em uma aba. No Android e no iOS são
> agendados no sistema. No Android podem atrasar alguns minutos (o app não pede a
> permissão de alarme exato).

## Requisitos

- [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4 (stable)
- Para Android: Android SDK (`flutter doctor` deve aparecer sem erros em *Android toolchain*)
- Para web: Google Chrome ou Edge

Os comandos abaixo são para PowerShell, executados na pasta do projeto. Na primeira vez:

```powershell
flutter pub get
```

## Rodar a versão web no localhost

```powershell
flutter run -d chrome --web-port 5000
```

O Chrome abre em <http://localhost:5000>. No terminal, `r` recarrega e `q` encerra.

Para usar outro navegador, suba só o servidor e abra o endereço manualmente:

```powershell
flutter run -d web-server --web-port 5000
```

Use sempre a mesma porta: o navegador guarda os hábitos por endereço, e mudar a
porta faz o app parecer vazio.

Para testar a versão de produção (a mesma que vai para a Vercel):

```powershell
flutter build web --release
```

```powershell
python -m http.server 5000 --directory build/web
```

## Rodar no emulador MEmu Play

### 1. Preparar o MEmu (só uma vez)

1. Instale o [MEmu Play](https://www.memuplay.com/).
2. No **Multi-MEmu**, crie (ou use) uma instância **Android 9 (64 bits)**.
   Instâncias de 32 bits não são suportadas pelo Flutter.
3. Inicie a instância.

### 2. Conectar

A primeira instância do MEmu atende na porta `21503` (a segunda em `21513`, a
terceira em `21523`, e assim por diante). Use o `adb` do Android SDK:

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" connect 127.0.0.1:21503
```

Confira se o aparelho apareceu:

```powershell
flutter devices
```

### 3. Rodar

```powershell
flutter run -d 127.0.0.1:21503
```

Com o app rodando, `r` faz *hot reload*, `R` reinicia e `q` encerra.

### Alternativa: instalar o APK

```powershell
flutter build apk --release
```

Depois arraste `build\app\outputs\flutter-apk\app-release.apk` para a janela do
MEmu, ou instale pelo terminal:

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" -s 127.0.0.1:21503 install -r build\app\outputs\flutter-apk\app-release.apk
```

### Problemas comuns

| Sintoma | Solução |
| --- | --- |
| `flutter devices` não mostra o MEmu | Rode o `adb connect` de novo com a instância já aberta. |
| `adb server version doesn't match` ou conexão caindo | Há mais de um `adb` na máquina (o MEmu traz o dele). Rode `adb kill-server` e use sempre o do Android SDK. |
| Tela preta, branca ou gráficos corrompidos | Troque o modo de renderização (DirectX/OpenGL) em *Configurações → Desempenho* da instância e reinicie o MEmu. |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | O app instalado foi assinado com outra chave (por exemplo, APK do GitHub Actions). Desinstale-o antes. |

## Testes

```powershell
flutter analyze
```

```powershell
flutter test
```

## Build no GitHub Actions (Android e iOS)

O workflow [`.github/workflows/build.yml`](.github/workflows/build.yml) roda a cada
push na `main`/`master`, em pull requests, em tags `v*` e manualmente (aba
**Actions → Build → Run workflow**).

Para enviar o projeto ao GitHub, crie um repositório vazio no site e rode:

```powershell
git init -b main
```

```powershell
git add .
```

```powershell
git commit -m "Primeira versão do Broto"
```

```powershell
git remote add origin https://github.com/SEU_USUARIO/broto.git
```

```powershell
git push -u origin main
```

Os arquivos gerados ficam em **Artifacts**, no fim da página de cada execução:

| Artifact | Conteúdo |
| --- | --- |
| `broto-android-apk` | APK para instalar direto no aparelho ou emulador |
| `broto-android-aab` | App Bundle para a Google Play |
| `broto-ios-unsigned` | IPA **sem assinatura** |

Uma tag cria também uma *release* no GitHub com esses arquivos:

```powershell
git tag v1.0.0
```

```powershell
git push origin v1.0.0
```

### Assinatura do Android (recomendado)

Sem uma chave própria, o APK é assinado com uma chave de debug que muda a cada
execução: não dá para atualizar o app instalado nem publicar na Google Play.

1. Gere a chave e guarde o arquivo e as senhas em local seguro (fora do repositório):

```powershell
keytool -genkeypair -v -keystore $HOME\broto.jks -keyalg RSA -keysize 2048 -validity 10000 -alias broto
```

2. Copie a chave em Base64:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\broto.jks")) | Set-Clipboard
```

3. No GitHub, em **Settings → Secrets and variables → Actions**, crie:
   `ANDROID_KEYSTORE_BASE64` (o texto copiado), `ANDROID_KEYSTORE_PASSWORD`,
   `ANDROID_KEY_ALIAS` (`broto`) e `ANDROID_KEY_PASSWORD`.

### Sobre o iOS

O IPA sem assinatura serve para validar o build, mas **não instala direto em um
iPhone**. Para instalar ou publicar na App Store é preciso uma conta Apple
Developer (paga) e configurar certificado e perfil de provisionamento.

## Publicar a versão web na Vercel

O [`vercel.json`](vercel.json) já está configurado; o
[`tool/vercel.sh`](tool/vercel.sh) baixa o Flutter durante o build.

1. Envie o projeto ao GitHub (passos acima).
2. Em <https://vercel.com/new>, importe o repositório.
3. Deixe o *Framework Preset* em **Other**, sem alterar os comandos, e clique em **Deploy**.

Cada push na `main` publica uma nova versão. O primeiro build demora mais por
causa do download do Flutter.

Ao atualizar o Flutter, mude a versão em `tool/vercel.sh` e em
`.github/workflows/build.yml`.

## Estrutura

```
lib/
  models/     Habit
  data/       HabitStore (persistência e regras de sequência)
  services/   lembretes
  screens/    Início, Resumo, Adicionar/Editar, Agenda, Perfil
  widgets/    componentes compartilhados
```

O ícone é gerado a partir de `assets/icon/` com `dart run flutter_launcher_icons`.

A tela de abertura (splash) é configurada em `flutter_native_splash.yaml`. Depois
de alterar, rode `dart run flutter_native_splash:create`.

As imagens das telas, com dados de exemplo, são geradas com:

```powershell
flutter test --update-goldens tool/screenshots_test.dart
```
