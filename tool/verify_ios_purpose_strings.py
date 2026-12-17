"""Reject an iOS app whose code asks for location without a purpose string.

App Store Connect warns ITMS-90683 when a binary in the app can ask for a
permission whose purpose string the bundle's Info.plist lacks, even if the app
never makes the request. The upload output doesn't show the warning, so this
checks the archived app before it is uploaded.

    python3 tool/verify_ios_purpose_strings.py <path/to/Runner.app>

Apple doesn't publish which APIs it looks for, so a pass is necessary, not
sufficient. Merely linking CoreLocation doesn't trigger the warning; the
request selectors below do.
"""
from pathlib import Path
import plistlib
import sys

# A selector found in a Mach-O, and the Info.plist key its bundle then needs.
RULES = (
    (b"requestWhenInUseAuthorization", "NSLocationWhenInUseUsageDescription"),
    (b"requestAlwaysAuthorization", "NSLocationAlwaysAndWhenInUseUsageDescription"),
)

# Thin and universal Mach-O headers, in either byte order.
MACH_O_MAGIC = {
    bytes.fromhex(magic)
    for magic in ("feedface", "cefaedfe", "feedfacf", "cffaedfe", "cafebabe", "bebafeca")
}


def mach_o_files(app):
    for path in sorted(app.rglob("*")):
        if path.is_file() and not path.is_symlink():
            with path.open("rb") as file:
                if file.read(4) in MACH_O_MAGIC:
                    yield path


def owning_bundle(app, binary):
    """The app extension that contains the binary, or the app itself."""
    for parent in binary.relative_to(app).parents:
        if parent.suffix == ".appex":
            return app / parent
    return app


def info_plist(bundle):
    path = bundle / "Info.plist"
    if not path.is_file():
        return {}
    with path.open("rb") as file:
        return plistlib.load(file)


def check(app):
    """Return a report line for each rule, and the problems found."""
    binaries = list(mach_o_files(app))
    if not binaries:
        raise SystemExit(f"No Mach-O binaries in {app}: is it an app bundle?")
    contents = {binary: binary.read_bytes() for binary in binaries}
    report, problems = [], []
    for selector, key in RULES:
        callers = [binary for binary, data in contents.items() if selector in data]
        name = selector.decode()
        if not callers:
            report.append(f"{key}: not needed, no binary contains {name}")
            continue
        missing = [binary for binary in callers if not info_plist(owning_bundle(app, binary)).get(key)]
        where = ", ".join(str(binary.relative_to(app)) for binary in (missing or callers))
        if missing:
            problems.append(f"{key} is missing, but {name} is in {where}")
        else:
            report.append(f"{key}: present for {name} in {where}")
    return len(binaries), report, problems


def main(argv):
    if len(argv) != 2:
        raise SystemExit("usage: verify_ios_purpose_strings.py <path/to/Runner.app>")
    app = Path(argv[1]).resolve()
    if not (app / "Info.plist").is_file():
        raise SystemExit(f"{app} is not an app bundle")
    count, report, problems = check(app)
    for line in report:
        print(line)
    if problems:
        raise SystemExit("ITMS-90683: " + "; ".join(problems))
    print(f"Verified the purpose strings that {count} Mach-O binaries need.")


if __name__ == "__main__":
    main(sys.argv)
