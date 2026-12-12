"""Build and sign the Godot macOS app, then archive the exact signed files."""
import hashlib
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DOWNLOADS = ROOT / "downloads"
ZIP = DOWNLOADS / "OrcInc-macOS.zip"


def run(*args):
    subprocess.run(args, check=True, cwd=ROOT)


def sign(app):
    # Sign only after the executable, pack and plist have their final names.
    if sys.platform == "darwin":
        identity = os.environ.get("APPLE_SIGN_IDENTITY", "-")
        profile = os.environ.get("NOTARY_PROFILE")
        if bool(profile) != (identity != "-"):
            raise ValueError("Set both APPLE_SIGN_IDENTITY and NOTARY_PROFILE for distribution")
        flags = ["--options", "runtime", "--timestamp"] if profile else ["--timestamp=none"]
        run("codesign", "--force", "--sign", identity, *flags, app)
        if profile:
            submission = app.parent.parent / "submit.zip"
            run("ditto", "-c", "-k", "--keepParent", app, submission)
            run("xcrun", "notarytool", "submit", submission, "--keychain-profile", profile, "--wait")
            run("xcrun", "stapler", "staple", app)
            run("xcrun", "stapler", "validate", app)
            run("spctl", "--assess", "--type", "execute", app)
        run("codesign", "--verify", "--strict", "--all-architectures", "--verbose=2", app)
    else:
        if os.environ.get("APPLE_SIGN_IDENTITY") or os.environ.get("NOTARY_PROFILE"):
            raise RuntimeError("Use macOS with a configured keychain for notarized releases")
        run("rcodesign", "sign", "--digest", "sha256", app)


def build(stage):
    app = stage / "OrcInc.app"
    run("godot", "--headless", "--import")
    run("godot", "--headless", "--export-release", "macOS", app)
    contents = app / "Contents"
    plist = contents / "Info.plist"
    info = plistlib.loads(plist.read_bytes())
    old = info["CFBundleExecutable"]
    exe = contents / "MacOS" / "OrcInc"
    (contents / "MacOS" / old).rename(exe)
    (contents / "Resources" / (old + ".pck")).rename(contents / "Resources" / "OrcInc.pck")
    info["CFBundleExecutable"] = "OrcInc"
    plist.write_bytes(plistlib.dumps(info))
    for path in [app, *app.rglob("*")]:
        path.chmod(0o755 if path == exe or path.is_dir() else 0o644)
    sign(app)

    for name in ("PLAY.txt", "GODOT.txt", "GODOT-COPYRIGHT.txt", "media/OFL.txt"):
        dest = stage / Path(name).name
        shutil.copyfile(ROOT / "native" / name, dest)
        dest.chmod(0o644)
    archive = stage.parent / ZIP.name
    if sys.platform == "darwin":
        run("ditto", "-c", "-k", "--sequesterRsrc", stage, archive)
    else:
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
            for path in sorted(stage.rglob("*")):
                if path.is_file():
                    z.write(path, path.relative_to(stage))
    run(sys.executable, ROOT / "tests/verify_macos.py", archive)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    sums = DOWNLOADS / "SHA256SUMS"
    lines = [f"{digest}  {ZIP.name}" if line.endswith("  " + ZIP.name) else line
             for line in sums.read_text().splitlines()]
    archive.replace(ZIP)
    sums.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    # Keep output outside the scanned Godot project until validation finishes.
    with tempfile.TemporaryDirectory(dir=DOWNLOADS) as temp:
        root = Path(temp)
        (root / ".gdignore").touch()
        package = root / "package"
        package.mkdir()
        build(package)
