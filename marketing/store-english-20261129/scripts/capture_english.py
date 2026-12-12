"""Capture real English Release UI from an explicitly pinned localized reader."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import time
import zlib

HERE = Path(__file__).resolve().parents[3]
CAPTURE = HERE / 'marketing/store-english-20261129/capture'
NAMES = ['01-bookshelf', '02-quiet-reading', '03-suxin-rate', '04-current-chapter',
         '05-reading-settings', '06-shelf-modes', '07-speech-panel']
DEVICES = [('iphone16pro', 'iPhone 16 Pro', (1206, 2622)),
           ('ipad13m4', 'iPad Pro 13-inch (M4)', (2064, 2752))]
DIAGNOSTIC_FIXTURES = ('lighthouse', 'train', 'bookshop', 'river')
DIAGNOSTIC_PREFIX = 'store-files-diagnostic-'


def require(ok, reason):
    if not ok:
        raise RuntimeError(reason)


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def source_map(root):
    return {p.relative_to(root).as_posix(): sha(p) for p in sorted((root/'Sources').rglob('*')) if p.is_file()}


def safe_diagnostics(text):
    """Keep bounded compiler/assertion messages, never complete UI trees/logs."""
    records=[]
    for line in text.splitlines():
        match=re.search(r'([A-Za-z0-9_]+\.swift):(\d+):(?:\d+:)?\s*(?:error|warning):\s*(.*)',line)
        if not match: continue
        message=match[3]
        message=re.sub(r'[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}','<redacted-id>',message)
        message=re.sub(r'/(?:Users|home|private|var)/[^\s\"\']+','<runner-path>',message)
        message=re.sub(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}','<redacted-email>',message,flags=re.I)
        records.append({'file':match[1],'line':int(match[2]),'message':message[:300]})
        if len(records)==8: break
    return records


def safe_selection_states(text):
    """Bounded authored states/booleans; no UI labels, IDs, paths or book text."""
    allowed_steps = {'before-file-activation', 'after-file-activation', 'after-import-wait'}
    boolean_keys = {'app_foreground', 'cell_tapped', 'filename_tapped', 'open_tapped',
                    'known_outcome_observed', 'file_label_exists', 'file_cell_exists',
                    'file_cell_hittable', 'open_exists', 'open_hittable', 'book_exists',
                    'picker_file_view_exists', 'alert_exists', 'library_import_hittable',
                    'importing_label_exists'}
    records = []
    for line in text.splitlines():
        match = re.search(r'ENGLISH_CAPTURE_STATE (\{[^\n]*\})\s*$', line)
        if not match:
            continue
        try:
            row = json.loads(match[1])
        except json.JSONDecodeError:
            continue
        if not isinstance(row, dict) or row.get('step') not in allowed_steps:
            continue
        if set(row)-({'step'} | boolean_keys):
            continue
        if any(type(value) is not bool for key, value in row.items() if key != 'step'):
            continue
        records.append(row)
    return records[-6:]


def last_original_fixture(text):
    roles = re.findall(r'ENGLISH_CAPTURE_FIXTURE ([a-z]+)\s*$', text, re.M)
    return next((role for role in reversed(roles) if role in DIAGNOSTIC_FIXTURES), None)


def safe_list_roles(text):
    roles = re.findall(r'ENGLISH_CAPTURE_LIST_ROLE ([a-z-]+)\s*$', text, re.M)
    return list(dict.fromkeys(role for role in roles if role in {'button', 'menu-item', 'static-text', 'other'}))


def png_size(raw):
    require(raw[:8] == b'\x89PNG\r\n\x1a\n', 'NOT_PNG')
    pos = 8; compressed = b''; size = None; channels = None
    while pos < len(raw):
        length = struct.unpack('>I', raw[pos:pos+4])[0]
        kind = raw[pos+4:pos+8]; data = raw[pos+8:pos+8+length]
        expected = struct.unpack('>I', raw[pos+8+length:pos+12+length])[0]
        require(zlib.crc32(kind+data) & 0xffffffff == expected, 'PNG_CRC')
        if kind == b'IHDR':
            w,h,depth,color,compression,filtering,interlace = struct.unpack('>IIBBBBB', data)
            require(depth == 8 and color in (2,6) and interlace == 0, 'UNEXPECTED_SCREENSHOT_PNG_FORMAT')
            size=(w,h); channels=3 if color == 2 else 4
        elif kind == b'IDAT': compressed += data
        pos += length+12
        if kind == b'IEND': break
    require(pos == len(raw) and size is not None, 'PNG_TRAILING_OR_MISSING_DATA')
    decoded=zlib.decompress(compressed)
    require(len(decoded) == size[1]*(1+size[0]*channels), 'PNG_DECODE_SIZE')
    return size


def export_menu_diagnostics(attachments, output, dimensions, fixture):
    """Export only the selected original fixture's actual before/after screenshots."""
    require(fixture in DIAGNOSTIC_FIXTURES, 'DIAGNOSTIC_FIXTURE_UNKNOWN')
    attachments = Path(attachments).resolve(); output = Path(output)
    phases = ('before', 'after')
    found = {(role, phase): [] for role in DIAGNOSTIC_FIXTURES for phase in phases}
    def walk(node):
        if isinstance(node, list):
            for value in node: walk(value)
        elif isinstance(node, dict):
            label = node.get('suggestedHumanReadableName', node.get('name', ''))
            if isinstance(label, str) and label.startswith(DIAGNOSTIC_PREFIX):
                matches = [(role, phase) for role, phase in found
                           if re.fullmatch(re.escape(DIAGNOSTIC_PREFIX+role+'-'+phase)+r'(?:[_. -].*)?', label)]
                require(len(matches) == 1, 'UNEXPECTED_DIAGNOSTIC_NAME')
                filename = node.get('exportedFileName', node.get('fileName', node.get('filename')))
                require(isinstance(filename, str) and not Path(filename).is_absolute()
                        and '..' not in Path(filename).parts, 'DIAGNOSTIC_PATH_INVALID')
                source = attachments/filename
                require(not source.is_symlink(), 'DIAGNOSTIC_PATH_INVALID')
                path = source.resolve()
                require(path.is_relative_to(attachments) and path.is_file(), 'DIAGNOSTIC_PATH_INVALID')
                found[matches[0]].append(path)
            for value in node.values(): walk(value)
    walk(json.loads((attachments/'manifest.json').read_text()))
    require(all(len(paths) <= 1 for paths in found.values()), 'DUPLICATE_DIAGNOSTIC_SCREENSHOT')
    require(all(len(found[(fixture, phase)]) == 1 for phase in phases), 'MISSING_DIAGNOSTIC_PAIR')
    selected = [(phase, found[(fixture, phase)][0]) for phase in phases]
    for _, source in selected:
        require(png_size(source.read_bytes()) == dimensions, 'DIAGNOSTIC_DIMENSIONS_MISMATCH')
    output.mkdir(parents=True, exist_ok=True)
    require(all(not (output/('diagnostic-files-menu-'+phase+'.png')).exists() for phase in phases),
            'DIAGNOSTIC_OUTPUT_ALREADY_EXISTS')
    records = []
    for phase, source in selected:
        target = output/('diagnostic-files-menu-'+phase+'.png')
        shutil.copyfile(source, target)
        records.append({'file': target.name, 'attachment': DIAGNOSTIC_PREFIX+fixture+'-'+phase,
                        'purpose': 'DIAGNOSTIC_ONLY_NOT_A_SUCCESSFUL_CORE_CAPTURE',
                        'pixels': list(dimensions), 'bytes': target.stat().st_size, 'sha256': sha(target)})
    return records


def export_named(attachments, output, dimensions):
    attachments=Path(attachments).resolve(); output=Path(output)
    found={name:[] for name in NAMES}
    def walk(node):
        if isinstance(node,list):
            for value in node: walk(value)
        elif isinstance(node,dict):
            label=node.get('suggestedHumanReadableName',node.get('name',''))
            if isinstance(label,str) and label.startswith('store-showcase-'):
                matches=[name for name in NAMES if re.fullmatch(re.escape('store-showcase-'+name)+r'(?:[_. -].*)?',label)]
                require(len(matches)==1,'UNEXPECTED_NAMED_SCREENSHOT')
                filename=node.get('exportedFileName',node.get('fileName',node.get('filename')))
                require(isinstance(filename,str),'ATTACHMENT_FILENAME_MISSING')
                path=(attachments/filename).resolve()
                require(path.is_relative_to(attachments) and path.is_file() and not path.is_symlink(),'ATTACHMENT_PATH_INVALID')
                found[matches[0]].append(path)
            for value in node.values(): walk(value)
    walk(json.loads((attachments/'manifest.json').read_text()))
    require(all(len(paths)==1 for paths in found.values()),'MISSING_OR_DUPLICATE_NAMED_SCREENSHOT')
    output.mkdir(parents=True,exist_ok=True)
    require(not list(output.glob('*.png')),'OUTPUT_ALREADY_HAS_PNGS')
    records=[]
    for name in NAMES:
        path=found[name][0]; raw=path.read_bytes()
        require(png_size(raw)==dimensions,'SCREENSHOT_DIMENSIONS_MISMATCH')
        target=output/(name+'.png'); shutil.copyfile(path,target)
        records.append({'file':target.name,'logical_name':'store-showcase-'+name,
                        'role':'additional-playback-reference' if name.startswith('07') else 'core-scene',
                        'pixels':list(dimensions),'bytes':len(raw),'sha256':sha(target)})
    require(len(list(output.glob('*.png')))==7,'EXTRA_OUTPUT_SCREENSHOT')
    return records


def main():
    parser=argparse.ArgumentParser(); parser.add_argument('--reader',type=Path,required=True)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--reader-sha',required=True)
    parser.add_argument('--device', choices=['iphone16pro','ipad13m4','both'], default='iphone16pro')
    parser.add_argument('--unsigned-build', default='53.1',
                        help='Unsigned simulator label, not a promised signed/uploaded build number')
    args=parser.parse_args()
    reader_sha = args.reader_sha.lower()
    require(re.fullmatch(r'[0-9a-f]{40}',reader_sha) is not None,'EXPLICIT_40HEX_READER_SHA_REQUIRED')
    require(reader_sha != '59e68cf42d7e0b42eb637e59cc6049281c24577d','OLD_CHINESE_READER_NOT_ALLOWED')
    require(re.fullmatch(r'[1-9][0-9]*\.[1-9][0-9]*',args.unsigned_build) is not None,'UNSIGNED_BUILD_FORMAT_INVALID')
    selected=[profile for profile in DEVICES if args.device=='both' or profile[0]==args.device]
    require(len(selected)==(2 if args.device=='both' else 1),'REQUESTED_DEVICE_SCOPE_MISMATCH')
    require(sys.platform=='darwin','ACTUAL_MACOS_XCODE_REQUIRED')
    reader=args.reader.resolve(); output=args.output.resolve()
    private=Path(os.environ['RUNNER_TEMP']).resolve()/'ebook-english-showcase-private'
    private.mkdir(exist_ok=False)
    env=dict(os.environ)
    if Path('/Applications/Xcode_16.4.app').is_dir(): env['DEVELOPER_DIR']='/Applications/Xcode_16.4.app/Contents/Developer'
    def get(command):
        return subprocess.check_output(command,cwd=reader,env=env,stderr=subprocess.DEVNULL,text=True).strip()
    def execute(command,stage,timeout=1200,attempts=1):
        print('SHOWCASE_STAGE_START '+stage,flush=True)
        log_path=private/(stage+'.log')
        passed=False
        for attempt in range(attempts):
            timed_out=False; result=None
            with log_path.open('a') as log:
                log.write('ATTEMPT '+str(attempt+1)+'\n'); log.flush()
                try:
                    result=subprocess.run(command,cwd=reader,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=timeout)
                except subprocess.TimeoutExpired:
                    timed_out=True
            if not timed_out and result.returncode==0:
                passed=True; break
            if attempt+1<attempts:
                print('SHOWCASE_STAGE_RETRY '+stage+' attempt='+str(attempt+2),flush=True)
        if not passed:
            output.mkdir(parents=True,exist_ok=True)
            log_text = log_path.read_text(errors='replace')
            diagnostic={'status':'FAIL','stage':stage,'timeout':timed_out,
                        'exit_code':None if timed_out else result.returncode,
                        'reader_sha':reader_sha,'configuration':'Release',
                        'bounded_messages':safe_diagnostics(log_text),
                        'last_capture_scene':(re.findall(r'ENGLISH_CAPTURE_SCENE ([a-z0-9-]+)',log_text) or [None])[-1],
                        'last_original_fixture':last_original_fixture(log_text),
                        'native_files_list_roles_observed':safe_list_roles(log_text),
                        'selection_states':safe_selection_states(log_text),
                        'raw_logs_published':False,'ui_trees_published':False}
            (output/'FAILURE.json').write_text(json.dumps(diagnostic,indent=2)+'\n')
            print('SHOWCASE_SAFE_DIAGNOSTIC '+json.dumps(diagnostic),flush=True)
            raise RuntimeError('STAGE_FAILED_'+stage)
        print('SHOWCASE_STAGE_PASS '+stage,flush=True)
    def preserve_failed_menu_diagnostics(key, xcresult, dimensions):
        # Preserve the original failure. Export attachments privately, then copy
        # only two fixed-name original-fixture PNGs into the artifact whitelist.
        failure_path = output/'FAILURE.json'
        failure = json.loads(failure_path.read_text())
        status = {'status': 'NOT_AVAILABLE', 'screenshots': [], 'successful_core_capture': False}
        try:
            require(xcresult.is_dir(), 'FAILED_XCRESULT_MISSING')
            attachments = private/(key+'-failed-menu-attachments')
            with (private/(key+'-failed-menu-export.log')).open('w') as log:
                exported = subprocess.run(['xcrun','xcresulttool','export','attachments',
                    '--path',str(xcresult),'--output-path',str(attachments)],
                    cwd=reader,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=180)
            require(exported.returncode == 0, 'FAILED_DIAGNOSTIC_ATTACHMENT_EXPORT')
            status['screenshots'] = export_menu_diagnostics(attachments, output/key,
                dimensions, failure.get('last_original_fixture'))
            status['status'] = 'EXPORTED_ACTUAL_MENU_DIAGNOSTICS_ONLY'
        except Exception as error:
            code = str(error)
            status['error'] = code if re.fullmatch('[A-Z0-9_]+', code) else 'DIAGNOSTIC_EXPORT_UNAVAILABLE'
        failure['diagnostic_capture'] = status
        failure_path.write_text(json.dumps(failure,indent=2)+'\n')
        print('SHOWCASE_MENU_DIAGNOSTICS '+json.dumps(status),flush=True)
    require(get(['git','rev-parse','HEAD'])==reader_sha,'FROZEN_READER_SHA_MISMATCH')
    require(not get(['git','status','--porcelain']),'FROZEN_READER_NOT_CLEAN')
    original=source_map(reader)
    require(original,'SOURCES_MISSING')
    source_tree=get(['git','rev-parse','HEAD:Sources'])
    tool_sha=subprocess.check_output(['git','-C',str(HERE),'rev-parse','HEAD'],text=True).strip()
    execute([sys.executable,str(CAPTURE/'make_fixtures.py')],'original-fixtures')
    execute([sys.executable,'tools/suxin/scripts/prepare_resources.py'],'resources')
    execute([sys.executable,'tools/suxin/scripts/inspect_runtime.py'],'runtime')
    execute([sys.executable,'scripts/generate_long_gb18030_fixture.py'],'unit-resource')
    injected=reader/'Tests/UITests/StoreShowcaseCaptureTests.swift'
    require(not injected.exists(),'CAPTURE_TEST_ALREADY_EXISTS')
    shutil.copyfile(CAPTURE/'StoreShowcaseCaptureTests.swift',injected)
    execute([sys.executable,'scripts/generate_xcode_project.py'],'ephemeral-project')
    require(source_map(reader)==original,'SHIPPING_SOURCES_CHANGED')
    output.mkdir(parents=True,exist_ok=True)
    sdk=get(['xcrun','--sdk','iphonesimulator','--show-sdk-version'])
    runtimes=json.loads(get(['xcrun','simctl','list','runtimes','--json']))['runtimes']
    usable=[r for r in runtimes if r.get('isAvailable') and '.iOS-' in r['identifier']
            and tuple(map(int,r['version'].split('.'))) <= tuple(map(int,sdk.split('.')))]
    require(usable,'NO_INSTALLED_COMPATIBLE_RUNTIME_NO_INSTALL')
    runtime=max(usable,key=lambda r:tuple(map(int,r['version'].split('.'))))
    types=json.loads(get(['xcrun','simctl','list','devicetypes','--json']))['devicetypes']
    xcode=get(['xcodebuild','-version']); derived=private/'DerivedData'; created=[]; results=[]
    try:
        for ordinal,(key,name,pixels) in enumerate(selected):
            matches=[d for d in types if d['name']==name]
            require(len(matches)==1,'REQUESTED_DEVICE_TYPE_MISSING_'+key)
            device=get(['xcrun','simctl','create','eBOOK Showcase '+key,matches[0]['identifier'],runtime['identifier']])
            created.append(device)
            execute(['xcrun','simctl','boot',device],key+'-boot',120)
            execute(['xcrun','simctl','bootstatus',device,'-b'],key+'-bootstatus',900)
            common=['xcodebuild','-project','eBOOK.xcodeproj','-scheme','eBOOK','-configuration','Release',
                    '-destination','platform=iOS Simulator,id='+device,'-derivedDataPath',str(derived),
                    '-parallel-testing-enabled','NO','CODE_SIGNING_ALLOWED=NO','ENABLE_TESTABILITY=YES',
                    'SWIFT_ACTIVE_COMPILATION_CONDITIONS=','MARKETING_VERSION=1.0','CURRENT_PROJECT_VERSION='+args.unsigned_build]
            if ordinal==0:
                execute(common+['build-for-testing'],'release-build',1800)
                app=derived/'Build/Products/Release-iphonesimulator/eBOOK.app'
                require(app.is_dir(),'RELEASE_APP_MISSING')
                info=plistlib.loads((app/'Info.plist').read_bytes())
                require(info['CFBundleShortVersionString']=='1.0' and info['CFBundleVersion']==args.unsigned_build,'APP_VERSION_MISMATCH')
                binary=(app/'eBOOK').read_bytes()
                require(all(token not in binary for token in (b'--test-import',b'--reset-library',b'.ui-test-library')),
                        'DEBUG_IMPORT_HOOK_IN_RELEASE_BINARY')
            execute(['xcrun','simctl','install',device,str(app)],key+'-install',120)
            # A new runtime can report bootstatus complete before SpringBoard's
            # UI service responds. Let the real Release build/install complete
            # first, retain each private attempt, and fail closed after 2x180s.
            execute(['xcrun','simctl','ui',device,'appearance','light'],key+'-appearance',180,attempts=2)
            execute(['xcrun','simctl','status_bar',device,'override','--time','9:41','--dataNetwork','wifi',
                     '--wifiMode','active','--wifiBars','3','--cellularMode','active','--cellularBars','4',
                     '--batteryState','charged','--batteryLevel','100'],key+'-status',180)
            # Observe the real system Files group, matching the existing native
            # picker regression; never invent a group or write App library data.
            execute(['xcrun','simctl','launch',device,'com.apple.DocumentsApp'],key+'-files',60)
            devices=json.loads(get(['xcrun','simctl','list','devices','--json']))['devices']
            record=next(d for rows in devices.values() for d in rows if d['udid']==device)
            require(record.get('dataPath'),'OBSERVED_SIMULATOR_DATA_PATH_MISSING')
            group=None
            for _ in range(30):
                for metadata in (Path(record['dataPath'])/'Containers/Shared/AppGroup').glob('*/.com.apple.mobile_container_manager.metadata.plist'):
                    if plistlib.loads(metadata.read_bytes()).get('MCMMetadataIdentifier')=='group.com.apple.FileProvider.LocalStorage':
                        group=metadata.parent.resolve(); break
                if group: break
                time.sleep(0.5)
            require(group is not None,'REAL_FILES_LOCALSTORAGE_NOT_OBSERVED')
            external=group/'File Provider Storage/eBOOK Stories'
            require(external.resolve().is_relative_to(group),'FILES_FIXTURE_PATH_ESCAPE')
            external.mkdir(parents=True,exist_ok=True)
            for fixture in (CAPTURE/'fixtures').iterdir():
                if fixture.suffix in {'.epub','.txt'}: shutil.copyfile(fixture,external/fixture.name)
            execute(['xcrun','simctl','launch',device,'com.apple.DocumentsApp'],key+'-files-refresh',60)
            xcresult=private/(key+'.xcresult')
            try:
                execute(common+['-only-testing:EBookUITests/StoreShowcaseCaptureTests/testCaptureSixAuthenticReleaseScenes',
                                '-resultBundlePath',str(xcresult),'test-without-building'],key+'-release-uitest',1200)
            except RuntimeError:
                preserve_failed_menu_diagnostics(key, xcresult, pixels)
                raise
            summary=json.loads(get(['xcrun','xcresulttool','get','test-results','summary','--path',str(xcresult),'--format','json']))
            require(summary.get('totalTestCount')==1 and summary.get('passedTests')==1
                    and summary.get('failedTests')==0 and summary.get('skippedTests')==0,'TEST_COUNT_OR_RESULT_MISMATCH')
            attachments=private/(key+'-attachments')
            execute(['xcrun','xcresulttool','export','attachments','--path',str(xcresult),'--output-path',str(attachments)],key+'-attachments',180)
            require(source_map(reader)==original,'SHIPPING_SOURCES_CHANGED_AFTER_CAPTURE')
            records=export_named(attachments,output/key,pixels)
            result={'device':name,'device_key':key,'configuration':'Release','ui_language':'en','app_version':'1.0','build':args.unsigned_build,'reader_sha':reader_sha,
                    'capture_is_unsigned_simulator_rebuild':True,
                    'shipping_sources_git_tree':source_tree,'shipping_sources_unchanged':True,
                    'tool_sha':tool_sha,'runtime_version':runtime['version'],'sdk':sdk,'xcode':xcode,
                    'native_files_list_roles_observed':safe_list_roles((private/(key+'-release-uitest.log')).read_text(errors='replace')),
                    'test_count':1,'passed':1,'failed':0,'skipped':0,'screenshots':records,
                    'testability_enabled':True,'debug_compilation_conditions':[],
                    'fixture_import':'User interface of the actual system Files picker from observed external LocalStorage',
                    'speech_synthesis_started':False,'status_bar':{'time':'9:41','wifi_bars':3,'battery_percent':100}}
            (output/key/'CAPTURES.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
            results.append(result)
            execute(['xcrun','simctl','shutdown',device],key+'-shutdown',120)
        require(len(results)==len(selected),'MISSING_DEVICE_CAPTURE')
        (output/'PROVENANCE.json').write_text(json.dumps({'reader_sha':reader_sha,'tool_sha':tool_sha,
            'source_fixture_manifest':json.loads((CAPTURE/'fixtures/FIXTURES.json').read_text(encoding='utf8')),
            'test_source_sha256':sha(CAPTURE/'StoreShowcaseCaptureTests.swift'),
            'devices':[{'device':r['device'],'screenshot_count':len(r['screenshots'])} for r in results],
            'run_id':os.environ.get('GITHUB_RUN_ID'),'configuration':'Release','ui_language':'en','app_version':'1.0','build':args.unsigned_build,
            'requested_device_keys':[profile[0] for profile in selected],
            'signed_or_uploaded_binary':'NOT_CLAIMED_UNSIGNED_SIMULATOR_ONLY','no_app_model_audio_artifacts':True},ensure_ascii=False,indent=2)+'\n',encoding='utf8')
        print('SHOWCASE_CAPTURE_PASS devices='+str(len(results))+' core_scenes_per_device=6 additional_references_per_device=1')
    finally:
        require(source_map(reader)==original,'SHIPPING_SOURCES_CHANGED_FINAL')
        for device in created:
            for operation in ['shutdown','delete']:
                try:
                    subprocess.run(['xcrun','simctl',operation,device],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=45)
                except subprocess.TimeoutExpired:
                    print('SHOWCASE_DISPOSABLE_SIMULATOR_CLEANUP_TIMEOUT',flush=True)


if __name__=='__main__':
    try: main()
    except Exception as error:
        # Error codes/stages are authored constants; never dump xcresult trees,
        # paths, simulator IDs, model data or imported book data into artifacts.
        code=str(error)
        print('SHOWCASE_CAPTURE_FAILED '+(code if re.fullmatch(r'[A-Z0-9_]+',code) else 'SEE_PRIVATE_RUNNER_STAGE_LOG'))
        raise SystemExit(1)
