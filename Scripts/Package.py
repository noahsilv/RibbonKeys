"""Build and inspect a current-user installer and a Finder disk image on macOS."""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / ".build"
RESOURCES = ROOT / "Resources"
APP = "RibbonKeys.app"
PKG_ID = "com.github.noahsilv.RibbonKeys.pkg"
CONTENTS = {
    "Contents/Info.plist",
    "Contents/MacOS/RibbonKeys",
    "Contents/Resources/AppIcon.icns",
    "Contents/Resources/LICENSE.txt",
    "Contents/_CodeSignature/CodeResources",
}


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def run(tool, *args, capture=False):
    binary = "/usr/sbin/pkgutil" if tool == "pkgutil" else "/usr/bin/" + tool
    result = subprocess.run([binary, *args], check=True, text=True,
                            stdout=subprocess.PIPE if capture else None)
    return result.stdout.strip() if capture else None


def files(path):
    result = {}
    for item in path.rglob("*"):
        require(not item.is_symlink(), f"Unexpected app symlink {item}")
        if item.is_file():
            result[item.relative_to(path).as_posix()] = sha256(item.read_bytes()).hexdigest()
    return result


def identities(env):
    team = None
    names = []
    for kind in ("Application", "Installer"):
        key = "DEVELOPER_ID_" + kind.upper()
        name = env.get(key, "")
        match = re.fullmatch(rf"Developer ID {kind}: .+ \(([A-Z0-9]{{10}})\)", name)
        require(match, f"Set {key} to the full Developer ID {kind} identity name.")
        require(team in (None, match[1]), "Both Developer ID certificates must belong to the same team.")
        team = match[1]
        names.append(name)
    require(env.get("NOTARY_PROFILE"), "Set NOTARY_PROFILE to a notarytool Keychain profile name.")
    return names[0], names[1], env["NOTARY_PROFILE"]


def preflight(app_id, installer_id, profile):
    # Check credentials before submitting the first of three artifacts.
    # Capture the Keychain listing and do not print unrelated identities.
    for kind, policy, identity in (("Application", "codesigning", app_id),
                                    ("Installer", "basic", installer_id)):
        listing = run("security", "find-identity", "-v", "-p", policy, capture=True)
        require(f'"{identity}"' in listing, f"No usable Developer ID {kind} identity in the Keychain.")
    run("xcrun", "--find", "stapler", capture=True)
    run("xcrun", "notarytool", "history", "--keychain-profile", profile, "--output-format", "json",
        capture=True)


def notarize(path, profile, ticket_target=None):
    result = json.loads(run("xcrun", "notarytool", "submit", path, "--keychain-profile",
                            profile, "--wait", "--output-format", "json", capture=True))
    require(result.get("status") == "Accepted",
            f"Apple did not accept {path.name}. Review the notary log for {result.get('id')}.")
    target = ticket_target or path
    run("xcrun", "stapler", "staple", target)
    run("xcrun", "stapler", "validate", target)


def build_installer(work, pkg, arch, version, minimum, signer):
    components = work / "components.plist"
    run("pkgbuild", "--analyze", "--root", work / "payload", components)
    entries = plistlib.loads(components.read_bytes())
    require(len(entries) == 1 and entries[0]["RootRelativeBundlePath"] == APP,
            "The installer must contain just RibbonKeys.app.")
    entries[0]["BundleIsRelocatable"] = False
    entries[0]["BundleHasStrictIdentifier"] = True
    entries[0]["BundleIsVersionChecked"] = True
    entries[0]["BundleOverwriteAction"] = "upgrade"
    components.write_bytes(plistlib.dumps(entries))
    run("pkgbuild", "--root", work / "payload", "--identifier", PKG_ID, "--version", version,
        "--install-location", "/Applications", "--component-plist", components, work / "RibbonKeys.pkg")
    distribution = work / "Distribution.xml"
    distribution.write_text((RESOURCES / "Distribution.xml").read_text().format(
        arch=arch, minimum=minimum, identifier=PKG_ID, version=version))
    options = ["--sign", signer, "--timestamp"] if signer else []
    run("productbuild", "--distribution", distribution, "--resources", RESOURCES / "Installer",
        "--package-path", work, *options, pkg)


def build_image(work, app, dmg, signer):
    folder = work / "image"
    folder.mkdir()
    run("ditto", app, folder / APP)
    (folder / "Applications").symlink_to("/Applications")
    shutil.copyfile(RESOURCES / "ReadMe.txt", folder / "Read Me.txt")
    run("hdiutil", "create", "-quiet", "-volname", "RibbonKeys", "-fs", "HFS+",
        "-srcfolder", folder, "-format", "UDZO", dmg)
    if signer:
        run("codesign", "--timestamp", "--sign", signer, dmg)
        run("codesign", "--verify", "--strict", dmg)


def verify_app(app, hashes):
    require(app.is_dir() and files(app) == hashes, "The packaged app differs from the staged app.")
    require(os.access(app / "Contents/MacOS/RibbonKeys", os.X_OK), "The app binary is not executable.")
    run("codesign", "--verify", "--strict", app)


def verify_installer(work, pkg, hashes, arch, minimum):
    expanded = work / "expanded"
    run("pkgutil", "--expand-full", pkg, expanded)
    dist = ET.parse(expanded / "Distribution")
    require(dist.find("domains").attrib == {
        "enable_anywhere": "false", "enable_localSystem": "false", "enable_currentUserHome": "true"
    }, "The installer must be restricted to the current user.")
    for name in ("Welcome.html", "Finish.html"):
        require((expanded / "Resources" / name).read_bytes() == (RESOURCES / "Installer" / name).read_bytes(),
                f"Missing or unexpected installer content in {name}.")
    require(dist.find("options").get("hostArchitectures") == arch, "Unexpected installer architecture.")
    require(dist.find(".//os-version").get("min") == minimum, "Incorrect minimum OS.")
    require(not list(expanded.rglob("Scripts")) and dist.find(".//script") is None,
            "Unexpected installer script.")
    payloads = list(expanded.glob("*/Payload"))
    require(len(payloads) == 1 and list(payloads[0].iterdir()) == [payloads[0] / APP],
            "Unexpected installer payload.")
    meta = ET.parse(payloads[0].parent / "PackageInfo").getroot()
    require(meta.get("identifier") == PKG_ID and meta.get("install-location") == "/Applications",
            "Unexpected package identifier or install path.")
    require(meta.get("relocatable") != "true" and meta.find(".//scripts") is None,
            "The installer must stay in the selected folder and contain no scripts.")
    verify_app(payloads[0] / APP, hashes)
    print("Verified a single current-user app, unchanged payload and no installer scripts.")


def verify_image(work, dmg, hashes):
    run("hdiutil", "verify", "-quiet", dmg)
    mount = work / "mounted"
    mount.mkdir()
    run("hdiutil", "attach", "-quiet", "-readonly", "-nobrowse", "-noautoopen",
        "-mountpoint", mount, dmg)
    try:
        verify_app(mount / APP, hashes)
        require(os.readlink(mount / "Applications") == "/Applications", "Incorrect Applications link.")
        require((mount / "Read Me.txt").read_bytes() == (RESOURCES / "ReadMe.txt").read_bytes(),
                "Incorrect disk image instructions.")
    finally:
        run("hdiutil", "detach", "-quiet", mount)
    print("Verified a read-only disk image, app, Applications link and instructions.")


def package(signed):
    app_id, installer_id, profile = identities(os.environ) if signed else (None, None, None)
    if signed:
        preflight(app_id, installer_id, profile)
    source = BUILD / APP
    require(source.is_dir() and not source.is_symlink(), "Run make app first.")
    require(set(files(source)) == CONTENTS, "Unexpected or missing app files. Build from a clean checkout.")
    require((source / "Contents/Resources/LICENSE.txt").read_bytes() == (ROOT / "LICENSE").read_bytes(),
            "Include the complete MIT license.")
    run("codesign", "--verify", "--strict", source)
    info = plistlib.loads((source / "Contents/Info.plist").read_bytes())
    version, minimum = info["CFBundleShortVersionString"], info["LSMinimumSystemVersion"]
    require(all(re.fullmatch(r"\d+(?:\.\d+){1,2}", n) for n in (version, minimum)), "Invalid version.")
    arch = run("lipo", "-archs", source / "Contents/MacOS/RibbonKeys", capture=True)
    require(arch in ("arm64", "x86_64"), f"Unexpected architecture {arch}")
    suffix = "" if signed else "-unsigned"
    name = f"RibbonKeys-{version}-{arch}{suffix}"
    dest = BUILD / "releases" / name
    with tempfile.TemporaryDirectory(prefix="pack-", dir=BUILD) as tmp:
        work = Path(tmp)
        (work / "payload").mkdir()
        app = work / "payload" / APP
        run("ditto", source, app)
        if signed:
            run("codesign", "--force", "--options", "runtime", "--timestamp", "--sign", app_id, app)
            run("ditto", "-c", "-k", "--keepParent", app, work / "app.zip")
            notarize(work / "app.zip", profile, app)
        hashes = files(app)
        if not signed:
            require(hashes == files(source), "The staged app differs from the local build.")
        verify_app(app, hashes)
        pkg, dmg = work / (name + ".pkg"), work / (name + ".dmg")
        build_installer(work, pkg, arch, version, minimum, installer_id)
        build_image(work, app, dmg, app_id)
        if signed:
            # Each artifact is distributed separately. Each needs its own ticket.
            for path in (pkg, dmg):
                notarize(path, profile)
            run("pkgutil", "--check-signature", pkg)
            run("codesign", "--verify", "--strict", dmg)
        verify_installer(work, pkg, hashes, arch, minimum)
        verify_image(work, dmg, hashes)
        dest.mkdir(parents=True, exist_ok=True)
        checks = work / "SHA256SUMS.txt"
        checks.write_text("".join(f"{sha256(p.read_bytes()).hexdigest()}  {p.name}\n" for p in (pkg, dmg)))
        for path in (pkg, dmg, checks):
            os.replace(path, dest / path.name)
    print(f"Ready in {dest.relative_to(ROOT)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--notarize", action="store_true", help="Sign and submit the app and downloads to Apple.")
    package(parser.parse_args().notarize)
