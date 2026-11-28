"""Static public support pages and a private unsigned declaration; no network."""
from pathlib import Path
from html import escape
import json

ROOT = Path(__file__).resolve().parents[4]
REPORT = ROOT / 'reports/RELEASE/2026-11-28'
SITE = ROOT / 'docs/app'
PRIVATE = ROOT / '.local-test-data/release-20261128'
STYLE = '''body{max-width:760px;margin:48px auto;padding:0 24px;background:#fbf8f1;color:#303834;font:17px/1.8 system-ui,sans-serif}h1,h2{line-height:1.35}a{color:#4f685b}nav{display:flex;gap:20px;flex-wrap:wrap}section{margin-top:36px}footer{margin-top:56px;font-size:14px;color:#69726b}li{margin:8px 0}@media(prefers-color-scheme:dark){body{background:#171b18;color:#e0e4df}a{color:#a5c1ad}}'''


def page(title, body):
    return f'''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{escape(title)} - eBOOK Reader Lab</title><style>{STYLE}</style><nav><a href="support.html">使用帮助 / Support</a><a href="privacy.html">隐私 / Privacy</a><a href="open-source.html">开源许可 / Licenses</a></nav><main><h1>{escape(title)}</h1>{body}</main><footer>eBOOK Reader Lab · Updated 2026-11-28 · <a href="mailto:zhangs.taq@gmail.com">zhangs.taq@gmail.com</a></footer></html>'''


def main():
    SITE.mkdir(parents=True, exist_ok=True)
    privacy = '''<p>本政策适用于 eBOOK Reader Lab。App 用于阅读和朗读用户自行导入的电子书。</p>
<h2>书籍和朗读</h2><p>导入的 EPUB/TXT、阅读和听书位置、设置以及朗读缓存保存在设备的 App 存储中。苏心中文朗读在设备上推理；系统声音由 iOS 提供。App 不把书籍文字或生成的音频上传给开发者或云端 TTS 服务。</p>
<h2>数据收集</h2><p>App 无账号、广告、跟踪或第三方分析 SDK。开发者不通过 App 收集书籍、个人资料或使用行为，也不出售数据。</p>
<h2>主动联系</h2><p>只有在你主动选择反馈邮箱或外部主页时，才会打开系统邮件或浏览器。你自行决定发送哪些信息。邮件由所选邮件服务处理，外部网站适用各自的政策；请勿在不需要时发送私人书籍。</p>
<h2>管理与删除</h2><p>可在书架移除书籍，在阅读设置管理朗读缓存。卸载 App 会按 iOS 的规则移除其本地数据。</p>
<h2>儿童与变更</h2><p>App 不提供面向儿童的账号、社交或年龄验证服务，也不主动收集儿童资料。功能或处理方式变化时，本政策会相应更新。隐私问题请联系上方邮箱。</p>
<section lang="en"><h2>Privacy Policy</h2><p>eBOOK Reader Lab reads and speaks files you import. Books, preferences, reading/listening positions and speech caches are stored in the app on your device. Suxin speech runs on-device; system speech is provided by iOS. The app does not upload book text or generated audio to the developer or a cloud TTS provider.</p><p>No accounts, advertisements, tracking, or third-party analytics SDKs are included. The developer does not collect personal profiles, books or usage activity through the app, or sell data.</p><p>Feedback email and the optional personal website are opened only at your request. You choose what to send. Your email provider and external sites have their own policies. You can remove books in the library and manage speech caches in reading settings. iOS controls local-data removal when uninstalling the app.</p><p>The app offers no child accounts, social features or age-verification service and does not intentionally collect children's information. Contact zhangs.taq@gmail.com for privacy questions.</p></section>'''
    support = '''<p>导入自己的书，按舒服的方式阅读，也可以听一会儿。</p><ol><li>在书架点“＋”，通过“文件”选择 EPUB 或 TXT。</li><li>打开书籍。右下角“⋯”可打开朗读、目录、字号与进度控制。</li><li>在书架设置选择上下滚动或左右翻页。左右模式也支持轻点两侧。</li><li>书架外观和书内阅读主题分别设置；书内可调整字号、行距、声音和语速。</li><li>在书架设置可重看新手教程、打开反馈邮箱和开源许可。</li></ol><h2>原创示例 / Original samples</h2><p><a href="samples/original-reader-sample.epub">EPUB</a> · <a href="samples/original-reader-sample.txt">UTF-8 TXT</a>。这些是项目自行编写的短示例，可保存到“文件”后导入。These short samples were created for this project; save to Files and import.</p><h2>需要帮助</h2><p>联系 <a href="mailto:zhangs.taq@gmail.com">zhangs.taq@gmail.com</a>，描述操作、App版本和iOS版本即可。导入失败时可先确认文件为未加密的 EPUB/TXT；无需发送整本书，可先说明格式和报错。</p><p>App 无书城和账号，不提供书籍下载或云端朗读。首次正式 App Store 版本正在准备；本页不是已上架公告。</p><section lang="en"><h2>Support</h2><p>Tap + on the bookshelf to import an EPUB or TXT from Files. While reading, tap the bottom-right ellipsis for speech, chapters, text settings and progress. Bookshelf settings select scrolling or horizontal page turns; tap the sides for horizontal page turns. Reading themes are independent of bookshelf appearance.</p><p>Contact <a href="mailto:zhangs.taq@gmail.com">zhangs.taq@gmail.com</a> with the steps, app version and iOS version. There is no login, bookstore, cloud speech or book-download service. The first App Store release is being prepared; this page does not announce availability.</p></section>'''
    licenses = '''<p>App 内“书架设置 → 开源许可”提供随版本打包的完整声明；本页列出固定源码入口。</p><ul>
<li><a href="https://huggingface.co/TEQUILA123/suxin-light/blob/5ee2da546f3635da263602842d238d8624cb7a81/README.md">Suxin-Light model and reference inference code</a> - MIT. The app uses its own native frontend, not the Python/Piper engine.</li>
<li><a href="https://github.com/mozillazg/python-pinyin/blob/v0.55.0/LICENSE.txt">pypinyin dictionary</a> - MIT.</li>
<li><a href="https://github.com/csukuangfj/onnxruntime/tree/33ca9628233dc8f002435e868d4c2e9f82766ca1">ONNX Runtime source used by the pinned runtime</a> - MIT and the included third-party notices.</li>
<li><a href="https://github.com/eigen-mirror/eigen/tree/1d8b82b0740839c0de7f1242a3585e3390ff5f33">Eigen covered source</a> - MPL 2.0. <a href="https://github.com/eigen-mirror/eigen/archive/1d8b82b0740839c0de7f1242a3585e3390ff5f33/eigen-1d8b82b0740839c0de7f1242a3585e3390ff5f33.zip">Download exact source</a>.</li>
<li>ORT Eigen source changes: <a href="https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build.patch">s390x-build.patch</a>, <a href="https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/patches/eigen/s390x-build-werror.patch">s390x-build-werror.patch</a>, <a href="https://github.com/csukuangfj/onnxruntime/blob/33ca9628233dc8f002435e868d4c2e9f82766ca1/cmake/external/eigen.cmake">build instructions</a>.</li></ul><p>See <a href="https://www.mozilla.org/en-US/MPL/2.0/">MPL 2.0</a> for the covered source terms. Source availability for those files does not change the licenses of unrelated components. Requests about these notices can be sent to the support email.</p>'''
    for filename, title, body in [('privacy.html', '隐私政策 / Privacy', privacy), ('support.html', '使用帮助 / Support', support), ('open-source.html', '开源许可 / Open Source', licenses)]:
        (SITE / filename).write_text(page(title, body), encoding='utf-8')
    (ROOT / 'docs/.nojekyll').write_text('', encoding='utf-8')
    (ROOT / 'docs/index.html').write_text('<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>eBOOK Reader Lab</title><meta http-equiv="refresh" content="0;url=app/support.html"><a href="app/support.html">eBOOK Reader Lab support</a></html>', encoding='utf-8')
    PRIVATE.mkdir(parents=True, exist_ok=True)
    owner_file = PRIVATE / 'owner-private.json'
    owner = json.loads(owner_file.read_text(encoding='utf-8')) if owner_file.exists() else {}
    team_id = owner.get('team_id', '________________')
    def printed_name(key):
        value = owner.get(key, '')
        return escape(value) if value and value != 'OWNER_TO_CONFIRM' else '________________________'
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer
    from reportlab.lib.styles import ParagraphStyle
    from reportlab.lib.pagesizes import A4
    pdfmetrics.registerFont(TTFont('CN', 'C:/Windows/Fonts/simsun.ttc', subfontIndex=0))
    normal = ParagraphStyle('normal', fontName='CN', fontSize=10.5, leading=17, spaceAfter=8)
    title = ParagraphStyle('title', parent=normal, fontSize=15, leading=22, spaceAfter=14)
    rows = [('title', 'eBOOK Reader Lab 中国大陆发行技术声明'),
            ('normal', '致 Apple Developer Support：'),
            ('normal', 'App 名称：eBOOK Reader Lab<br/>Apple ID：6838578846<br/>Bundle ID：com.zhangsfish.ebook<br/>Team ID：' + escape(team_id)),
            ('normal', '本 App 为原生 iOS 阅读工具，仅打开用户自行导入的 EPUB/TXT，在设备上保存书籍和阅读位置。App 不提供书城、书籍下载、公开内容分发、账号、社交、即时通信或开发者运营的互联网服务器。'),
            ('normal', 'App 使用 Apple 系统声音及随包的固定 Suxin 中文模型在设备端将书籍文字转为语音。不调用云端 TTS，不上传书籍，不提供声音克隆或公开发布生成音频的功能。反馈邮箱和个人主页仅由用户主动在外部邮件或浏览器打开。'),
            ('normal', '请贵方根据本 App 的实际功能，独立确认 ICP、图书出版许可、AIGC 服务声明及安全评估的适用性和申请路径。本声明不代表已经获得备案或豁免，也不套用其他 App 的批准结果。'),
            ('normal', '本人确认上述技术和功能描述真实准确；如有变更，将及时告知并补充资料。本人愿对虚假陈述承担相应责任。'),
            ('normal', 'I confirm that this app reads user-imported files and synthesizes fixed-voice speech entirely on-device, without cloud TTS, uploads of books, a bookstore or public content distribution. I request an app-specific assessment of China mainland requirements. This declaration does not claim any filing approval or exemption.'),
            ('normal', '账户持有人中文法定姓名（清楚印刷）：' + printed_name('legal_name_zh')),
            ('normal', 'English legal name (print): ' + printed_name('legal_name_en')),
            ('normal', '本人亲笔签名 / Handwritten signature: __________________________'),
            ('normal', '日期 / Date: ____________________')]
    story = [Paragraph(t, title if k == 'title' else normal) for k,t in rows]
    SimpleDocTemplate(str(PRIVATE / 'eBOOK_中国区技术声明_待本人填写签名.pdf'), pagesize=A4, rightMargin=46, leftMargin=46, topMargin=40, bottomMargin=40).build(story)
    print('Generated3 static pages and1 private unsigned declaration PDF; generation does not publish or submit anything.')


if __name__ == '__main__':
    main()
