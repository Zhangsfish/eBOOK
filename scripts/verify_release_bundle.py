"""One strict resource validator for both unsigned device archive entry points."""
from pathlib import Path
import hashlib
import json
import plistlib

ROOT = Path(__file__).resolve().parents[1]


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def validate_privacy_manifest(app):
    """Inspect the actual App resource, not just the source plist or its presence."""
    path = Path(app) / 'PrivacyInfo.xcprivacy'
    if path.is_symlink() or not path.is_file():
        raise ValueError('App privacy manifest is missing or is a symbolic link')
    try:
        manifest = plistlib.loads(path.read_bytes())
    except (plistlib.InvalidFileException, ValueError) as error:
        raise ValueError('App privacy manifest cannot be parsed') from error
    if not isinstance(manifest, dict) or manifest.get('NSPrivacyTracking') is not False:
        raise ValueError('App privacy tracking declaration does not match the local reader')
    if manifest.get('NSPrivacyTrackingDomains') != [] or manifest.get('NSPrivacyCollectedDataTypes') != []:
        raise ValueError('App privacy collection declaration does not match the local reader')
    expected = {
        'NSPrivacyAccessedAPICategoryFileTimestamp': ['C617.1'],
        'NSPrivacyAccessedAPICategoryUserDefaults': ['CA92.1'],
        'NSPrivacyAccessedAPICategorySystemBootTime': ['35F9.1'],
    }
    entries = manifest.get('NSPrivacyAccessedAPITypes')
    if not isinstance(entries, list) or len(entries) != len(expected):
        raise ValueError('App privacy required-reason categories are missing or unexpected')
    actual = {}
    for entry in entries:
        if not isinstance(entry, dict) or set(entry) != {'NSPrivacyAccessedAPIType', 'NSPrivacyAccessedAPITypeReasons'}:
            raise ValueError('App privacy required-reason entry is malformed')
        category = entry['NSPrivacyAccessedAPIType']
        if not isinstance(category, str) or category in actual:
            raise ValueError('App privacy required-reason category is invalid or duplicated')
        actual[category] = entry['NSPrivacyAccessedAPITypeReasons']
    if actual != expected:
        raise ValueError('App privacy required-reason declarations do not match the actual uses')
    return {'privacy_manifest_sha256': digest(path), 'privacy_required_reason_categories_verified': len(expected),
            'privacy_required_reasons': actual}


def validate_kindle_bundle(app):
    source = ROOT / 'tools/kindle/Kindle'
    bundled = Path(app) / 'Kindle'
    names = {'KindleDecoder.js', 'LICENSE', 'NOTICE.md'}
    if not bundled.is_dir() or bundled.is_symlink() or {p.name for p in bundled.iterdir()} != names:
        raise ValueError('Unexpected Kindle decoder resource set')
    for name in names:
        target = bundled / name
        if target.is_symlink() or not target.is_file() or digest(target) != digest(source / name):
            raise ValueError('Kindle decoder or its notice differs from the checked-in source')
    return {'kindle_resources_verified': len(names), 'kindle_decoder_sha256': digest(bundled / 'KindleDecoder.js')}


def validate_resources(app, expected_root=None):
    app = Path(app)
    privacy = validate_privacy_manifest(app)
    expected = Path(expected_root) if expected_root else ROOT / '.local-test-data/s02b/bundle'
    manifest = json.loads((expected / 'Suxin/manifest.json').read_text())
    provenance = json.loads((expected / 'NativeNotices/runtime-provenance.json').read_text())
    names = {'model.onnx', 'config.json', 'lexicon.json', 'syllables.json', 'author-LICENSE.txt', 'pypinyin-LICENSE.txt'}
    if len(manifest['files']) != 6 or {f['path'] for f in manifest['files']} != names:
        raise ValueError('Trusted model manifest has an unexpected file set')
    if (app / 'Suxin/manifest.json').read_bytes() != (expected / 'Suxin/manifest.json').read_bytes():
        raise ValueError('Bundled model manifest differs from verified preparation')
    if {p.name for p in (app / 'Suxin').iterdir()} != names | {'manifest.json'}:
        raise ValueError('Unexpected model resource set')
    for f in manifest['files']:
        path = app / 'Suxin' / f['path']
        if path.is_symlink() or not path.is_file() or path.stat().st_size != f['bytes'] or digest(path) != f['sha256']:
            raise ValueError('Bundled model resource integrity failure')
    notices = provenance['supplemental_source_notices']
    required = {'ONNXRuntime-LICENSE.txt', 'ONNXRuntime-ThirdPartyNotices.txt'}
    if len(notices) != 2 or {f['bundle_file'] for f in notices} != required:
        raise ValueError('Both fixed-source runtime declarations are required')
    integration = provenance.get('integration_notice', {})
    if integration.get('bundle_file') != 'Integration-NOTICE.md':
        raise ValueError('A verified source-availability notice is required')
    notice_names = required | {'runtime-provenance.json', 'Integration-NOTICE.md'}
    if {p.name for p in (app / 'NativeNotices').iterdir()} != notice_names:
        raise ValueError('Unexpected runtime notice resource set')
    for name in notice_names:
        path, source = app / 'NativeNotices' / name, expected / 'NativeNotices' / name
        if path.is_symlink() or not path.is_file() or digest(path) != digest(source):
            raise ValueError('Bundled runtime declaration differs from verified preparation')
    for f in notices:
        path = app / 'NativeNotices' / f['bundle_file']
        if path.stat().st_size != f['bytes'] or digest(path) != f['sha256']:
            raise ValueError('Bundled runtime declaration integrity failure')
    source_notice = app / 'NativeNotices' / integration['bundle_file']
    if source_notice.stat().st_size != integration['bytes'] or digest(source_notice) != integration['sha256']:
        raise ValueError('Bundled source-availability notice integrity failure')
    allowed_txt = {app / 'Suxin/author-LICENSE.txt', app / 'Suxin/pypinyin-LICENSE.txt'}
    allowed_txt.update(app / 'NativeNotices' / name for name in required)
    if set(app.rglob('*.txt')) != allowed_txt:
        raise ValueError('Unexpected text/book in App bundle')
    forbidden = {'.epub', '.mobi', '.azw', '.azw3', '.wav', '.mp3', '.pcm', '.p8', '.p12', '.pem', '.key', '.dpapi'}
    if any(p.suffix.lower() in forbidden for p in app.rglob('*') if p.is_file()):
        raise ValueError('Unexpected book/audio/key in App bundle')
    kindle = validate_kindle_bundle(app) if expected_root is None else {}
    return {**privacy, **kindle, 'resource_files_verified': 6, 'runtime_source_notice_files_verified': 2,
            'model_sha256': next(f['sha256'] for f in manifest['files'] if f['path'] == 'model.onnx')}
