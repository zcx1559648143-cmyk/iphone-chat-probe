"""Package only a successful Xcode build; never pretend source is an IPA."""
from pathlib import Path
import plistlib
import zipfile

root = Path(__file__).resolve().parents[1]
app = root / 'build/Build/Products/Release-iphoneos/ChatProbe.app'
if not app.is_dir():
    raise SystemExit('No compiled ChatProbe.app. Run Xcode build on macOS first.')
with (app / 'Info.plist').open('rb') as stream:
    info = plistlib.load(stream)
executable = app / info['CFBundleExecutable']
if not executable.is_file():
    raise SystemExit('Missing compiled executable; refusing to create IPA.')
extension = app / 'PlugIns/ProbeKeyboard.appex'
if not extension.is_dir():
    raise SystemExit('Keyboard extension was not embedded; refusing to create IPA.')
output = root / 'build/ChatProbe-unsigned.ipa'
with zipfile.ZipFile(output, 'w', zipfile.ZIP_DEFLATED) as archive:
    for path in sorted(app.rglob('*')):
        if path.is_file():
            archive.write(path, (Path('Payload/ChatProbe.app') / path.relative_to(app)).as_posix())
with zipfile.ZipFile(output) as archive:
    if archive.testzip():
        raise SystemExit('IPA ZIP integrity check failed.')
print('Built unsigned development payload. This IPA still requires valid local signing.')
print(output.name)
