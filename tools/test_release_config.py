"""Prevent publishing stale version metadata or credentials with source."""
import configparser
from pathlib import Path
import re
c = configparser.ConfigParser(interpolation=None)
c.read('export_presets.cfg')
options = c['preset.0.options']
script = Path('game/scripts/app_updates.gd').read_text()
code = int(re.search(r'const VERSION_CODE := (\d+)', script)[1])
name = re.search(r'const VERSION_NAME := "([^"]+)"', script)[1]
assert options.getint('version/code') == code
assert options['version/name'].strip('"') == name
assert options['permissions/internet'] == 'true'
assert options['gradle_build/compress_native_libraries'] == 'true'
assert 'android.permission.REQUEST_INSTALL_PACKAGES' in options['permissions/custom_permissions']
assert options['package/unique_name'] == '"org.bunker.prototype"'
# ProjectSettings reports application/config/version in crash logs and on the
# engine splash; it drifted to 0.42.0 until 0.53 because nothing checked it.
project = Path('project.godot').read_text()
project_version = re.search(r'^config/version="([^"]+)"$', project, re.MULTILINE)[1]
assert project_version == name, f'project.godot version {project_version} != {name}'
print('Release version, project version, package ID and Internet permission verified')
