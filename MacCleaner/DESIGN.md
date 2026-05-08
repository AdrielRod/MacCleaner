# Vemos Cleaner — Design System

Source of truth para decisões visuais. Sempre seguir antes de improvisar.

## Princípios

1. **Branco/preto fazem o trabalho pesado.** Estrutura, texto, dados — todos em neutro.
2. **Azul é sinal, não decoração.** Aparece só em elementos acionáveis: CTA primário, item ativo da sidebar.
3. **Pink fica de fora do produto.** É cor de marca/marketing/landing. Não usar em UI.
4. **Sentence case sempre.** Nunca Title Case, nunca ALL CAPS — exceto micro-labels (ver Tipografia).
5. **Hierarquia por tamanho/peso, não por cor.** Número-herói chama atenção pelo size + weight, não pelo blue.

## Cores

### Tokens semânticos (use estes nos componentes)

| Token | Light | Dark |
|---|---|---|
| `bg.primary` | `#FCFCFC` | `#1C1C1C` |
| `bg.sidebar` | `#F4F4F4` | `#161616` |
| `text.primary` | `#1C1C1C` | `#FCFCFC` |
| `text.secondary` | `text.primary @ 60%` | `text.primary @ 55%` |
| `text.tertiary` | `text.primary @ 40%` | `text.primary @ 40%` |
| `border` | `#1C1C1C @ 6%` | `#FCFCFC @ 6%` |
| `track` | `#1C1C1C @ 8%` | `#FCFCFC @ 8%` |
| `accent` | `#2481FF` | `#2481FF` |
| `accent.foreground` | `#FCFCFC` | `#FCFCFC` |

### Quando usar accent (azul)

- Botão primário (CTA principal de cada tela)
- Item selecionado na sidebar
- Link/ação secundária com seta (`Revisar itens →` em accent é opcional)
- Foco de input (focus ring)

**Não usar accent para:** ícones decorativos, números, badges de status, ilustrações.

### Tema padrão

Seguir o sistema do macOS (`@Environment(\.colorScheme)`). Não travar em um tema.

## Tipografia

Fonte: System (SF Pro) — `.system(size:, weight:, design: .default)`.

| Token | Size | Weight | Tracking | Uso |
|---|---|---|---|---|
| `display` | 64 | 700 | tight (-1.5) | Número-herói (ex: "47.2 GB") |
| `display.unit` | 22 | 500 | normal | Unidade ao lado do hero (em text.tertiary) |
| `title` | 18 | 600 | normal | Título de seção |
| `body` | 13 | 400 | normal | Texto base |
| `body.medium` | 13 | 500 | normal | Itens de lista, labels de dado |
| `caption` | 11 | 600 | wide (+1.5) | Micro-label uppercase ("SCAN COMPLETO") |
| `mono` | 12 | 400 | normal | Caminho de arquivo, dados técnicos |

**Regra de caso:** só `caption` é UPPERCASE. Todo o resto é sentence case.

## Espaçamento

Escala: `4 / 8 / 12 / 16 / 24 / 32 / 40`. Não usar valores fora dessa escala.

| Contexto | Valor |
|---|---|
| Padding interno de botão | `11px vertical, 24px horizontal` |
| Padding do main content | `36px vertical, 40px horizontal` |
| Padding da sidebar | `24px vertical, 14px horizontal` |
| Gap entre items de lista | `12px` |
| Gap entre seções | `32px` |

## Componentes

### Window

- Border radius externo: `12px`
- Window chrome height: `32px`
- Wordmark "VEMOS · CLEANER" no canto direito do chrome em `caption`, `text.primary @ 60%`

### Sidebar

- Width: `200px`
- Bg: `bg.sidebar`
- Border-right: `0.5px solid border`
- Items: `9px vertical, 12px horizontal`, `body`, radius `6px`
- Item ativo: bg `accent`, text `accent.foreground`
- Items inativos: text `text.primary` (light) / `text.primary @ 70%` (dark)

### Hero number

```
[caption: "SCAN COMPLETO"]                    text.primary @ 60%
[display: "47.2"] [display.unit: "GB"]        text.primary / text.tertiary
[body: "recuperáveis em 5 categorias"]        text.secondary
```

Spacing: `caption` → `display` = `10px`, `display row` → subtitle = `4px`, subtitle → próxima seção = `32px`.

### Barra de categoria

- Track: `4px height`, bg `track`, radius `2px`
- Fill: `text.primary` (preto/branco puro), mesmo radius
- Layout: `[label 130px] [bar flex] [valor 56px right-aligned]`
- Label: `body.medium`
- Valor: `body.medium` com `font-variant-numeric: tabular-nums`

### CTA primário

- Bg: `accent`, text: `accent.foreground`
- Padding: `11px vertical, 24px horizontal`
- Radius: `8px`
- Weight: `600`, size `14`

### Ação secundária

- Sem bg, sem border. Só texto + seta `→`
- Color: `text.primary`
- Padding: `11px vertical, 20px horizontal`

## Estados

- **Hover:** opacity `0.9` no CTA, bg `text.primary @ 4%` em items de sidebar
- **Active/pressed:** scale `0.98`
- **Focus:** ring `2px solid accent @ 30%`, `2px offset`
- **Disabled:** opacity `0.4`, sem hover

## Implementação SwiftUI

Tokens estão em `Theme.swift`. Sempre referenciar:

```swift
Text("47.2")
    .font(Theme.Typography.display)
    .foregroundStyle(Theme.Color.textPrimary)
```

Nunca hardcodar hex no componente — sempre via `Theme.Color`.
