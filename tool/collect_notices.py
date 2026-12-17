"""Collect license texts from pinned local sources. Run after flutter pub get and cargo metadata."""
from pathlib import Path
import json
import re
import sys
from urllib.parse import urlparse
from urllib.request import url2pathname


def get(path):
    return Path(path).read_text('utf8').strip()


def write(path, content):
    Path(path).write_text(content.rstrip() + '\n', encoding='utf8', newline='\n')


def pkg(name):
    entry = next(p for p in config['packages'] if p['name'] == name)
    return Path(url2pathname(urlparse(entry['rootUri']).path))


config = json.loads(get('.dart_tool/package_config.json'))

def header(path):
    return get(path).split('/*', 1)[1].split('*/', 1)[0].strip()


apache = get('plugins/dynamic_color/LICENSE')
components = {
    'code_forge (including Rust editor adaptations)': get('plugins/code_forge/LICENSE'),
    'Dart QR': header('lib/ui/qr_matrix.dart'),
    'Flutter templates and ink_sparkle.frag': 'Copyright 2013 The Flutter Authors\n' +
        get(pkg('flutter').parents[1] / 'LICENSE'),
    'material_new_shapes': header('plugins/prism_ui/lib/shapes/shapes.dart'),
    'super_sliver_list': header('plugins/prism_ui/lib/sliver_list/super_sliver_list.dart'),
    'navigator_resizable': header('plugins/prism_ui/lib/navigator_resizable.dart'),
    'material_color_utilities, dynamic_color and Gradle Wrapper':
        header('plugins/prism_ui/lib/hct/hct.dart') + '\n\n' + apache,
}
# Carry Prism notices in the standalone example as well as the main host.
example = [get('NOTICE.md'), get('plugins/prism_ui/NOTICE')]
example.extend(f'{name}\n\n{content}' for name, content in components.items()
               if not name.startswith(('code_forge', 'Dart QR')))
write('example/NOTICE.txt', '\n\n'.join(example))
components['circle_flags'] = get(pkg('circle_flags') / 'LICENSE')
components['HatScripts/circle-flags'] = get('licenses/HatScripts.txt')
write('licenses/Components.txt', '\n\n'.join(
    f'{name}\n\n{content}' for name, content in components.items()
))

# Include normal dependencies transitively, including proc macros. No dev targets.
meta = json.loads(Path(sys.argv[1]).read_text('utf-8-sig'))
nodes = {n['id']: n for n in meta['resolve']['nodes']}
seen = set()


def visit(key):
    if key in seen:
        return
    seen.add(key)
    for dep in nodes[key]['deps']:
        if any(t['kind'] is None for t in dep['dep_kinds']):
            visit(dep['pkg'])


visit(meta['resolve']['root'])
pkgs = [p for p in meta['packages'] if p['id'] in seen and p['source']]
quick = next(p for p in pkgs if p['name'] == 'rquickjs')
records = {}
for p in sorted(pkgs, key=lambda item: item['id']):
    folder = Path(p['manifest_path']).parent
    name = p['name']
    texts = [get(f) for f in sorted(folder.iterdir())
             if f.is_file() and re.match(r'(?i)^(license|copyright|notice)', f.name)
             and 'apache' not in f.name.lower()]
    if name.startswith('flutter_rust_bridge'):
        assert p['version'] in pkg('flutter_rust_bridge').name
        texts.append(get(pkg('flutter_rust_bridge') / 'LICENSE'))
    if name.startswith('rquickjs-'):
        assert p['version'] == quick['version']
        texts.append(get(Path(quick['manifest_path']).parent / 'LICENSE'))
    if name == 'rquickjs-sys':
        texts.append(get(folder / 'quickjs/LICENSE'))
    if name == 'dart-sys':
        texts.extend([apache, get(folder / 'dart-sdk/LICENSE')])
    if not texts:
        raise ValueError(f'Missing notices for {name}')
    for content in texts:
        label = f"{name} {p['version']} · {p['license'] or 'see LICENSE below'}"
        records.setdefault(content, []).append(label)
write('licenses/Rust.txt',
      'Android ARM64 · Cargo normal dependency tree · includes build-time macros\n'
      'License expressions from package metadata. Where MIT or Apache is offered, '
      'MIT notices are included, except dart-sys (Apache 2.0).\n\n' +
      '\n\n'.join('\n'.join(labels) + '\n\n' + text for text, labels in records.items()))
print(f'{len(pkgs)} packages, {len(records)} distinct notices')
