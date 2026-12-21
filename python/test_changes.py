import contextlib
import io
import tempfile
import unittest
from pathlib import Path
from tabular_changes import compare, render_html, main


class TestExports(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.a, self.b = Path(root.name)/"a", Path(root.name)/"b"

    def run_pair(self, left, right, **kw):
        self.a.write_text(left, encoding="utf8")
        self.b.write_text(right, encoding="utf8")
        return compare(self.a, self.b, keys=kw.pop("keys", "id"), **kw)

    def test_quoted_and_bom(self):
        report = self.run_pair('\ufeffid;v\n01;"a;\nb"\n1;x', 'v;id\nx;1\n"a;\nb";01', delimiter=";")
        self.assertEqual(report["summary"]["unchanged"], 2)

    def test_keys(self):
        report = self.run_pair("id,z,v\n1,2,x\n1,3,z","id,z,v\n1,2,y\n1,4,z",keys=["id","z"])
        self.assertEqual(report["added"][0]["z"], "4")
        self.assertEqual(report["removed"][0]["z"], "3")
        self.assertEqual(report["changed"][0]["fields"]["v"], {"before":"x","after":"y"})

    def test_schema(self):
        report = self.run_pair("id,v,ts\n1,x,a","id,c,ts\n1,x,b",ignore="ts")
        self.assertEqual(report["columns"], {"added":["c"],"removed":["v"]})
        self.assertFalse(report["changed"])
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(main([str(self.a),str(self.b),"--key","id","--check"]),1)

    def test_invalid(self):
        for value in ("", "id,id", "id, ", "id\na\na", "id,v\na", "id\n ", "name\na"):
            with self.subTest(value=value), self.assertRaises(ValueError):
                self.run_pair(value, "id")
        for ignore in ("id","typo"):
            with self.assertRaises(ValueError):
                self.run_pair("id","id",ignore=ignore)

    def test_report(self):
        report = self.run_pair("id,x,skip\n1,,secret","id,x,skip\n1,<script>,hi\n2,<img>,secret",ignore="skip")
        output = render_html(report)
        self.assertIn("&lt;script&gt;",output)
        self.assertNotIn("<img>",output)
        self.assertNotIn("secret",output)
