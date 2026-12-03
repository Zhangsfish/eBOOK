"""Generate deterministic original short stories, without third-party text."""
from pathlib import Path
import hashlib
import json
from xml.sax.saxutils import escape
from zipfile import ZipFile, ZipInfo, ZIP_STORED, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
CHAPTERS = [
    ('第一章 雨后的来信', [
        '雨在清晨停了。许禾推开窗，海风带着潮湿的草木气息，轻轻掀起桌边的书页。远处的灯塔站在薄雾里，像一位刚刚醒来的老人。',
        '信箱里有一封没有邮票的信。浅蓝色信封被雨水打湿了一角，里面只写着一句话：如果今天有空，请来灯塔喝杯茶。',
        '她把信放进口袋，沿着石板路向海边走去。小镇的面包房刚刚开门，橱窗里的灯很暖。店主递来一块热面包，说今天的海应该很平静。',
        '走到防波堤时，云层打开了一条缝。阳光落在水面上，一艘小船正慢慢驶回港口。许禾忽然觉得，这会是一个适合重新开始的日子。']),
    ('第二章 灯塔里的茶', [
        '灯塔的门没有锁。木桌上摆着两只白瓷杯，一壶茶正冒着热气。守塔人周伯指了指窗边的椅子，仿佛早就知道她会来。',
        '窗外的海浪一层层涌来，绕过礁石，又缓缓退去。周伯说，年轻时他总想去更远的地方，后来才发现，认真看一片熟悉的海，也能每天看到不同的风景。',
        '许禾捧着杯子，讲起自己在城市里忙碌的几年。许多事情已经记不清，倒是一家小书店的木地板、雨天的公交站和朋友递来的伞，仍然鲜明。',
        '茶凉了一些，话也慢了下来。他们没有讨论答案，只让海风从半开的窗里穿过。那一刻，安静并不令人不安。']),
    ('第三章 沿着旧地图', [
        '午后，周伯从抽屉里找出一张旧地图。纸边已经卷起，山坡上画着一棵树，树旁写着两个小小的字：等风。',
        '许禾顺着地图走过渔港和菜园，在一条被野花遮住的小路前停下来。她想起小时候，这里曾经通向一间放着望远镜的木屋。',
        '木屋已经不在，树却还在。树下有人放了一张长凳，凳面被太阳晒得暖暖的。她坐下来，看白色云朵从山的那一边飘来。',
        '手机没有响。她把口袋里的信重新读了一遍，在背面写下：今天的风很好，谢谢你的茶。']),
    ('第四章 傍晚的回信', [
        '回到小镇时，街灯刚刚亮起。面包房门口多了一盆新开的花，几个孩子围着水洼讨论云的形状。',
        '许禾买了两只梨，准备明天带给周伯。经过信箱时，她把写好回话的信轻轻放了进去，没有急着关上小门。',
        '海上的灯塔亮了。光在深蓝色的暮色里慢慢转动，掠过港口，也掠过她熟悉的窗。',
        '她知道，生活不会因为一封信立刻变得简单。但从明天开始，她愿意给一杯茶、一段路和一个人，多留一点时间。']),
    ('第五章 集市上的蓝围巾', [
        '第二天是赶集的日子。许禾提着空篮子穿过广场，听见卖菜的人把刚摘下的豆角倒进竹筐。她在一张小摊前停住，摊主正在收拾一堆旧布料，其中一条蓝围巾的颜色，很像昨天清晨的海。',
        '摊主说，围巾是女儿搬家时留下的，一直舍不得扔，今天终于决定让它去别的地方。许禾问了价格，老人却把围巾递给她，只收下了篮子里的一只梨。他说，梨的香气能让人想起秋天。',
        '她把围巾轻轻系在篮子的提手上。走过卖花的棚子时，一个孩子跑来问她知不知道灯塔怎么走。孩子手里拿着自己画的地图，纸上有一条弯弯的路，许禾蹲下来，替他补画了路口的面包房。']),
    ('第六章 修钟的人', [
        '钟表铺藏在一条很窄的巷子里，门口的招牌已经褪色。许禾把外婆留下的小闹钟放到柜台上，店主戴上眼镜，用指尖轻轻拨动那根不肯往前走的秒针，随后拿出一个装满细小工具的木盒。',
        '墙上的钟各自发出声音，有的清脆，有的低沉，竟然并不显得吵闹。店主一边清理齿轮，一边说，有些钟走得快一点，有些慢一点，只要愿意照顾，它们总能把自己的时间好好走完。',
        '离开时，小闹钟还留在店里。许禾没有问能不能赶在明天修好，而是记下周五下午再来。她经过巷口的石阶，发现一株小草从缝隙里长出来，叶子很小，却稳稳地接住了一滴水。']),
    ('第七章 桥边的画册', [
        '下午，许禾又见到了那个拿地图的孩子。他坐在河桥边，把一本画册摊在膝上，纸上的灯塔比真正的灯塔高出许多，塔旁的海却只剩一条细细的蓝线。他问，画得不像是不是就不算好看。',
        '许禾没有急着回答。她翻开画册前面的几页，看见家里的猫、放在窗台上的玻璃瓶，还有一辆歪歪斜斜的自行车。每张画旁边都写着日期，有一张还贴着一片已经变成浅黄色的树叶。',
        '她说，也许长大以后，你会忘记那辆车是什么颜色，却记得那天为什么想把它画下来。孩子想了一会儿，在灯塔下面添了一张桌子和两只茶杯，又把那条细细的海涂得宽了一些。']),
    ('第八章 船上的一盏灯', [
        '傍晚的港口比白天热闹。渔船一条接一条靠岸，船上的人把空筐传到码头，岸边有人拎着保温桶来送晚饭。许禾站在系船柱旁，看见一位年轻船员从舱里抱出一盏小灯，仔细擦干灯罩上的水。',
        '船员告诉她，这盏灯已经用了很多年，坏过两次，又被船长修好了。夜里值班时，他喜欢把它放在身边，看书也好，写信也好，只要灯亮着，船舱便像一间不会随着海浪摇远的小屋。',
        '许禾帮他扶住伸向岸边的缆绳。等船彻底停稳，远处的灯塔也亮了起来。两处灯光隔着暮色相望，一大一小，各自照着一小片地方。她想到周伯，便决定明天带一本自己喜欢的书过去。']),
    ('第九章 一本没有读完的书', [
        '她从箱子底下翻出一本很久没有打开的散文集。书里夹着一张车票，日期已经模糊，背面写着一个没能赴约的地址。过去她总想等有完整的一天再读，结果那一天迟迟没有到来。',
        '现在她只读了几页，就停下来烧水。窗外有人在修花架，锤子敲木头的声音一下接着一下。书里的句子并没有因为中途停下而离开，等水烧开，它们还安静地留在原来的地方，等她继续往下读。',
        '第二天，她把书带到灯塔。周伯没有从第一页开始，而是随手翻到中间，看完一段便指给她看。两个人讨论了很久，却谁也不觉得必须在离开以前，把整本书读到最后一页。']),
    ('第十章 给窗台换盆花', [
        '连续几天放晴，窗台上的花长得比从前快。许禾从花店借来一把小铲子，把盘在旧盆底下的根慢慢松开。泥土沾到袖口上，她也没有在意，只把新盆放到阳光刚好能够照到的位置。',
        '隔壁的阿姨看见了，送来几块可以垫在盆底的小石子。两人站在窗下聊起这条街以前的样子，聊起拆掉的电影院和搬走的裁缝铺，也聊起那些没有留下名字，却总在适当时候帮过忙的人。',
        '许禾给花浇了水，拿抹布擦净窗沿。她原本以为，回来是为了把过去想明白，如今才发现，很多时候只需要先照顾好眼前的一点东西。一盆花，一只修好的钟，或者一封等着回复的信。']),
    ('第十一章 小镇的星期六', [
        '星期六，广场上临时支起一个放电影的白幕。面包房送来几张折叠桌，钟表铺的店主带着电线和工具，孩子们负责把椅子一排排摆好。许禾也来帮忙，把蓝围巾铺在桌上，压住不断被风吹起的纸杯。',
        '电影开始以前，大家先看了孩子们画的小镇地图。有人指出一条已经改了名字的街，有人笑着认出自家的屋顶。周伯难得离开灯塔，坐在人群后面，身边放着一个装满热茶的大水壶。',
        '天完全暗下来以后，白幕终于亮了。许禾没有一直盯着画面，偶尔也看看旁边的人。有人悄悄分享一袋糖，有人替睡着的孩子披上外套。她想，自己也许会记得这一晚，比记得电影的结局更久。']),
    ('第十二章 风从明天吹来', [
        '到了周末的最后一天，小闹钟终于修好了。店主把它装进纸盒，叮嘱她不要把发条拧得太紧。许禾付了修理费，又买下柜台上一本空白的小册子，准备记下那些不必赶着完成，却值得慢慢做的事情。',
        '她在册子的第一页写下海边的路线，在第二页记下周伯泡茶的时间。后面仍然留着很多空白，她没有急着填满。窗外的灯塔藏在新来的雾里，轮廓时隐时现，海面却依旧能够听见清楚的浪声。',
        '傍晚，她又收到一封浅蓝色的信。信里问她下周是否愿意一起整理灯塔的旧书架。许禾找出一支笔，把纸铺在桌上。这一次，她不需要想很久，就写下了回答：好呀，我带一点新面包过去。',
        '写完回信，她把小册子放到床边。夜里风声很轻，街上的店铺一间间关了灯，远处偶尔传来船只靠岸的汽笛。修好的小闹钟安稳地走着，秒针每次抬起又落下，都像在替一个普通的夜晚守着节奏。',
        '她想起那张旧地图，想起画册上的蓝色海面，也想起集市上那只换来围巾的梨。这些事情没有给她一个整齐的答案，却让她愿意继续向前走。等明天醒来，她要先打开窗，再沿着熟悉的石板路去买面包。'])]


def write_epub(path, title, chapters):
    def entry(archive, name, content, stored=False):
        item = ZipInfo(name, (2026, 1, 1, 0, 0, 0))
        item.compress_type = ZIP_STORED if stored else ZIP_DEFLATED
        archive.writestr(item, content.encode('utf8'))
    items = ''.join(f'<item id="c{i}" href="Text/c{i}.xhtml" media-type="application/xhtml+xml"/>' for i in range(len(chapters)))
    spine = ''.join(f'<itemref idref="c{i}"/>' for i in range(len(chapters)))
    nav = ''.join(f'<li><a href="Text/c{i}.xhtml">{escape(name)}</a></li>' for i,(name,_) in enumerate(chapters))
    with ZipFile(path, 'w') as archive:
        entry(archive, 'mimetype', 'application/epub+zip', True)
        entry(archive, 'META-INF/container.xml', '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles><rootfile full-path="OPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>')
        entry(archive, 'OPS/book.opf', f'<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">urn:ebook:showcase:{path.stem}</dc:identifier><dc:title>{escape(title)}</dc:title><dc:creator>eBOOK</dc:creator><dc:language>zh-CN</dc:language><meta property="dcterms:modified">2026-01-01T00:00:00Z</meta></metadata><manifest><item id="nav" href="nav.xhtml" properties="nav" media-type="application/xhtml+xml"/>{items}</manifest><spine>{spine}</spine></package>')
        entry(archive, 'OPS/nav.xhtml', f'<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><head><title>目录</title></head><body><nav epub:type="toc"><ol>{nav}</ol></nav></body></html>')
        for i,(name,paragraphs) in enumerate(chapters):
            body=''.join(f'<p>{escape(p)}</p>' for p in paragraphs)
            entry(archive, f'OPS/Text/c{i}.xhtml', f'<html xmlns="http://www.w3.org/1999/xhtml"><head><title>{escape(name)}</title></head><body><h1>{escape(name)}</h1>{body}</body></html>')


def main():
    folder=ROOT/'fixtures'; folder.mkdir(exist_ok=True)
    write_epub(folder/'lighthouse.epub', '灯塔边的来信', CHAPTERS)
    write_epub(folder/'slow-train.epub', '山间慢车', [
        ('第一章 窗边的位置', ['列车离开小站时，山谷里的雾还没有散。陈安把书放在膝上，看见一个背着竹篓的人沿着田埂向车窗挥手。', '车厢里没有人急着说话。阳光从树叶间漏下来，在座椅上留下一块块缓慢移动的亮斑。']),
        ('第二章 下一站春天', ['过了隧道，窗外忽然开满了白色的小花。旁边的女孩合上画册，笑着说，这一段路她每年都要来看一次。', '陈安在下一站下了车。他没有安排下午的行程，只想先沿着河走一会儿。'])])
    (folder/'雨停后的书店.txt').write_text('第一章 门口的伞\n\n雨停以后，沈青回到街角的书店。门口的伞架上，还留着一把墨绿色的旧伞。\n\n店里有淡淡的纸张香气。她挑了一个靠窗的位置，听店主说起新到的诗集，也说起昨天忘记带走那把伞的客人。\n\n第二章 一页书的时间\n\n下午的阳光越过窗台，落在摊开的书页上。她慢慢读完一页，又读了一页。街上的脚步声渐渐远了。\n\n有些相遇不需要立刻知道结局。她把伞留在原处，在留言本上写了一句谢谢，然后推门走进晴朗的傍晚。\n', encoding='utf8', newline='\n')
    (folder/'河岸上的星期天.txt').write_text('第一章 清晨的面包\n\n星期天没有闹钟。林夏跟着河水的方向走到集市，买了一袋还温热的面包。\n\n桥边有人弹琴，旋律断断续续，偶尔被卖花人的招呼声打断。她在长椅上坐下，把最后一块面包分给了一只靠近的麻雀。\n\n第二章 慢慢回家\n\n风吹动河面，水光映在桥洞里。回去的路上，她绕到那棵很大的梧桐树下，捡起一片完整的叶子，夹进随身的书里。\n\n这一天没有发生什么特别的事，她却记了很久。\n', encoding='utf8', newline='\n')
    records=[{'file':p.name,'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(folder.iterdir()) if p.suffix in {'.epub','.txt'}]
    assert len(records)==4
    (folder/'FIXTURES.json').write_text(json.dumps({'origin':'New original fiction written for eBOOK showcase; no external/copyrighted book input','files':records},ensure_ascii=False,indent=2)+'\n',encoding='utf8',newline='\n')


if __name__=='__main__': main()
