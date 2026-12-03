"""Resource syntax/format safety; actual bundle validation runs on macOS."""
from pathlib import Path
import importlib.util
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('verify_localization_bundle',ROOT/'scripts/verify_localization_bundle.py')
localization=importlib.util.module_from_spec(spec); spec.loader.exec_module(localization)


class LocalizationResourcePackagingTests(unittest.TestCase):
    def test_parser_preserves_unicode_urls_and_escaped_values(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'Localizable.strings'
            path.write_text('/* original */\n"书架" = "Bookshelf";\n"url" = "https://example.invalid/a";\n' + r'"quote" = "Say \"Hi\"";' + '\n',encoding='utf8')
            value=localization.read_strings(path)
            self.assertEqual(value['书架'],'Bookshelf')
            self.assertEqual(value['url'],'https://example.invalid/a')
            self.assertEqual(value['quote'],'Say "Hi"')

    def test_parser_rejects_duplicate_and_unterminated_pairs(self):
        with tempfile.TemporaryDirectory() as folder:
            path=Path(folder)/'Localizable.strings'
            for text in ['"same"="one"; "same"="two";', '"key"="unterminated;', '"key"="value"']:
                path.write_text(text,encoding='utf8')
                with self.subTest(text=text), self.assertRaises(ValueError): localization.read_strings(path)

    def test_formats_keep_argument_types_and_literal_percent_separate(self):
        self.assertEqual(localization.formats('已读 %d%%'),localization.formats('Read %d%%'))
        self.assertEqual(localization.formats('%@ / %.2f×'),localization.formats('%1$@ / %2$.2f×'))
        self.assertNotEqual(localization.formats('%@ %d'),localization.formats('%@ %@'))

    def test_source_localization_tables_are_complete(self):
        localization.source_contract(ROOT)


if __name__=='__main__': unittest.main(verbosity=2)
