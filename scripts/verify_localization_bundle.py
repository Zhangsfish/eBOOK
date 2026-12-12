"""Verify source and actual compiled localization tables without extra packages."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import plistlib
import re

ROOT = Path(__file__).resolve().parents[1]
LOCALES = ('en', 'zh-Hans')
TABLES = ('Localizable.strings', 'InfoPlist.strings')
QUOTED = r'"(?:\\.|[^"\\])*"'
PAIR = re.compile(r'(' + QUOTED + r')\s*=\s*(' + QUOTED + r')\s*;')
SKIP = re.compile(r'\s+|/\*.*?\*/|//[^\n]*', re.S)
FORMAT = re.compile(r'%(?:\d+\$)?[-+#0 ]*(?:\d+|\*)?(?:\.(?:\d+|\*))?(?:hh|ll|[hlLzjtq])?[@diuoxXfFeEgGcCsSpaA]')


def read_strings(path):
    raw = Path(path).read_bytes()
    try:
        values = plistlib.loads(raw)
    except (plistlib.InvalidFileException, ValueError):
        text = raw.decode('utf-8-sig'); values = {}; pos = 0
        while pos < len(text):
            skip = SKIP.match(text, pos)
            if skip:
                pos = skip.end(); continue
            pair = PAIR.match(text, pos)
            if not pair:
                raise ValueError('Malformed strings table')
            key, value = (json.loads(group) for group in pair.groups())
            if key in values:
                raise ValueError('Duplicate localization key')
            values[key] = value; pos = pair.end()
    if not isinstance(values, dict) or not all(isinstance(k, str) and isinstance(v, str) for k,v in values.items()):
        raise ValueError('Strings table must contain string pairs')
    return values


def formats(value):
    return Counter(re.sub(r'^%\d+\$', '%', match) for match in FORMAT.findall(value.replace('%%','')))


def source_contract(root=ROOT):
    values = {(locale,table):read_strings(root/'Sources/eBOOK'/f'{locale}.lproj'/table)
              for locale in LOCALES for table in TABLES}
    for table in TABLES:
        en, zh = values['en',table], values['zh-Hans',table]
        if not en or set(en) != set(zh):
            raise ValueError('Localization key sets differ')
        for key in en:
            if not en[key] or not zh[key] or formats(en[key]) != formats(zh[key]):
                raise ValueError('Empty translation or format mismatch')
    main = values['en','Localizable.strings']
    if len(main) < 10 or main.get('书架', '书架') == '书架':
        raise ValueError('English table missing actual English app interface')
    return values


def validate_bundle(app, root=ROOT, expected_version=None, expected_build=None):
    app = Path(app)
    source = source_contract(root)
    info = plistlib.loads((app/'Info.plist').read_bytes())
    if info.get('CFBundleIdentifier') != 'com.zhangsfish.ebook' or info.get('CFBundleDevelopmentRegion') != 'en':
        raise ValueError('Compiled app bundle/development language mismatch')
    if set(info.get('CFBundleLocalizations',[])) != set(LOCALES):
        raise ValueError('Compiled app language choices mismatch')
    if expected_version is not None and info.get('CFBundleShortVersionString') != expected_version:
        raise ValueError('Compiled app marketing version mismatch')
    if expected_build is not None and info.get('CFBundleVersion') != expected_build:
        raise ValueError('Compiled app build mismatch')
    records=[]
    for locale in LOCALES:
        for table in TABLES:
            path=app/f'{locale}.lproj'/table
            if not path.is_file() or read_strings(path) != source[locale,table]:
                raise ValueError('Compiled localized table differs from source')
            records.append({'resource':f'{locale}.lproj/{table}','key_count':len(source[locale,table]),
                            'compiled_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
                            'matches_source_values':True})
    return {'localization_result':'PASS_ACTUAL_COMPILED_RESOURCES','development_language':'en',
            'candidate_version':info.get('CFBundleShortVersionString'),'candidate_build':info.get('CFBundleVersion'),
            'supported_languages':list(LOCALES),'localized_resources':records}


def main():
    parser=argparse.ArgumentParser(); parser.add_argument('--app',type=Path)
    parser.add_argument('--expected-version'); parser.add_argument('--expected-build')
    parser.add_argument('--output',type=Path); args=parser.parse_args()
    if args.app: result=validate_bundle(args.app, expected_version=args.expected_version, expected_build=args.expected_build)
    else:
        values=source_contract()
        result={'localization_result':'PASS_SOURCE_TABLES_ONLY',
                'tables':[{'locale':locale,'table':table,'key_count':len(value)} for (locale,table),value in values.items()],
                'actual_compiled_resources':'NOT_RUN'}
    if args.output: args.output.write_text(json.dumps(result,indent=2)+'\n',encoding='utf8',newline='\n')
    print(json.dumps(result,sort_keys=True))


if __name__=='__main__': main()
