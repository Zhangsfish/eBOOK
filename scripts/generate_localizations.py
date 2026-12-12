#!/usr/bin/env python3
"""Build/check native strings from the reviewed bilingual translation inventories."""
from pathlib import Path
import argparse
import json
import re

ROOT = Path(__file__).resolve().parents[1]
INVENTORY = ROOT / 'reports/S02B/english-localization'
FORMAT_INVENTORY = ROOT / 'reports/S02B/expanded-formats/translations.json'
LOCALES = ['en', 'zh-Hans']
FORMAT = re.compile(r'%(?:\d+\$)?[-+ #0]*(?:\d+|\*)?(?:\.(?:\d+|\*))?(?:hh|h|ll|l|z|t|j)?[@diuoxXfFeEgGaAcCsSp]')


def formats(value):
    return sorted(FORMAT.findall(value.replace('%%', '')))


def catalog():
    entries = {}
    sources = [INVENTORY / name for name in ['ui-translations.json', 'core-translations.json', 'native-translations.json']]
    for path in [*sources, FORMAT_INVENTORY]:
        for key, values in json.loads(path.read_text(encoding='utf-8')).items():
            name = path.name
            assert set(values) == set(LOCALES), (name, key, values)
            assert all(values[locale].strip() for locale in LOCALES), (name, key)
            assert not re.search(r'[\u3400-\u9fff]', values['en']), ('Untranslated English', key)
            assert all(formats(key) == formats(values[locale]) for locale in LOCALES), ('Format mismatch', key, values)
            assert key not in entries or entries[key] == values, ('Conflicting translation', key, entries.get(key), values)
            entries[key] = values
    return entries


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    entries = catalog()
    for locale in LOCALES:
        folder = ROOT/'Sources/eBOOK'/f'{locale}.lproj'
        content = '/* Native app UI. Original book contents are not translated. */\n'
        content += ''.join(f'{json.dumps(k, ensure_ascii=False)} = {json.dumps(entries[k][locale], ensure_ascii=False)};\n' for k in sorted(entries))
        files = {'Localizable.strings': content,
                 'InfoPlist.strings': '"CFBundleDisplayName" = "eBOOK";\n"CFBundleName" = "eBOOK";\n'}
        for name, value in files.items():
            path = folder/name
            if args.check:
                assert path.read_text(encoding='utf-8') == value, 'Stale localization: '+str(path)
            else:
                folder.mkdir(parents=True, exist_ok=True)
                path.write_text(value, encoding='utf-8', newline='\n')
    # The shared Swift helper must use actual catalog keys, including format keys.
    for source in (ROOT/'Sources').rglob('*.swift'):
        value = source.read_text(encoding='utf-8')
        for match in re.finditer(r'ReaderLocalization\.(?:text|format)\("((?:[^"\\]|\\.)*)"', value):
            key = json.loads('"'+match[1]+'"')
            assert key in entries, ('Missing dynamic localization key', source.relative_to(ROOT), key)
    print(f'{"Checked" if args.check else "Generated"} {len(entries)} keys x2 native localizations; placeholders and dynamic keys PASS.')


if __name__ == '__main__':
    main()
