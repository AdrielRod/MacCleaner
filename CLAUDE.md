# Vemos Cleaner

macOS app pra limpeza focada em devs (DerivedData, node_modules órfãos, Docker, Homebrew, caches). SwiftUI nativo, single window.

## Stack

- macOS 15+, Swift 6, SwiftUI
- Xcode 16 (file system synchronized groups — arquivos `.swift` adicionados na pasta de sources aparecem automaticamente no projeto)
- Sem dependências externas. Tudo nativo.

## Layout de pastas

A pasta do projeto é triplo-aninhada (artefato de criação no Xcode):

```
MacCleaner/                          ← raiz (CLAUDE.md, DESIGN.md, .mcp.json, .claude/)
└── MacCleaner/                      ← MacCleaner.xcodeproj fica aqui
    ├── MacCleaner.xcodeproj
    └── MacCleaner/                  ← sources Swift
        ├── MacCleanerApp.swift
        ├── ContentView.swift
        ├── Theme.swift
        ├── Scanner.swift            ← protocolo + helpers (directorySize, runCommand, trashItems, parseSizeString)
        ├── ScannerListViewModel.swift
        ├── SidebarView.swift / OverviewView.swift / CategoryDetailView.swift / CategoryBar.swift / ConfirmCleanView.swift
        ├── XcodeDerivedDataScanner.swift / NodeModulesScanner.swift / DockerScanner.swift / HomebrewScanner.swift / UserCachesScanner.swift
        └── MacCleaner.entitlements  ← sandbox = false (necessário pra acessar ~/Library/Developer, rodar brew/docker)
```

## Build

```bash
xcodebuild -project MacCleaner/MacCleaner.xcodeproj \
  -scheme MacCleaner -configuration Debug -destination 'platform=macOS' \
  build CODE_SIGNING_ALLOWED=NO
```

(Rodar a partir da raiz do repo.)

Após build, filtrar com `grep -E "(error:|warning:|BUILD)"`. Se XcodeBuildMCP estiver disponível, prefira-o ao shell.

## Arquitetura

- **Scanner protocol** (`Scanner.swift`): cada categoria implementa `scan()` → `ScanResult` e `clean([ScanItem])`. Default `isReversible: true`. Override pra `false` quando usa shell out destrutivo (Homebrew, Docker).
- **ScannerListViewModel** (`@MainActor`): registro fixo dos 5 scanners, `sidebarSelection`, `scanAll()` em paralelo via `TaskGroup`, `cleanSelected()` remove apenas itens selecionados (mantém o resto na lista).
- **ScannerEntry**: estado por scanner (`status`, `result`, `selectedItemIDs`, `isExpanded`). `nonisolated let scanner` + `nonisolated var id` pra satisfazer `Identifiable` sob Swift 6.

## Convenções

- **Itens trash-recuperáveis** sempre que possível (`trashItems` em `Scanner.swift`). Shell-out (`brew cleanup`, `docker prune`) é irreversível — marcar `isReversible = false` e isso aparece com badge laranja no `ConfirmCleanView`.
- **Confirmação modal antes de limpar.** Nunca remova esse passo.
- **Cancel é default action** (`.cancelAction`). Clean usa `⇧⌘C`, nunca `.defaultAction` — evita Enter destruir tudo.
- **Branding**: nome do produto é "Vemos Cleaner" (wordmark "Vemos · Cleaner"). O target Xcode segue chamado `MacCleaner` por enquanto.

## Design system

Tudo em `DESIGN.md`. Resumo:
- Tokens em `Theme.swift` (cores adaptativas via `NSColor(name: nil, dynamicProvider:)`, tipografia via `FontStyle` + `.fontStyle(_:)`).
- Azul `#2481FF` só em CTA primário e item ativo da sidebar. Preto/branco fazem o resto.
- Sentence case sempre. UPPERCASE só em `caption` (com tracking +1.5).
- Escala de spacing fixa: 4/8/12/16/24/32/40.

**Antes de criar um componente novo, ler `DESIGN.md` e usar tokens — não hardcode hex/sizes.**

## DON'T

- Não reativar `com.apple.security.app-sandbox`. Quebra todos os scanners (DerivedData, Caches, shell-out).
- Não use `.defaultAction` em botões destrutivos.
- Não adicione "scanner genérico de arquivos grandes/duplicados" — outros apps fazem melhor; nosso diferencial é foco em dev.
- Não crie `docs/PRD.md`, `specs/`, `tasks/`. Projeto é solo, doc cerimonial não vai ser mantido.
