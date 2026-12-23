# Integracao com OpenBoard

## Caminhos de Deploy
- **Windows (usuario):** `%LocalAppData%\OpenBoard\interactive content\`
- **Windows (sistema):** `C:\Program Files\OpenBoard\library\interactivities\`
- **Linux (usuario):** `~/.local/share/OpenBoard/interactive content/`
- **Linux (sistema):** `/usr/share/openboard/library/interactivities/`
- **macOS:** `/Applications/OpenBoard.app/Contents/Resources/library/interactivities/`

## API JavaScript
- Objeto global: `window.sankore`
- Desativar drop: `window.sankore.enableDropOnWidget(false)`