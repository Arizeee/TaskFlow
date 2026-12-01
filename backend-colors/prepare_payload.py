from pathlib import Path
import re
import zipfile
from datetime import datetime

root = Path('D:/Laragon/www/taskflow-api')
stage = Path(__file__).parent / 'payload'
backup = Path(__file__).parent / ('backend-before-colors-' + datetime.now().strftime('%Y%m%d-%H%M%S') + '.zip')
specs = {
    'Note': {'color': "['sometimes', 'required', Rule::in(['default', 'yellow', 'green', 'blue', 'pink', 'purple', 'orange'])]"},
    'Habit': {
        'color': "['sometimes', 'required', Rule::in(['blue', 'violet', 'teal', 'amber', 'red', 'green'])]",
        'icon': "['sometimes', 'required', Rule::in(['run', 'book', 'water', 'journal', 'study', 'meditate', 'sleep', 'eat', 'save', 'music'])]",
    },
    'Schedule': {'category_id': "['sometimes', 'nullable', 'integer', Rule::exists('categories', 'id')->where('user_id', $this->user()->id)]"},
}

with zipfile.ZipFile(backup, 'w', zipfile.ZIP_DEFLATED) as archive:
    for model, fields in specs.items():
        paths = [f'app/Models/{model}.php', f'app/Http/Requests/{model}/Store{model}Request.php',
                 f'app/Http/Resources/{model}Resource.php', f'app/Http/Controllers/Api/{model}Controller.php']
        for relative in paths:
            path = root / relative
            original = path.read_text(encoding='utf-8-sig')
            archive.writestr(relative, original)
            text = original
            if '/Models/' in relative:
                text = text.replace('#[Fillable([', '#[Fillable([\n' + ''.join(f"    '{field}',\n" for field in fields), 1)
            elif '/Requests/' in relative:
                text = text.replace('        return [', '        return [\n' + ''.join(f"            '{field}' => {rule},\n" for field, rule in fields.items()), 1)
            elif '/Resources/' in relative:
                text = text.replace('        return [', '        return [\n' + ''.join(f"            '{field}' => $this->{field},\n" for field in fields), 1)
            else:
                # Only the multi-line create/update allowlists, never pin-only updates.
                text, count = re.subn(r"(safe\(\)->only\(\[\n)([ \t]+)",
                    lambda m: m[1] + ''.join(m[2] + f"'{field}',\n" for field in fields) + m[2], text)
                if count != 2:
                    raise RuntimeError(f'Expected two write allowlists in {relative}, got {count}')
            if text == original:
                raise RuntimeError(f'No change in {relative}')
            target = stage / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(text, encoding='utf-8')
print(f'Prepared 12 backend source files. Backup: {backup}')
