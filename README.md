# 📦 EasyStocktake

Aplicativo Flutter para realizar **inventário físico de produtos (SKUs)** de forma prática e eficiente.

## 🚀 Funcionalidades

### ✅ Gestão de Inventário
- Criar e gerenciar múltiplos inventários
- Abrir e fechar inventários com controle de status
- Histórico completo de inventários anteriores

### 📋 Importação de Produtos
- Importar lista de SKUs via **CSV** ou **Excel (.xlsx)**
- Campos: SKU, EAN, Descrição, Localização, Quantidade Teórica

### 📱 Tela de Contagem Otimizada
- Escaneamento de código de barras (EAN)
- Fluxo: **Localização → Leitura EAN → Quantidade**
- Interface simplificada para máxima produtividade

### ⚠️ Gestão de Divergências
- Sistema de **3 contagens** para divergências:
  - 1ª e 2ª contagem: Operadores diferentes
  - 3ª contagem: Somente Supervisor
- Lista de produtos com divergência pendente

### 👥 Perfis de Usuário
- **Operador**: Realiza contagens e importações
- **Supervisor**: Acesso total + 3ª contagem de divergências

### 📊 Exportação de Relatórios
- Relatório completo em **Excel (.xlsx)**
- Inclui: SKU, EAN, Descrição, Localização, Quantidade Teórica, Quantidade Contada, Diferença

### 🔐 Autenticação
- Login via **Microsoft Entra** (Azure AD)
- Login de desenvolvimento para testes

### 🎨 Interface
- Material Design 3
- Suporte a **Dark Mode**
- Interface responsiva e intuitiva

## 📁 Estrutura do Projeto

```
lib/
├── database/           # SQLite helper
│   └── database_helper.dart
├── models/             # Modelos de dados
│   ├── count.dart
│   ├── inventory.dart
│   ├── product.dart
│   └── user.dart
├── providers/          # Gerenciamento de estado (Provider)
│   ├── auth_provider.dart
│   ├── count_provider.dart
│   ├── inventory_provider.dart
│   └── theme_provider.dart
├── screens/            # Telas do aplicativo
│   ├── login_screen.dart
│   ├── home_screen.dart
│   ├── count_screen.dart
│   ├── products_screen.dart
│   ├── divergences_screen.dart
│   └── ...
├── services/           # Lógica de negócio
│   ├── auth_service.dart
│   ├── count_service.dart
│   ├── import_export_service.dart
│   └── inventory_service.dart
├── utils/              # Utilitários
│   ├── app_theme.dart
│   └── constants.dart
├── widgets/            # Componentes reutilizáveis
│   ├── stat_card.dart
│   ├── product_card.dart
│   └── ...
└── main.dart           # Ponto de entrada
```

## 🛠️ Configuração

### Pré-requisitos
- Flutter SDK ^3.7.2
- Dart SDK ^3.7.2
- Android Studio / VS Code

### Instalação

1. Clone o repositório
2. Instale as dependências:
```bash
flutter pub get
```

3. Configure o Microsoft Entra (Azure AD):
   - Edite `lib/utils/constants.dart`
   - Substitua `YOUR_CLIENT_ID_HERE` e `YOUR_TENANT_ID_HERE` pelos seus valores

### Executar

```bash
# Modo debug
flutter run

# Build Android
flutter build apk

# Build iOS
flutter build ios
```

## 📝 Formato de Importação

### CSV
```csv
SKU,EAN,Descrição,Localização,Quantidade Teórica
SKU001,7891234567890,Produto Exemplo,A-01-01,100
```

### Excel
| SKU | EAN | Descrição | Localização | Quantidade Teórica |
|-----|-----|-----------|-------------|-------------------|
| SKU001 | 7891234567890 | Produto Exemplo | A-01-01 | 100 |

## 🔧 Tecnologias

- **Flutter** - Framework de UI
- **Provider** - Gerenciamento de estado
- **SQLite (sqflite)** - Banco de dados local
- **go_router** - Navegação
- **aad_oauth** - Autenticação Microsoft Entra
- **excel** - Manipulação de arquivos Excel
- **flutter_barcode_scanner** - Leitura de códigos de barras

## 📄 Licença

Este projeto é privado e destinado ao uso interno.

---

Desenvolvido com ❤️ usando Flutter
