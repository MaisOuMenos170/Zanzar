<div align="center">

# Lero

**O passaporte de Curitiba: descubra lugares, faça check-in e colecione selos.**

![Swift](https://img.shields.io/badge/Swift-F05138?style=for-the-badge&logo=swift&logoColor=white)
![iOS](https://img.shields.io/badge/iOS_26-000000?style=for-the-badge&logo=apple&logoColor=white)
![License](https://img.shields.io/github/license/MaisOuMenos170/LeroApp?style=for-the-badge)

<br>

<a href="https://apps.apple.com/br/app/lero-descubra-lugares/id6821126406">
  <img src="https://img.shields.io/badge/Baixar_na_App_Store-0D96F6?style=for-the-badge&logo=appstore&logoColor=white" height="48" alt="Baixar o Lero na App Store">
</a>

Disponível para iPhone · iOS 26 ou superior

<br>

[Site](https://lero.social) · [Suporte](https://lero.social/suporte) · [Política de privacidade](https://lero.social/privacidade)

</div>

<p align="center">
  <img src="docs/app-store-screenshots/pt-BR-1206x2622/1-carimbe-curitiba.png" width="19%" alt="Passaporte do Lero com carimbo">
  <img src="docs/app-store-screenshots/pt-BR-1206x2622/2-crie-seu-personagem.png" width="19%" alt="Criação do personagem">
  <img src="docs/app-store-screenshots/pt-BR-1206x2622/3-check-in-selos.png" width="19%" alt="Check-in no Jardim Botânico">
  <img src="docs/app-store-screenshots/pt-BR-1206x2622/4-roteiros.png" width="19%" alt="Roteiros pela cidade">
  <img src="docs/app-store-screenshots/pt-BR-1206x2622/5-reacoes.png" width="19%" alt="Avaliação do lugar com carinhas">
</p>

## Sobre

Lero é um app iOS que incentiva a descoberta de lugares de Curitiba de forma genuína, interativa e divertida. Você cria seu personagem, ganha um passaporte e carimba cada lugar que visita. Cada check-in rende um selo.

## Funcionalidades

- **Mapa e busca.** Encontre lugares por nome, apelido, endereço ou categoria, do mais perto para o mais longe.
- **Check-in com selos.** O app confere a distância antes de confirmar e avisa quando você está longe. Cada lugar tem seu selo, e há selos especiais, como o do Auditório John Henry Newman.
- **Passaporte e personagem.** Monte seu avatar e acompanhe os selos colecionados no perfil.
- **Roteiros.** Siga roteiros temáticos pela cidade, com paradas, rota e progresso. Há roteiros pensados para acessibilidade.
- **Reações e fotos.** Avalie o lugar com carinhas e envie fotos, com crédito de autoria e moderação.
- **Sugestão de lugares.** Proponha um lugar novo. O backend valida a área e o tipo, e uma pessoa revisa os casos de dúvida.
- **Lugares salvos, alertas de proximidade e compartilhamento.** Inclui widget com a próxima parada do roteiro e extensão na folha de compartilhar.
- **Conta.** Cadastro por e-mail, Sign in with Apple e recuperação de senha por código.

## Primeiros passos

### Pré-requisitos

| Ferramenta | Versão |
|---|---|
| macOS com Xcode | 27.1 |
| iOS (alvo) | 26.0 |
| [LeroBackend](https://github.com/MaisOuMenos170/LeroBackend) | rodando na porta `3000` |

O app não tem dependências de terceiros (nenhum Swift Package).

### Rodar no simulador

```bash
git clone https://github.com/MaisOuMenos170/LeroApp.git
cd LeroApp
open ZanzarProject/ZanzarProject.xcodeproj
```

Escolha o scheme `ZanzarProject` e rode com ⌘R. Com `ZANZAR_API_BASE_URL` vazia no Debug, o app usa `http://127.0.0.1:3000`. Para outra URL, copie `ZanzarProject/Config.xcconfig.example` para `ZanzarProject/Config.xcconfig` (ignorado pelo git) e preencha o valor.

### Testes

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild test -project ZanzarProject/ZanzarProject.xcodeproj -scheme ZanzarProject \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Os testes usam Swift Testing, com fakes em `ZanzarProjectTests/TestHelpers/`. O lint roda com `swiftlint lint`.

## Arquitetura

SwiftUI com MVVM-C: `@Observable` nos ViewModels e um `AppCoordinator` dono do `NavigationPath`. Uma feature é uma pasta, e a View só fala com o ViewModel, que só fala com o `*Servicing` (protocolo) da feature.

```text
ZanzarProject/ZanzarProject/
  App/            MyApp (@main), ContentView, MainTabView
  Coordinator/    AppCoordinator, Routes
  Features/<X>/   API/ (Service + DTOs), Models/, ViewModels/, Views/(Components/)
  Utils/          AppLog, AppLanguage, AppNotification, DataFreshness
  Resources/      Assets.xcassets, Localizable.xcstrings
ZanzarProject/ZanzarWidget/   widget do próximo lugar do roteiro
ZanzarProject/ZanzarShare/    extensão de compartilhamento
ZanzarProject/ZanzarProjectTests/<Feature>/
scripts/          utilitários de build, TestFlight e túnel da API
docs/             documentação do projeto
```

- **Rede:** `URLSessionNetworkClient`, com tokens no Keychain e refresh automático no 401.
- **Textos:** `Localizable.xcstrings` (en e pt-BR), lidos por `L10n.string(...)`. O app é sempre pt-BR, de propósito.
- **Backend:** API Express com MongoDB, em repositório separado. Veja [docs/APP-BACKEND.md](docs/APP-BACKEND.md) para endpoints e contratos.

<details>
<summary>Modelo do banco de dados inicial</summary>

<img width="780" height="520" alt="Database" src="https://github.com/user-attachments/assets/a43711c3-a14e-4cfe-bc80-4c60740045f2" />

</details>

## Desenvolvimento local no iPhone físico

No simulador, o backend em `http://127.0.0.1:3000` funciona direto. O iPhone físico não enxerga o `localhost` do Mac, então o backend local precisa de um [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/do-more-with-tunnels/trycloudflare/) (URL pública temporária `*.trycloudflare.com`).

```bash
brew install cloudflared
```

Com o [LeroBackend](https://github.com/MaisOuMenos170/LeroBackend) rodando, abra o túnel e grave a URL gerada no app:

```bash
# Terminal 1 — backend
cd ../LeroBackend && npm install && npm run dev

# Terminal 2 — túnel (copie a URL https://*.trycloudflare.com que aparecer)
cloudflared tunnel --url http://127.0.0.1:3000
```

Com a URL em mãos, grave-a a partir da raiz deste repositório:

```bash
./scripts/update-api-tunnel-url.sh https://sua-url-aqui.trycloudflare.com
```

O script escreve `ZANZAR_API_BASE_URL` em `ZanzarProject/Config.xcconfig`. Rebuild o app (⌘B) e teste o túnel com `curl https://sua-url-aqui.trycloudflare.com/health`.

- A URL muda toda vez que o `cloudflared` reinicia. Rode o script de novo.
- Builds Release não usam o túnel. Eles leem `ZanzarProject/Config.Release.xcconfig`.

## Documentação

| Documento | Assunto |
|---|---|
| [APP-BACKEND.md](docs/APP-BACKEND.md) | Como o app e o backend se relacionam |
| [app-store-release.md](docs/app-store-release.md) | Envio para a App Store: o que foi feito e o que falta |
| [politica-de-privacidade.md](docs/politica-de-privacidade.md) | Política de privacidade |
| [acessibilidade-dos-lugares.md](docs/acessibilidade-dos-lugares.md) | Acessibilidade dos 80 lugares do catálogo |
| [roteiros-acessiveis.md](docs/roteiros-acessiveis.md) | Roteiros acessíveis de Curitiba (rascunho para validar) |
| [fotos-de-usuario-decisao.md](docs/fotos-de-usuario-decisao.md) | Fotos de usuário: storage, moderação e regras |
| [metodos-de-fotos.md](docs/metodos-de-fotos.md) | Fotos dos lugares: métodos testados numa amostra |
| [AUDITORIA-COMPLETA-2026-11-26.md](docs/AUDITORIA-COMPLETA-2026-11-26.md) | Auditoria do app × Figma e caça a bugs |
| [TESTES-PENDENTES.md](docs/TESTES-PENDENTES.md) | Testes que ficaram para o final |

## Equipe

### Design

<table>
  <tr>
    <td align="center" width="200">
      <b>Juliana Segalla</b><br>
      Designer<br>
      <a href="https://www.linkedin.com/in/julianasegalla/">LinkedIn</a>
    </td>
    <td align="center" width="200">
      <b>Mirela Proença</b><br>
      Designer<br>
      <a href="https://www.mirelaproenca.com">Portfólio</a> · <a href="https://www.linkedin.com/in/mirela-proença-63314328a/">LinkedIn</a>
    </td>
    <td align="center" width="200">
      <b>Luiza Gomide</b><br>
      Designer<br>
      <a href="https://www.luizagomide.com">Portfólio</a> · <a href="https://www.linkedin.com/in/luizagomide/">LinkedIn</a>
    </td>
  </tr>
</table>

### Desenvolvimento

<table>
  <tr>
    <td align="center" width="200">
      <b>Tiago Prestes</b><br>
      Programador<br>
      <a href="https://github.com/bptiago">GitHub</a> · <a href="https://www.linkedin.com/in/bptiago/">LinkedIn</a>
    </td>
    <td align="center" width="200">
      <b>Lucas Dal Pra</b><br>
      Programador<br>
      <a href="https://github.com/DalPra0">GitHub</a> · <a href="https://www.linkedin.com/in/lucas-dal-pra-2115692b6/">LinkedIn</a>
    </td>
  </tr>
</table>

## Licença

Distribuído sob a licença MIT. Veja [LICENSE](LICENSE).

A foto do Jardim Botânico nas capturas de tela é de Halley Pacheco de Oliveira, sob CC BY-SA 3.0 (Wikimedia Commons).
