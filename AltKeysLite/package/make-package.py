"""Build a current-user-only preview or notarized update. No install or launch."""
from pathlib import Path
from tempfile import TemporaryDirectory
from xml.etree import ElementTree as ET
import argparse
import hashlib
import os
import plistlib
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / '.build'
INFO = plistlib.loads((ROOT / 'Info.plist').read_bytes())
IDENTITY = INFO['CFBundleIdentifier']
VERSION = INFO['CFBundleVersion']
NAME = 'AltKeysLite'
PKG = BUILD / (NAME + '-' + VERSION + '-office-preview-arm64-unsigned.pkg')
RELEASE = BUILD / (NAME + '-' + INFO['CFBundleShortVersionString'] + '-user.pkg')
REQUIREMENT = ROOT / 'package/DeveloperID.requirement'
COMPONENT = IDENTITY + '.pkg'


def run(*args):
    subprocess.run([str(x) for x in args], check=True, cwd=ROOT)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok, text):
    if not ok:
        raise RuntimeError(text)


def check_release_identity(bundle):
    # Extracted from the signed 1.1.0 user package. Check the prior rule AND
    # keep the new rule stable for the next update. Never override the DR.
    run('/usr/bin/codesign', '--verify', '--strict', '-R', REQUIREMENT, bundle)
    rule = subprocess.check_output(['/usr/bin/codesign', '-d', '-r-', bundle], text=True).strip()
    require(rule == 'designated => ' + REQUIREMENT.read_text().strip(),
            'Developer ID requirement changed. Check Accessibility continuity before releasing.')


def check_bundle(bundle, release=False):
    content = bundle / 'Contents'
    require(plistlib.loads((content / 'Info.plist').read_bytes()) == INFO, 'Unexpected app metadata')
    require(IDENTITY == "com.altkeyslite.excel", 'Wrong application identifier')
    require((content / 'Resources/LICENSE').read_bytes() == (ROOT/'LICENSE').read_bytes(), 'Missing license')
    binary = content / 'MacOS' / NAME
    run('/usr/bin/codesign', '--verify', '--strict', '--all-architectures', bundle)
    if release:
        check_release_identity(bundle)
    arch = subprocess.check_output(['/usr/bin/lipo','-archs',str(binary)],text=True).strip()
    require(arch == 'arm64', 'Unexpected architecture')
    return digest(binary)


def verify(pkg, work, binary_sha=None, release=False):
    dest = work / 'inspection'
    run('/usr/sbin/pkgutil','--expand-full',pkg,dest)
    dist = ET.parse(dest / 'Distribution').getroot()
    domains = dist.find('domains')
    require(domains is not None and domains.get('enable_currentUserHome') == 'true' and
            domains.get('enable_anywhere') == 'false' and domains.get('enable_localSystem') == 'false',
            'Invalid install domain')
    available = subprocess.check_output(['/usr/sbin/installer', '-pkg', pkg, '-dominfo'], text=True)
    require(available.split() == ['CurrentUserHomeDirectory'], 'Unexpected Installer domain')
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
            part.find('scripts') is None and part.get('postinstall-action') == 'none' and
            part.find('upgrade-bundle/bundle').get('id') == IDENTITY and
            part.find('strict-identifier/bundle').get('id') == IDENTITY, 'Invalid component')
    payload = packages[0] / 'Payload'
    require([p.name for p in payload.iterdir()] == [NAME+'.app'], 'Extra installation payload')
    expected = {'Info.plist','MacOS/AltKeysLite','Resources/LICENSE','_CodeSignature/CodeResources'}
    if release:
        expected.add('CodeResources')  # Stapled app ticket
    contents = payload / (NAME + '.app') / 'Contents'
    require({str(f.relative_to(contents)) for f in contents.rglob('*') if f.is_file()} == expected,
            'Unexpected files inside application')
    bundle = payload / (NAME+'.app')
    actual = check_bundle(bundle, release)
    require(binary_sha is None or actual == binary_sha, 'Packaged binary differs from signed app')
    if release:
        run('/usr/sbin/pkgutil', '--check-signature', pkg)
        for item, kind in [(bundle, 'execute'), (pkg, 'install')]:
            run('/usr/bin/xcrun', 'stapler', 'validate', item)
            run('/usr/sbin/spctl', '--assess', '--type', kind, '-vv', item)
        print('PASS stable Developer ID, notarization tickets and Gatekeeper')
    print('PASS one current-user app, no installer scripts, arm64, strict signature verification')
    print('Signed executable SHA256',actual)


def build(work, pkg, release):
    if release:
        # Reuse the repository's Keychain preflight and notarization helpers.
        sys.path.insert(0, str(ROOT.parent))
        from Scripts.Package import identities, preflight, notarize
        app_id, installer_id, profile = identities(os.environ)
        preflight(app_id, installer_id, profile)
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
    if release:
        run('/usr/bin/codesign', '--force', '--options', 'runtime', '--timestamp', '--sign', app_id, bundle)
    else:
        run('/usr/bin/codesign','--force','--sign','-','--timestamp=none','--identifier',IDENTITY,bundle)
    sha = check_bundle(bundle, release)
    if release:
        archive = work / (bundle.name + '.zip')
        run('/usr/bin/ditto', '-c', '-k', '--keepParent', bundle, archive)
        notarize(archive, profile, bundle)
    options = work / 'component.plist'
    options.write_bytes(plistlib.dumps([dict(BundleHasStrictIdentifier=True, BundleIsRelocatable=False,
        BundleIsVersionChecked=True, BundleOverwriteAction='upgrade', RootRelativeBundlePath=bundle.name)]))
    run('/usr/bin/pkgbuild','--root',staging,'--component-plist',options,'--identifier',COMPONENT,
        '--version',VERSION,'--install-location','/Applications','--ownership','recommended',work / 'AltKeysLite.pkg')
    product = work / pkg.name
    signing = ['--sign', installer_id, '--timestamp'] if release else []
    run('/usr/bin/productbuild','--distribution',ROOT/'package/Distribution.xml',
        '--resources',ROOT/'package/resources','--package-path',work,*signing,product)
    if release:
        notarize(product, profile)
    verify(product,work,sha,release)
    product.replace(pkg)
    pkg.with_suffix('.pkg.sha256').write_text(digest(pkg) + '  ' + pkg.name + '\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--verify',action='store_true')
    parser.add_argument('--release',action='store_true',help='Use Developer ID and Apple notarization')
    args = parser.parse_args()
    pkg = RELEASE if args.release else PKG
    BUILD.mkdir(exist_ok=True)
    with TemporaryDirectory(prefix='AltKeysLite-package.',dir=BUILD) as temp:
        work = Path(temp)
        if args.verify:
            require(pkg.with_suffix('.pkg.sha256').read_text() == digest(pkg) + '  ' + pkg.name + '\n',
                    'Package checksum mismatch')
            verify(pkg,work,release=args.release)
        else:
            build(work,pkg,args.release)
    print('Package SHA256',digest(pkg),pkg.name)


if __name__ == '__main__':
    main()
