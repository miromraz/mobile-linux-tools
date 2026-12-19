"""Compare current public OBS sources with recorded build history."""
import argparse
import json
import re
import sys
import xml.etree.ElementTree as ET
from urllib.request import urlopen

API = "https://api.opensuse.org/public"
PROJECT = "home:realni"
TARGET = "Debian_13/aarch64"
PACKAGES = ["linux-sm7125-mainline", "linux-sm7150-v728combined",
            "linux-gemini-next42", "u-boot-gemini", "bengalos"]


def fetch(path):
    with urlopen(f"{API}/{path}", timeout=30) as response:
        return response.read()


def inspect(package):
    source = f"source/{PROJECT}/{package}"
    directory = ET.fromstring(fetch(source))
    history = ET.fromstring(fetch(f"build/{PROJECT}/{TARGET}/{package}/_history"))
    entries = history.findall("entry")
    if not entries:
        raise ValueError("no build history")
    last = entries[-1]
    result = dict(package=package, target=TARGET, source_rev=directory.attrib["rev"],
                  build_rev=last.attrib["rev"], build_count=last.attrib["bcnt"],
                  build_srcmd5=last.attrib["srcmd5"],
                  matches=directory.attrib["srcmd5"] == last.attrib["srcmd5"])
    if result["matches"] and directory.find("entry[@name='_scmsync.obsinfo']") is not None:
        info = fetch(f"{source}/_scmsync.obsinfo?rev={result['source_rev']}")
        commit = re.search(rb"^commit: ([a-f0-9]{40})$", info, re.M)
        if commit:
            result["git_commit"] = commit[1].decode()
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("packages", nargs="*", default=PACKAGES)
    args = parser.parse_args()
    failed = False
    for name in args.packages:
        if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._+-]*", name):
            parser.error("invalid package name")
        try:
            row = inspect(name)
            print(json.dumps(row))
            failed |= not row["matches"]
        except (OSError, ValueError, ET.ParseError, KeyError) as error:
            print(f"{name}: {error}", file=sys.stderr)
            failed = True
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
