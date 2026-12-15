"""Build an unsigned, current-user-only local preview. No install or launch."""
from pathlib import Path
from tempfile import TemporaryDirectory
from xml.etree import ElementTree as ET
import argparse
import hashlib
import plistlib
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.build'
INFO = plistlib.loads((ROOT / 'Info.plist').read_bytes())
IDENTITY = INFO['CFBundleIdentifier']
VERSION = INFO['CFBundleVersion']
NAME = 'AltKeysLite'
PKG = BUILD / (NAME + '-' + VERSION + '-office-preview-arm64-unsigned.pkg')
COMPONENT = IDENTITY + '.pkg'


def run(*args):
    subprocess.run([str(x) for x in args], check=True, cwd=ROOT)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok, text):
    if not ok:
        raise RuntimeError(text)


def check_bundle(bundle):
    content = bundle / 'Contents'
    require(plistlib.loads((content / 'Info.plist').read_bytes()) == INFO, 'Unexpected app metadata')
    require(IDENTITY == "com.altkeyslite.excel", 'Wrong application identifier')
    require((content / 'Resources/LICENSE').read_bytes() == (ROOT/'LICENSE').read_bytes(), 'Missing license')
    binary = content / 'MacOS' / NAME
    run('/usr/bin/codesign', '--verify', '--strict', '--all-architectures', bundle)
    arch = subprocess.check_output(['/usr/bin/lipo','-archs',str(binary)],text=True).strip()
    require(arch == 'arm64', 'Unexpected architecture')
    return digest(binary)


def verify(pkg, work, binary_sha=None):
    dest = work / 'inspection'
    run('/usr/sbin/pkgutil','--expand-full',pkg,dest)
    dist = ET.parse(dest / 'Distribution').getroot()
    domains = dist.find('domains')
    require(domains is not None and domains.get('enable_currentUserHome') == 'true' and
            domains.get('enable_anywhere') == 'false' and domains.get('enable_localSystem') == 'false',
            'Invalid install domain')
    require(dist.find('options').get('require-scripts') == 'false' and
            dist.find('options').get('hostArchitectures') == 'arm64' and
            dist.find('.//os-version').get('min') == INFO['LSMinimumSystemVersion'], 'Platform check missing')
    require(not list(dest.rglob('Scripts')) and not dist.findall('.//script'), 'Unexpected installer scripts')
    resources = dest / 'Resources'
    expected_pages = {'Welcome.html', 'Finish.html'}
    require(not any(path.is_symlink() for path in dest.rglob('*')), 'Unexpected link in package')
    require({p.name for p in resources.iterdir()} == expected_pages, 'Unexpected installer resources')
    for name in expected_pages:
        require((resources / name).read_bytes() == (ROOT / 'package/resources' / name).read_bytes(),
                'Installer page differs from source: ' + name)
    packages = list(dest.glob('*.pkg'))
    require(len(packages) == 1, 'Expected one component')
    part = ET.parse(packages[0] / 'PackageInfo').getroot()
    require(part.get('identifier') == COMPONENT and part.get('version') == VERSION and
            part.get('install-location') == '/Applications' and part.get('relocatable') == 'false' and
            part.find('scripts') is None and part.get('postinstall-action') == 'none', 'Invalid component')
    payload = packages[0] / 'Payload'
    require([p.name for p in payload.iterdir()] == [NAME+'.app'], 'Extra installation payload')
    expected = {'Info.plist','MacOS/AltKeysLite','Resources/LICENSE','_CodeSignature/CodeResources'}
    contents = payload / (NAME + '.app') / 'Contents'
    require({str(f.relative_to(contents)) for f in contents.rglob('*') if f.is_file()} == expected,
            'Unexpected files inside application')
    actual = check_bundle(payload / (NAME+'.app'))
    require(binary_sha is None or actual == binary_sha, 'Packaged binary differs from signed app')
    print('PASS one current-user app, no installer scripts, arm64, strict ad hoc verification')
    print('Signed executable SHA256',actual)


def build(work):
    staging = work / 'root'
    bundle = staging / (NAME+'.app')
    content = bundle / 'Contents'
    (content / 'MacOS').mkdir(parents=True)
    (content / 'Resources').mkdir()
    shutil.copyfile(ROOT / 'Info.plist',content / 'Info.plist')
    shutil.copyfile(ROOT / 'LICENSE',content / 'Resources/LICENSE')
    binary = content / 'MacOS' / NAME
    shutil.copyfile(BUILD / NAME,binary)
    binary.chmod(0o755)
    run('/usr/bin/codesign','--force','--sign','-','--timestamp=none','--identifier',IDENTITY,bundle)
    sha = check_bundle(bundle)
    options = work / 'component.plist'
    options.write_bytes(plistlib.dumps([dict(BundleHasStrictIdentifier=True, BundleIsRelocatable=False,
        BundleIsVersionChecked=True, BundleOverwriteAction='upgrade', RootRelativeBundlePath=bundle.name)]))
    run('/usr/bin/pkgbuild','--root',staging,'--component-plist',options,'--identifier',COMPONENT,
        '--version',VERSION,'--install-location','/Applications','--ownership','recommended',work / 'AltKeysLite.pkg')
    product = work / PKG.name
    run('/usr/bin/productbuild','--distribution',ROOT/'package/Distribution.xml',
        '--resources',ROOT/'package/resources','--package-path',work,product)
    verify(product,work,sha)
    product.replace(PKG)
    PKG.with_suffix('.pkg.sha256').write_text(digest(PKG) + '  ' + PKG.name + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--verify',action='store_true')
    args = parser.parse_args()
    BUILD.mkdir(exist_ok=True)
    with TemporaryDirectory(prefix='AltKeysLite-package.',dir=BUILD) as temp:
        work = Path(temp)
        if args.verify:
            require(PKG.with_suffix('.pkg.sha256').read_text() == digest(PKG) + '  ' + PKG.name + '\n',
                    'Package checksum mismatch')
            verify(PKG,work)
        else:
            build(work)
    print('Package SHA256',digest(PKG),PKG.name)


if __name__ == '__main__':
    main()
