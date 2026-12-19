"""Validate target configuration locally; Swift compilation still requires Xcode."""
from pathlib import Path
import argparse
import plistlib
import re

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--generated', action='store_true')
args = parser.parse_args()
expected = [
    'App/ChatProbeApp.swift', 'App/CaptureProbe.swift',
    'Keyboard/KeyboardViewController.swift', 'Shared/ProbeSnapshot.swift',
    'project.yml', '.github/workflows/build-unsigned.yml'
]
for relative in expected:
    assert (root / relative).is_file(), relative
swift_sources = list(root.glob('App/*.swift')) + list(root.glob('Keyboard/*.swift')) + list(root.glob('Shared/*.swift'))
for path in swift_sources:
    text = path.read_text(encoding='utf-8')
    # This phase must not accidentally acquire a network/AI dependency.
    assert not re.search(r'\b(?:URLSession|URLRequest|WKWebView|NWConnection)\b', text), path.name
    assert not re.search(r'\b(?:import\s+(?:Network|WebKit)|UIPasteboard)\b', text), path.name
keyboard = (root / 'Keyboard/KeyboardViewController.swift').read_text(encoding='utf-8')
assert keyboard.count('textDocumentProxy.insertText(') == 1
assert 'insertText("收到，我看一下，稍后回复你。")' in keyboard
assert '.insertText("\\n")' not in keyboard
workflow = (root / '.github/workflows/build-unsigned.yml').read_text(encoding='utf-8')
assert 'github.event.repository.private == false' in workflow
assert 'runs-on: xcode-27\n' in workflow
assert 'workflow_dispatch:' in workflow
assert not re.search(r'^\s+(?:push|pull_request|schedule):', workflow, re.M)
assert 'secrets.' not in workflow
assert 'CODE_SIGNING_ALLOWED=NO' in workflow

if args.generated:
    def read(relative):
        with (root / relative).open('rb') as stream:
            return plistlib.load(stream)
    app = read('App/Info.plist')
    keyboard_info = read('Keyboard/Info.plist')
    assert app['UIBackgroundModes'] == ['screen-capture']
    assert app['UISupportedInterfaceOrientations'] == ['UIInterfaceOrientationPortrait']
    assert keyboard_info['NSExtension']['NSExtensionAttributes']['RequestsOpenAccess'] is False
    for info in (app, keyboard_info):
        assert info['ProbeAppGroup'] == '$(PROBE_GROUP_ID)'
    app_groups = read('App/ChatProbe.entitlements')['com.apple.security.application-groups']
    assert app_groups == read('Keyboard/ProbeKeyboard.entitlements')['com.apple.security.application-groups']
    assert app_groups == ['$(PROBE_GROUP_ID)']
    project = root / 'ChatProbe.xcodeproj/project.pbxproj'
    assert project.is_file()
    for path in swift_sources:
        assert path.name in project.read_text(encoding='utf-8'), path.name
print('STATIC_CHECK_OK: source boundaries and build configuration; not a Swift compile or device test.')
