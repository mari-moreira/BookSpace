<div align="center">

# 📚 BookSpace

### Descubra histórias. Organize leituras. Compartilhe opiniões.

Um aplicativo mobile para explorar e organizar livros, com back-end em microsserviços.

</div>

---

## 📖 Sobre o projeto

O **BookSpace** é um **projeto escolar** desenvolvido na disciplina de Programação Móvel (IFBA). A proposta é criar um espaço digital no qual usuários possam consultar livros, encontrar obras por meio de buscas e categorias, organizar seus favoritos e comentar.

Nesta segunda etapa, os arquivos JSON estáticos do aplicativo foram **totalmente substituídos** por um **back-end em microsserviços**, executado em containers **Docker**.

> **Importante:** este é um projeto acadêmico, criado para fins de estudo e demonstração.

## ✨ Funcionalidades

- 📚 **Catálogo de livros:** lista paginada e tela de detalhes de cada obra.
- 🔎 **Busca e filtros:** pesquisa por título, autor ou categoria, feita no servidor.
- 🗂️ **Categorias:** geradas a partir do banco de dados.
- ❤️ **Favoritos:** gravados no banco e mantidos ao reabrir o aplicativo.
- 👍 **Curtidas:** curtir e descurtir comentários, com contador mantido no servidor.
- 💬 **Comentários:** publicação e listagem paginada.
- ♾️ **Lazy loading:** as listas carregam aos poucos, usando paginação por cursor.
- 👤 **Área de usuário:** login simulado (usuária fixa "Mariana"). Autenticação real não faz parte desta entrega.

## 🧰 Tecnologias utilizadas

**Front-end**
- **Flutter** e **Dart**: interface do aplicativo.
- **http**: comunicação com os microsserviços.
- **Scrcpy**: ferramenta opcional para espelhar a tela de um Android no computador.

**Back-end**
- **C# (.NET)** com Minimal API: um projeto para cada microsserviço.
- **Dapper** e **MySqlConnector**: acesso ao banco.
- **MySQL 8.4**: banco de dados relacional.
- **Nginx**: servidor de arquivos para capas e avatares.
- **Docker** e **Docker Compose**: execução de todos os serviços em containers.

## 🏗️ Arquitetura

Cada serviço roda em seu próprio container (um serviço, um container). O banco e o servidor de arquivos também.

| Serviço | Container | Porta | Função |
|---|---|---|---|
| livros | C# (.NET) | 5001 | Lista com cursor, busca, filtro, detalhes e categorias |
| comentarios | C# (.NET) | 5002 | Listar com cursor, contar e publicar comentários |
| likes | C# (.NET) | 5003 | Favoritos e curtidas de comentários |
| banco | MySQL 8.4 | 5004 | Banco `bookspace`, criado e populado por `banco/init.sql` |
| arquivos | Nginx | 5005 | Capas dos livros e avatares dos usuários |

```text
App Flutter ──► livros (5001) ────┐
            ├─► comentarios (5002)├──► banco MySQL (5004)
            ├─► likes (5003) ─────┘
            └─► arquivos / Nginx (5005)  ← imagens
```

O banco guarda apenas o **caminho** das imagens (ex.: `capas/1.jpg`). A API monta a URL completa a partir de `URL_ARQUIVOS`.

### Endpoints principais

| Método | Rota | Descrição |
|---|---|---|
| GET | `5001/livros?limite=4&cursor=0&categoria=&busca=` | Lista paginada de livros |
| GET | `5001/livros/{id}` | Detalhes de um livro |
| GET | `5001/categorias` | Categorias disponíveis |
| GET | `5002/livros/{id}/comentarios?limite=3&cursor=` | Comentários paginados |
| GET | `5002/livros/{id}/comentarios/total` | Total de comentários |
| POST | `5002/livros/{id}/comentarios` | Publicar comentário |
| GET | `5003/usuarios/{uid}/favoritos?limite=4&cursor=` | Favoritos paginados |
| GET | `5003/usuarios/{uid}/favoritos/ids` | Ids dos favoritos |
| PUT / DELETE | `5003/usuarios/{uid}/favoritos/{livroId}` | Favoritar / desfavoritar |
| GET | `5003/usuarios/{uid}/curtidas` | Ids dos comentários curtidos |
| PUT / DELETE | `5003/usuarios/{uid}/curtidas/{comentarioId}` | Curtir / descurtir |

### Paginação por cursor e lazy loading

As listas (livros, comentários e favoritos) usam **cursor** em vez de *offset*. O aplicativo pede "os itens depois do id X" e recebe os itens mais o `proximo_cursor`:

```sql
SELECT ... FROM livros WHERE id > @cursor ORDER BY id LIMIT @limite + 1
```

O servidor pede um item a mais que o tamanho da página: se ele vier, existe próxima página. Quando `proximo_cursor` é `null`, não há mais itens e o aplicativo para de pedir.

- **Livros e favoritos:** o aplicativo carrega 4 itens por vez e pede a próxima página ao rolar perto do fim da lista.
- **Comentários:** 3 por vez, com o botão **Ver mais comentários**.
- **Comentários em ordem decrescente:** os mais novos aparecem primeiro, então o cursor é "ids menores que o último recebido".

## 🖥️ Pré-requisitos

1. **Git**, para obter o código-fonte.
2. **Docker Desktop** (inclui o Docker Compose), para o back-end.
3. **Flutter SDK**, incluindo o Dart.
4. **Android Studio** ou as ferramentas Android SDK, se for executar no Android.
5. **Visual Studio Code** ou outra IDE de sua preferência.
6. Opcional: **DBeaver** (ver o banco) e **Insomnia** ou **Postman** (testar as APIs).

Não é necessário instalar o .NET: a compilação do C# acontece dentro do Docker.

Para conferir o ambiente Flutter:

```bash
flutter doctor
```

## 🚀 Como executar o BookSpace

### 1. Obtenha o código do projeto

```bash
git clone https://github.com/mari-moreira/BookSpace.git
cd BookSpace
```

### 2. Suba o back-end

Abra o Docker Desktop e, dentro da pasta `backend/`, execute:

```bash
cd backend
docker compose up -d --build
```

Na primeira execução o Docker baixa as imagens e compila os serviços, o que pode levar alguns minutos. O banco de dados é **criado e populado automaticamente** pelo arquivo `banco/init.sql`.

Confira se os 5 containers estão rodando:

```bash
docker compose ps
```

Teste rápido no navegador:

- `http://localhost:5005/capas/1.jpg` deve mostrar a capa de "O Segredo".
- `http://localhost:5001/livros?limite=4` deve devolver 4 livros em JSON.

### 3. Execute o aplicativo (Chrome)

Volte para a raiz do projeto (a pasta com o `pubspec.yaml`) e execute:

```bash
cd ..
flutter pub get
flutter run -d chrome
```

### 4. Execute no celular Android (opcional)

Com o celular conectado e a depuração USB ativa (veja a seção abaixo), crie um **túnel** para que o aplicativo enxergue o back-end do computador como `localhost`:

```bash
adb reverse tcp:5001 tcp:5001
adb reverse tcp:5002 tcp:5002
adb reverse tcp:5003 tcp:5003
adb reverse tcp:5005 tcp:5005
```

Depois, descubra o ID do aparelho e execute:

```bash
flutter devices
flutter run -d ID_DO_DISPOSITIVO
```

O túnel é desfeito quando o cabo é desconectado ou o `adb` reinicia. Se o aplicativo parar de carregar dados no celular, execute os quatro comandos novamente.

O endereço do back-end fica em um único lugar: `lib/core/api_config.dart`. O arquivo `android/app/src/main/AndroidManifest.xml` já libera conexões `http` (`usesCleartextTraffic`) e a permissão de internet.

---

## 🗄️ Comandos do back-end

Todos devem ser executados dentro da pasta `backend/`.

| Comando | Para que serve |
|---|---|
| `docker compose up -d --build` | Sobe todos os serviços (e recompila se o código mudou). |
| `docker compose up -d --build livros` | Recompila e sobe apenas um serviço. |
| `docker compose ps` | Mostra quais containers estão rodando. |
| `docker compose logs -f livros` | Acompanha as requisições de um serviço em tempo real. |
| `docker compose down` | Desliga e remove os containers (os dados continuam em `dados/`). |

### Acessar o banco

Em um cliente como o DBeaver, crie uma conexão MySQL:

| Campo | Valor |
|---|---|
| Host | `localhost` |
| Porta | `5004` |
| Banco | `bookspace` |
| Usuário | `root` |
| Senha | `admin` |

Se a conexão for recusada, defina `allowPublicKeyRetrieval = true` nas propriedades do driver.

### Zerar o banco

O `init.sql` só roda quando a pasta `dados/` está vazia. Para recriar o banco do zero:

```bash
docker compose down
```

```powershell
Remove-Item -Recurse -Force dados
```

```bash
docker compose up -d
```

No Linux ou macOS, use `rm -rf dados` no lugar do comando do PowerShell.

---

## 📱 Preparar o Android para depuração USB

Para executar o BookSpace diretamente no celular, é necessário habilitar as **Opções do desenvolvedor** e a **Depuração USB**. Os nomes dos menus podem variar de acordo com a marca e a versão do Android.

### 1. Ative as Opções do desenvolvedor

1. Abra **Configurações** no celular.
2. Entre em **Sobre o telefone**. Em alguns aparelhos, pode ser necessário abrir primeiro **Informações do software**.
3. Localize **Número da versão** (*Build number*).
4. Toque em **Número da versão sete vezes seguidas**.
5. Se solicitado, informe o PIN, padrão ou senha do aparelho.
6. Uma mensagem deverá indicar que as opções de desenvolvedor foram ativadas.

Em alguns modelos, o caminho pode ser diferente. Se não encontrar a opção, pesquise nas Configurações por “Número da versão”.

### 2. Ative a Depuração USB

1. Volte para **Configurações**.
2. Abra **Opções do desenvolvedor** — normalmente fica em Sistema ou Configurações adicionais.
3. Ative **Depuração USB**.
4. Leia e confirme o aviso apresentado pelo Android.

### 3. Conecte o celular ao computador

1. Conecte o aparelho usando um cabo USB que permita **transferência de dados**, não apenas carregamento.
2. Desbloqueie a tela do celular.
3. Quando aparecer a solicitação para permitir a depuração USB, confira a identificação do computador e toque em **Permitir**. Autorize apenas computadores confiáveis.
4. No terminal, execute:

```bash
adb devices
```

O aparelho deve aparecer na lista com o status `device`. Depois execute `flutter devices` para conferir se o Flutter também o reconhece.

**Dica:** se o celular não aparecer, tente outra porta USB ou outro cabo, escolha o modo **Transferência de arquivos** na notificação de USB e verifique se o driver USB do fabricante está instalado.

---

## 🪞 Como instalar e usar o Scrcpy

### O que é o Scrcpy?

O **scrcpy** (*screen copy*) é uma ferramenta gratuita e de código aberto que permite **espelhar a tela de um dispositivo Android no computador e interagir com ele usando o mouse e o teclado**.

Durante o desenvolvimento, ele facilita acompanhar a tela do celular no monitor e demonstrar o aplicativo (por exemplo, na gravação do vídeo) sem precisar olhar continuamente para o aparelho.

O scrcpy não é um emulador e não substitui o Flutter: o aplicativo continua sendo executado no celular conectado. Ele se comunica com o dispositivo por meio do ADB (*Android Debug Bridge*).

Repositório oficial: https://github.com/Genymobile/scrcpy

### 🪟 Windows

A forma mais simples é instalar pelo **Windows Package Manager (winget)**:

1. Conecte o celular ao computador e habilite a Depuração USB seguindo a seção anterior.
2. Abra o **PowerShell** ou o **Terminal do Windows**.
3. Execute:

```powershell
winget install --exact Genymobile.scrcpy
```

4. Aguarde a conclusão da instalação.
5. Abra um novo terminal e execute:

```powershell
scrcpy
```

A tela do celular deverá abrir em uma janela no computador.

### 🐧 Linux

Em distribuições que utilizam o APT, como Ubuntu e Debian, abra o terminal e execute:

```bash
sudo apt update
sudo apt install scrcpy
```

Em seguida, conecte o celular com a Depuração USB ativada e execute:

```bash
scrcpy
```

**Observação:** a versão disponível pode variar conforme a distribuição. Se o pacote não estiver disponível ou estiver desatualizado, consulte as instruções oficiais: https://github.com/Genymobile/scrcpy

### Usando o Scrcpy com o BookSpace

1. Suba o back-end (`docker compose up -d --build`, dentro de `backend/`).
2. Conecte o celular por USB e desbloqueie a tela.
3. Confirme a autorização de depuração USB no aparelho, se for solicitada.
4. Crie o túnel com os quatro comandos `adb reverse` da seção "Execute no celular Android".
5. Em um terminal, execute `scrcpy`.
6. Em outro terminal, na raiz do projeto, execute `flutter run -d ID_DO_DISPOSITIVO`.

O **Flutter** compila e executa o BookSpace no celular. O **Scrcpy** espelha a tela. O **túnel `adb reverse`** permite que o aplicativo acesse o back-end do computador. São três peças diferentes que funcionam em conjunto.

Para encerrar o espelhamento, feche a janela do Scrcpy ou interrompa o processo no terminal.

### 🔐 Segurança

A Depuração USB concede ao computador autorizado acesso de desenvolvimento ao dispositivo. Autorize apenas computadores confiáveis e desative a Depuração USB quando não precisar mais dela.

---

## 🗂️ Organização do projeto

```text
BookSpace/
├── lib/                          # FRONT-END (Flutter)
│   ├── components/               # Componentes reutilizáveis da interface
│   ├── core/                     # Cores, usuário, autenticador e api_config.dart
│   ├── screens/                  # Telas: home, detalhes e favoritos
│   ├── services/                 # Comunicação com a API (livros, comentários, likes)
│   └── main.dart
├── assets/images/                # Logo do aplicativo
├── pubspec.yaml                  # Configuração e dependências do Flutter
├── backend/                      # BACK-END
│   ├── docker-compose.yml        # Orquestra todos os containers
│   ├── banco/init.sql            # Cria tabelas e dados iniciais do MySQL
│   ├── dados/                    # Arquivos do MySQL (não vai para o Git)
│   ├── imagens/                  # Capas e avatares servidos pelo Nginx
│   │   ├── capas/
│   │   └── avatares/
│   ├── dockerfiles/nginx/        # Receita do container Nginx
│   ├── livros/                   # Microsserviço de livros (C#)
│   ├── comentarios/              # Microsserviço de comentários (C#)
│   └── likes/                    # Microsserviço de favoritos e curtidas (C#)
└── README.md
```

## 🧩 Comandos úteis do Flutter

| Comando | Para que serve |
|---|---|
| `flutter doctor` | Verifica o ambiente de desenvolvimento. |
| `flutter pub get` | Instala as dependências do projeto. |
| `flutter devices` | Lista os dispositivos reconhecidos pelo Flutter. |
| `flutter run -d chrome` | Executa o aplicativo no Chrome. |
| `flutter run -d ID` | Executa o aplicativo em um dispositivo específico. |
| `flutter analyze` | Analisa o código em busca de problemas. |
| `flutter clean` | Remove arquivos de compilação gerados; pode ser necessário executar `flutter pub get` novamente. |
| `adb reverse tcp:PORTA tcp:PORTA` | Cria o túnel para o celular acessar o back-end. |
| `scrcpy` | Espelha e permite controlar a tela do Android pelo computador. |

## 🩺 Problemas comuns

| Sintoma | Causa provável |
|---|---|
| "Não foi possível carregar os livros" | Back-end desligado. Rode `docker compose ps` dentro de `backend/`. |
| Funciona no Chrome, mas não no celular | O túnel `adb reverse` caiu, ou falta `usesCleartextTraffic` no manifesto. |
| Livros aparecem sem capa no celular | Falta o túnel da porta 5005. |
| Alterei o código C# e nada mudou | Faltou o `--build` no `docker compose up`. |
| Erro no `init.sql` ou dados desatualizados | O banco só é criado com `dados/` vazia. Veja "Zerar o banco". |

---

<div align="center">

**BookSpace — um espaço para descobrir sua próxima leitura.** 📖<br>
by Mariana M.

</div>