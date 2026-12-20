# Publicar o Repouset na Play (teste interno → teste fechado)

Arquivos prontos em `<caminho-do-projeto>/../Repouset-release-1.2.0+2/` (fora do repositório):

| Arquivo | Para | versionCode |
| --- | --- | --- |
| `app-wear-release.aab` | Faixa de teste do **Wear OS** | 2 |
| `app-phone-release.aab` | Faixa de teste **do celular** | 1000002 |
| `app-*-release.apk` | Instalar direto com `adb install` para testar antes | |

Os dois estão assinados com a chave de upload `~/chaves/slimes-gymhelper-upload.jks`
(certificado `CN=Slimes, O=Slimes, L=Sao Paulo, C=BR`).
Materiais da loja: nesta pasta (`screenshots/`, `feature-graphic-1024x500.png`,
`icone-512.png`) e textos em `GOOGLE_PLAY_DESCRIPTION.txt`.

## 0. Antes de tudo (5 min)

- [ ] Instalar no relógio e no celular e testar: coroa no seletor de tempo,
      aviso de fim do descanso com o app fora da tela, pedido de permissão
      de notificação na 1ª série.
      `adb install <caminho-do-projeto>/../Repouset-release-1.2.0+2/app-wear-release.apk`
- [ ] Se o app **já existe** na Play: conferir em *Testar e lançar → Configuração →
      Integridade do app → Assinatura do app* se o "Certificado da chave de upload"
      tem SHA-256 `08:60:15:1C:C3:49:37:68:...:42:DA`. Se for outro, a Play recusa o
      upload e é preciso pedir "Redefinir chave de upload" com o `.jks` novo.
- [ ] Se já houver versão com versionCode **2** ou maior, subir o número em
      `pubspec.yaml` (`version: 1.2.0+3`) e gerar de novo:
      `flutter build appbundle --release --flavor wear` e `--flavor phone`.

## 1. Ativar o Wear OS e o celular

*Testar e lançar → Configuração → Configurações avançadas → Formatos de dispositivo*

- [ ] **Adicionar formato → Wear OS**. Aceitar os termos. Usar faixas dedicadas
      (o `wear` vai para as faixas "Somente Wear OS").
- [ ] Celular já é o padrão (faixas normais).

## 2. Teste interno

**Celular:** *Testar e lançar → Testes → Teste interno*
- [ ] *Testadores*: criar lista com os e-mails (o seu primeiro).
- [ ] *Criar versão* → enviar `app-phone-release.aab`.
- [ ] Nome da versão: `1.2.0 (Repouset)`. Notas: bloco "NOVIDADES" do
      `GOOGLE_PLAY_DESCRIPTION.txt` dentro de `<pt-BR> ... </pt-BR>`.
- [ ] Revisar → Iniciar lançamento. Copiar o **link de participação** e abrir no celular.

**Relógio:** mesma tela, trocando a faixa no seletor do topo para
**"Somente Wear OS: Teste interno"**
- [ ] Mesmos testadores, enviar `app-wear-release.aab`, mesmas notas, lançar.

Teste interno não passa por revisão demorada: fica disponível em minutos.

## 3. Ficha da loja (*Crescer → Presença na loja → Página principal*)

- [ ] Nome: `Repouset: descanso e séries`
- [ ] Descrição curta e completa: copiar de `GOOGLE_PLAY_DESCRIPTION.txt`
- [ ] Ícone: `icone-512.png` · Gráfico de recursos: `feature-graphic-1024x500.png`
- [ ] Capturas do **celular**: `screenshots/phone-home.png`, `phone-set.png`,
      `phone-rest.png`, `phone-ready.png`, `phone-end.png` (1080×1920)
- [ ] Capturas do **Wear OS** (aba Wear OS na mesma página): `screenshots/watch-home.png`,
      `watch-set.png`, `watch-rest.png`, `watch-ready.png`, `watch-picker.png`
- [ ] Categoria: **Saúde e fitness** · Tags: timer, academia

## 4. Conteúdo do app (*Política → Conteúdo do app*)

| Formulário | Resposta |
| --- | --- |
| Política de privacidade | `https://slimes.com.br/repouset/privacidade` (já cadastrada) |
| Acesso ao app | Todas as funcionalidades estão disponíveis sem restrições |
| Anúncios | Não, o app não contém anúncios |
| Classificação de conteúdo | Categoria "Todos os outros tipos de app". Responder **Não** para tudo (violência, sexo, linguagem, drogas, jogos de azar, interação entre usuários, compartilhamento de localização, compras digitais). Resultado esperado: **Livre** |
| Público-alvo | **18 anos ou mais** (evita as exigências extras da política Famílias; o app não é voltado a crianças) |
| Segurança dos dados | "O app coleta ou compartilha dados?" → **Não**. As preferências ficam só no aparelho, o que não conta como coleta. Não há criptografia em trânsito porque não há trânsito |
| App de notícias / saúde / governo | Não |
| Permissões | `POST_NOTIFICATIONS`: aviso de fim do descanso. Nenhuma permissão sensível |

## 5. Teste fechado

*Testar e lançar → Testes → Teste fechado → Criar faixa* (e o mesmo em "Somente Wear OS")
- [ ] Promover a versão do teste interno (*Promover versão → Teste fechado*).
- [ ] Testadores por lista de e-mails ou Grupo do Google.
- [ ] Teste fechado passa pela **revisão** da Play (horas a alguns dias).
- [ ] Conta pessoal criada depois de 13/11/2023: para liberar a produção, são
      exigidos **12 testadores inscritos por 14 dias seguidos**. A versão de celular
      facilita juntar esse número.

## 6. Site

A política e os termos estão no site da Slimes, publicados pelo repositório
`~/Documents/GitHub/slimes` (ou o clone local do site; commit direto na `main`, a Vercel publica):
`https://slimes.com.br/repouset/privacidade` e `https://slimes.com.br/repouset/termos`.
O app tem o link "Privacidade e termos" na tela inicial do celular.
