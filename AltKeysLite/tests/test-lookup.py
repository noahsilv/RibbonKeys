"""Verify the public offline lookup against the captured, anonymized ribbon labels."""
from collections import Counter
from html.parser import HTMLParser
import json
from pathlib import Path
import plistlib


ROOT = Path(__file__).resolve().parents[1]


class Lookup(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = set()
        self.source = []
        self.reading = False
        self.csp = ""

    def handle_starttag(self, tag, attrs):
        fields = dict(attrs)
        assert not ({"src", "href", "action"} & fields.keys())
        assert tag not in {"object", "iframe", "form", "embed"}
        if fields.get("http-equiv") == "Content-Security-Policy":
            self.csp = fields["content"]
        if "id" in fields:
            assert fields["id"] not in self.ids
            self.ids.add(fields["id"])
        if fields.get("id") == "source":
            assert tag == "script" and fields.get("type") == "application/json"
            self.reading = True

    def handle_endtag(self, tag):
        if tag == "script":
            self.reading = False

    def handle_data(self, data):
        if self.reading:
            self.source.append(data)


def captured_labels():
    fixtures = json.loads((ROOT / "tests/RibbonPositions.json").read_text())
    for app, tabs in fixtures.items():
        for tab, (groups, _, _) in tabs.items():
            for group in groups.split(";"):
                if not group:
                    continue
                kind, titles = group.split("=", 1)
                for title in titles.split("|"):
                    if kind == "c":
                        title = title.partition(":")[0]
                    yield app, tab, kind, title.replace("\u2011", "-")


text = (ROOT / "docs/AltKeysLite-Shortcuts.html").read_text()
version = plistlib.loads((ROOT / "Info.plist").read_bytes())["CFBundleShortVersionString"]
assert "Office preview · " + version in text
lookup = Lookup()
lookup.feed(text)
lookup.close()
assert "default-src 'none'" in lookup.csp and "form-action 'none'" in lookup.csp
assert {"slides", "word", "search", "tab", "rows", "examples", "noresults"} <= lookup.ids
rows = json.loads("".join(lookup.source))
labels = Counter((r["app"], r["tab"], r["kind"], r["title"]) for r in rows)
assert labels == Counter(captured_labels())
assert Counter(r["app"] for r in rows) == {"word": 174, "slides": 193}
pinned = {
    (r["app"], r["tab"], r["title"]): r["root"] + r["key"]
    for r in rows if r["origin"] == "pinned" and r["stable"] == "yes"
}
for label, expected in {
    ("slides", "Home", "Arrange"): "HG",
    ("slides", "Shape Format", "Align"): "JDAA",
    ("slides", "Transitions", "Duration:"): "KE",
    ("slides", "Animations", "Duration:"): "ADU",
    ("slides", "Insert", "Chart"): "NC",
    ("word", "Layout", "Left:"): "PIL",
    ("word", "Layout", "Before:"): "PSB",
    ("word", "Home", "Cut"): "HX",
}.items():
    assert pinned[label] == expected, label
print("PASS offline guide covers 367 labeled ribbon positions and the fixed shortcut examples")
