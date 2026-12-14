"""Exercise release safeguards with fake identities and no actual Apple submissions."""
import importlib.util
from pathlib import Path
import tempfile
from unittest.mock import patch, call

path = Path(__file__).resolve().parents[1] / "Scripts" / "Package.py"
spec = importlib.util.spec_from_file_location("packaging_script", path)
pkg = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pkg)


def rejects(fn, *args):
    try:
        fn(*args)
    except SystemExit:
        return
    raise AssertionError(f"{fn.__name__} unexpectedly succeeded")


env = {
    "DEVELOPER_ID_APPLICATION": "Developer ID Application: Example (ABCDE12345)",
    "DEVELOPER_ID_INSTALLER": "Developer ID Installer: Example (ABCDE12345)",
    "NOTARY_PROFILE": "example-profile",
}
app, installer, profile = pkg.identities(env)
for key in env:
    rejects(pkg.identities, {k: v for k, v in env.items() if k != key})
rejects(pkg.identities, dict(env, DEVELOPER_ID_INSTALLER=installer.replace("ABCDE", "FGHIJ")))
rejects(pkg.identities, dict(env, DEVELOPER_ID_APPLICATION="-"))
with patch.object(pkg, "run", return_value="") as mock:
    rejects(pkg.preflight, app, installer, profile)
    assert mock.call_count == 1 and mock.call_args[0][0] == "security"
with patch.object(pkg, "run", side_effect=[f'"{app}"', f'"{installer}"', "/path/to/stapler", "{}"]) as mock:
    pkg.preflight(app, installer, profile)
    assert mock.call_args[0][:3] == ("xcrun", "notarytool", "history")
asset = Path("test.dmg")
with patch.object(pkg, "run", return_value='{"status": "Invalid", "id": "example"}') as mock:
    rejects(pkg.notarize, asset, profile)
    assert mock.call_count == 1
with patch.object(pkg, "run", return_value='{"status": "Accepted"}') as mock:
    pkg.notarize(asset, profile)
    assert mock.call_args_list[1:] == [call("xcrun", "stapler", op, asset) for op in ("staple", "validate")]
with tempfile.TemporaryDirectory(prefix="RibbonKeys-package-test-") as tmp:
    root = Path(tmp)
    original = root / "fixture"
    original.write_bytes(b"before")
    hashes = pkg.files(root)
    original.write_bytes(b"after")
    rejects(pkg.verify_app, root, hashes)
    (root / "unexpected").symlink_to(original)
    rejects(pkg.files, root)
print("PASS signing preflight, team mismatch, mock acceptance and rejection, payload changes and symlinks")
