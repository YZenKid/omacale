#!/usr/bin/env python3
"""The OSD handover patch must apply to Omarchy 4.6's stock Osd.qml.

Omarchy 4.6 dropped the Quickshell.Io and Quickshell.Hyprland imports from
the stock OSD. The gate needs both: FileView for the forwarded payload and
Hyprland for the fullscreen check. The patch must add them itself instead
of refusing the stock file.
"""

import importlib.util
import os
import unittest
from importlib.machinery import SourceFileLoader

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "..", "scripts", "osd-handover")
STOCK = os.path.join(
    os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"),
    "shell", "plugins", "osd", "Osd.qml",
)

spec = importlib.util.spec_from_loader(
    "osd_handover_under_test", SourceFileLoader("osd_handover_under_test", SCRIPT),
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


def patched_from(text):
    try:
        return module.patch_text(text)
    except module.Refused as error:
        raise AssertionError("patch refused on Omarchy 4.6 Osd.qml: %s" % error)


class Omarchy46OsdPatchTest(unittest.TestCase):
    def test_patch_applies_to_omarchy_46_stock(self):
        with open(STOCK, encoding="utf-8") as handle:
            stock = handle.read()
        patched = patched_from(stock)
        self.assertIn("if (root.omacaleTakes(next)) return", patched)
        self.assertIn(module.MARKER, patched)
        self.assertIn('root.omacaleSend({ kind: "close" })', patched)

    def test_required_imports_are_added_exactly_once(self):
        with open(STOCK, encoding="utf-8") as handle:
            stock = handle.read()
        patched = patched_from(stock)
        self.assertEqual(patched.count("import Quickshell.Io\n"), 1)
        self.assertEqual(patched.count("import Quickshell.Hyprland\n"), 1)

    def test_existing_imports_are_not_duplicated(self):
        with open(STOCK, encoding="utf-8") as handle:
            stock = handle.read()
        stock = stock.replace(
            "import Quickshell\n", "import Quickshell\nimport Quickshell.Io\n", 1,
        ).replace(
            "import Quickshell.Wayland\n",
            "import Quickshell.Wayland\nimport Quickshell.Hyprland\n", 1,
        )
        patched = patched_from(stock)
        self.assertEqual(patched.count("import Quickshell.Io\n"), 1)
        self.assertEqual(patched.count("import Quickshell.Hyprland\n"), 1)


if __name__ == "__main__":
    unittest.main()
