"""Guards for the export presets documented in docs/DESKTOP_CONTROLS.md.

The browser build only works with the Compatibility renderer and a
single-threaded template, Android must stay preset 0 (the release workflows
read ``preset.0.options``), and the desktop presets must ship the content JSON
while skipping developer files.

Run with ``python3 tools/test_export_presets.py``.
"""
import configparser
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PRESETS = configparser.ConfigParser(interpolation=None)
PRESETS.read(ROOT / 'export_presets.cfg')
PROJECT = (ROOT / 'project.godot').read_text(encoding='utf-8')
FAILURES = []


def check(condition: bool, message: str) -> None:
    if not condition:
        FAILURES.append(message)
        print('FAIL:', message)


def preset_sections():
    names = [section for section in PRESETS.sections() if not section.endswith('.options')]
    return sorted(names, key=lambda name: int(name.split('.')[1]))


def unquote(value: str) -> str:
    return value.strip().strip('"')


def name_of(section: str) -> str:
    return unquote(PRESETS[section].get('name', ''))


def path_of(section: str) -> str:
    return unquote(PRESETS[section].get('export_path', ''))


def main() -> int:
    sections = preset_sections()
    by_name = {name_of(section): section for section in sections}
    check(bool(sections) and name_of(sections[0]) == 'Android',
          'Android stays preset.0: the release workflows parse preset.0.options')
    for name in ('Android', 'Web', 'Windows Desktop', 'Linux'):
        check(name in by_name, f'preset present: {name}')
    if 'Web' not in by_name:
        return report()

    web = PRESETS[by_name['Web'] + '.options']
    check(web.get('variant/thread_support', 'true') == 'false',
          'the web build stays single-threaded, so it needs no SharedArrayBuffer')
    check(web.get('progressive_web_app/enabled', 'true') == 'false',
          'the web build is not a PWA')
    check(web.get('progressive_web_app/ensure_cross_origin_isolation_headers', 'true') == 'false',
          'no COOP/COEP headers are requested for the single-threaded build')
    check(web.get('html/focus_canvas_on_start', 'false') == 'true',
          'the browser canvas takes keyboard focus on start')
    check(path_of(by_name['Web']).endswith('/index.html'),
          'the web export keeps the index.html name the loader expects')

    for name in ('Windows Desktop', 'Linux'):
        if name not in by_name:
            continue
        section = PRESETS[by_name[name]]
        options = PRESETS[by_name[name] + '.options']
        check(section.getboolean('runnable', fallback=False), f'{name} preset is runnable')
        check(options.get('binary_format/embed_pck', 'false') == 'true',
              f'{name} embeds the .pck, so one file can be shared')
        check('data/*.json' in section.get('include_filter', ''),
              f'{name} ships data/*.json')
        check('tools/*' in section.get('exclude_filter', ''),
              f'{name} skips developer files')

    windows_path = path_of(by_name['Windows Desktop']) if 'Windows Desktop' in by_name else ''
    linux_path = path_of(by_name['Linux']) if 'Linux' in by_name else ''
    check(windows_path.endswith('.exe'), 'the Windows preset writes an .exe')
    check(linux_path.endswith('.x86_64'), 'the Linux preset writes an executable')

    check(re.search(r'^renderer/rendering_method="gl_compatibility"', PROJECT, re.M) is not None,
          'the project keeps the Compatibility renderer required by the web export')
    check(re.search(r'^window/stretch/mode="canvas_items"', PROJECT, re.M) is not None,
          'the HUD keeps scaling with canvas_items')
    return report()


def report() -> int:
    if FAILURES:
        print(f'Export preset failures: {len(FAILURES)}')
        return 1
    print('Export presets: Android, Web (single-threaded), Windows, Linux verified')
    return 0


if __name__ == '__main__':
    sys.exit(main())
