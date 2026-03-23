from pathlib import Path
text = Path('lib/src/pages/admin_panel_page.dart').read_text(encoding='utf-8').splitlines()
for i in range(520, 610):
    print(f'{i+1:04}: {text[i]}')
