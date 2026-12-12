"""Build four deterministic, entirely original English books for real UI capture."""
from pathlib import Path
import hashlib
import json
from xml.sax.saxutils import escape
from zipfile import ZipFile, ZipInfo, ZIP_STORED, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
CHAPTERS = [
    ('Chapter 1 After the Rain', [
        'The rain stopped before sunrise. Elin opened the kitchen window and let the cool salt air move across the table. Beyond the roofs, the lighthouse stood inside a thin ribbon of mist. Its windows caught the first pale light, while the harbor below was still full of shadows.',
        'There was a blue envelope in the letterbox. It had no stamp, and one corner was damp. Inside, someone had written a single invitation: If you have an hour to spare, come up to the lighthouse for tea. Elin read the line twice before putting the letter in her coat pocket.',
        'She followed the stone street toward the water. The bakery had just opened, and a warm square of light lay across the pavement. The baker handed her a small loaf and said that the sea would be calm today. Neither of them seemed in a hurry to finish the conversation.',
        'At the end of the harbor wall, the clouds began to separate. A fishing boat was making its slow way home, leaving a silver path behind it. Elin watched until the boat reached the shelter of the harbor. For the first time in months, an empty morning felt like an invitation rather than a problem.'
    ]),
    ('Chapter 2 Tea by the Lighthouse', [
        'The lighthouse door was open. A kettle was beginning to sing on a small stove, and two white cups waited beside the window. The keeper introduced himself as Rowan. He pointed to the chair with the best view and asked whether Elin took milk. She said that plain tea would be lovely.',
        'From the round room, they could see the waves arriving in long, uneven lines. Rowan said that he used to count the ships because he wanted to travel on every one. These days he watched the light change on the water. The view had not become smaller, he said. He had simply learned to look for different things.',
        'Elin told him about the city she had left behind. She could no longer remember the purpose of half her meetings, but she remembered a bookshop floor that creaked and a friend waiting with an umbrella. Rowan listened without trying to turn these memories into advice. He poured another cup of tea.',
        'When the kettle grew quiet, they opened the window a little wider. A gull balanced on the harbor wall below. Elin realized that they had been silent for several minutes, and that neither of them needed to fill the space. The room seemed to have made a place for her.'
    ]),
    ('Chapter 3 Along the Old Map', [
        'After lunch, Rowan brought out a folded map. The paper had softened at the creases, and the hillside paths were drawn in green ink. Beside a small tree, someone had written a note about waiting for the wind. Elin traced the route with her finger, from the fishing sheds to the edge of the hill.',
        'She passed a row of vegetable gardens and a gate tied shut with blue string. Beyond it, a narrow path ran between tall grasses. As a child she had come this way to visit a wooden hut with a telescope. She remembered the weight of the telescope and the smell of the rain on its roof.',
        'The hut had gone, but the tree was still there. Someone had put a bench beneath it, facing the distant line of the sea. The wood was warm from the afternoon sun. Elin sat down and watched white clouds drift over the hills, without trying to decide what they looked like.',
        'Her phone stayed quiet. She took the blue envelope from her pocket and read the invitation again. On the back, she wrote a reply: The wind was worth the walk. Thank you for the tea. Then she stayed a little longer, giving the ink time to dry before she folded the letter away.'
    ]),
    ('Chapter 4 An Evening Reply', [
        'The street lamps were coming on when Elin returned to town. Outside the bakery, a new pot of yellow flowers stood beside the door. Two children were studying a puddle as if it held an important secret. She stepped around them carefully and went inside to buy bread for the next morning.',
        'The baker wrapped the loaf in paper and asked about the walk. Elin described the tree and the bench, but she kept the little note on the map to herself. Some discoveries felt better when they were allowed to remain small. She bought two pears as well, thinking that Rowan might enjoy them.',
        'On her way home, she left the reply in the lighthouse letterbox. The small metal door made a soft click. Out over the water, the lighthouse beam began to turn. It passed over the harbor entrance, the empty beach, and the windows of the houses on the hill.',
        'One letter had not made her life simple. There were still boxes to unpack and calls she had put off making. But she could imagine tomorrow without feeling that she had already fallen behind. She carried the bread home under her arm and opened the window before she turned on the light.'
    ]),
    ('Chapter 5 The Blue Scarf', [
        'Market day arrived with a bright wind. Elin carried a basket through the square, stopping to look at beans, flowers, and a tray of old buttons. At a stall near the fountain, a woman was folding lengths of fabric. A blue scarf lay across the table, almost the same color as the morning sea.',
        'The woman said that her daughter had left it behind when she moved away. For years it had stayed in a drawer, waiting for an occasion that never came. Elin asked the price. The woman glanced into the basket and suggested a pear instead. She said the scent of pears always reminded her of autumn.',
        'Elin tied the scarf to the basket handle. Near the flower stall, a boy asked her how to reach the lighthouse. He showed her a map he had drawn himself. The roads were uncertain, but he had remembered every bakery window. Elin added a small arrow and a picture of the harbor wall.',
        'The boy examined the drawing and thanked her with great seriousness. After he left, she realized that she had not checked the time since entering the square. The morning was almost over. She bought a handful of daisies, then took the longer road home because it passed the river.'
    ]),
    ('Chapter 6 The Clockmaker', [
        'The clockmaker worked in a narrow lane behind the square. Elin put her grandmother\'s alarm clock on the counter and explained that the second hand had stopped. He turned it gently beneath the light, then opened a wooden box of tiny tools. She found a chair between two shelves and watched.',
        'Every wall had a different clock. Some ticked sharply, others made a softer sound, and one seemed to pause before each step. The clockmaker said that being slightly slow was not the worst thing a clock could be. Neglect was harder to repair. He smiled as he brushed dust from the little gears.',
        'Elin left the clock with him and agreed to come back on Friday. She did not ask whether he could finish sooner. Outside, a blade of grass had grown through a crack in the stone step. A drop of water rested on its tip. She stood still until the wind shook it free.',
        'On the walk home, she began a list of things that could wait and things that deserved attention. It was a short list, written in the margin of an old receipt. By the time she reached her door, she had crossed out the first heading and left the second one on its own.'
    ]),
    ('Chapter 7 A Screen in the Square', [
        'On Saturday, the town put up a white screen in the square. The baker lent folding tables, and the clockmaker brought a cable wound around a wooden reel. Children arranged chairs in rows, then moved them again when someone remembered that the ground sloped toward the fountain.',
        'Before the film, the boy from the market showed everyone a book of drawings. There was the lighthouse, taller than it should have been, and the harbor, painted a deep blue. On one page he had drawn two cups beside a window. Rowan, sitting near the back, laughed and lifted his own cup in greeting.',
        'Elin helped carry tea between the chairs. The blue scarf held down a stack of paper napkins on the table. When the wind moved it, she tucked the end beneath a bowl and thought of the woman at the market. She hoped that a pear had been a fair exchange for so many small uses.',
        'The sky darkened, and the screen filled with light. Elin watched the film, but she also watched the people beside her. Someone passed a bag of sweets along the row. A father spread his jacket over a sleeping child. She suspected that she would remember those details longer than the ending.'
    ]),
    ('Chapter 8 The Next Morning', [
        'The alarm clock was ready on Sunday. The clockmaker had wrapped it in brown paper and written a reminder not to wind it too tightly. Elin paid him and bought a small blank notebook from the shelf by the door. She wanted somewhere to keep the things she noticed without turning them into plans.',
        'On the first page she drew the path to the tree. On the second she wrote down the time Rowan usually made tea. Most of the notebook remained empty. She liked it that way. There was room for another street, another conversation, or a morning whose purpose would only become clear later.',
        'That evening, a new blue envelope arrived. Rowan asked whether she would help sort the old books at the lighthouse next week. This time she did not need to read the invitation twice. She found a pen, cleared a space on the table, and wrote that she would bring fresh bread.',
        'Before bed, she placed the repaired clock beside the notebook. The town grew quiet, one window at a time. Far away, a boat sounded its horn as it entered the harbor. Elin listened to the steady ticking and thought of the road she would take in the morning. First she would open the window. Then she would go out.'
    ])
]


def write_epub(path, title, chapters):
    def entry(archive, name, content, stored=False):
        item = ZipInfo(name, (2026, 1, 1, 0, 0, 0))
        item.create_system = 3  # Match the actual macOS CI archive on every host.
        item.compress_type = ZIP_STORED if stored else ZIP_DEFLATED
        archive.writestr(item, content.encode('utf8'))
    items = ''.join(f'<item id="c{i}" href="Text/c{i}.xhtml" media-type="application/xhtml+xml"/>' for i in range(len(chapters)))
    spine = ''.join(f'<itemref idref="c{i}"/>' for i in range(len(chapters)))
    nav = ''.join(f'<li><a href="Text/c{i}.xhtml">{escape(name)}</a></li>' for i,(name,_) in enumerate(chapters))
    with ZipFile(path, 'w') as archive:
        entry(archive, 'mimetype', 'application/epub+zip', True)
        entry(archive, 'META-INF/container.xml', '<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><rootfiles><rootfile full-path="OPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>')
        entry(archive, 'OPS/book.opf', f'<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">urn:ebook:english-showcase:{path.stem}</dc:identifier><dc:title>{escape(title)}</dc:title><dc:creator>eBOOK</dc:creator><dc:language>en</dc:language><meta property="dcterms:modified">2026-01-01T00:00:00Z</meta></metadata><manifest><item id="nav" href="nav.xhtml" properties="nav" media-type="application/xhtml+xml"/>{items}</manifest><spine>{spine}</spine></package>')
        entry(archive, 'OPS/nav.xhtml', f'<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><head><title>Chapters</title></head><body><nav epub:type="toc"><ol>{nav}</ol></nav></body></html>')
        for i,(name,paragraphs) in enumerate(chapters):
            body=''.join(f'<p>{escape(p)}</p>' for p in paragraphs)
            entry(archive, f'OPS/Text/c{i}.xhtml', f'<html xmlns="http://www.w3.org/1999/xhtml"><head><title>{escape(name)}</title></head><body><h1>{escape(name)}</h1>{body}</body></html>')


def main():
    folder = ROOT/'fixtures'; folder.mkdir(exist_ok=True)
    write_epub(folder/'lighthouse.epub', 'Letters by the Lighthouse', CHAPTERS)
    write_epub(folder/'slow-train.epub', 'The Hillside Train', [
        ('Chapter 1 The Window Seat', [
            'The train left the little station before the mist had lifted from the valley. Ada put her book on her lap and watched a farmer wave from the edge of a field. Inside the carriage, a flask clicked against a cup, and someone folded a newspaper along its familiar crease.',
            'No one seemed ready to speak. Sunlight moved between the trees and made slow patterns on the empty seat opposite. Ada had taken this train because it stopped at every station. She wanted a journey with enough pauses to notice where she was going.'
        ]),
        ('Chapter 2 Beyond the Tunnel', [
            'After the tunnel, the hillside was covered with small white flowers. A girl across the aisle closed her sketchbook and said that she came this way every spring. She showed Ada a drawing of the same slope from the year before, when the flowers had opened a week earlier.',
            'They compared the two views until the next station came into sight. Ada stepped onto the platform with no plan for the afternoon. A river ran behind the waiting room. She decided to follow it until she found somewhere to eat her lunch.'
        ])])
    (folder/'The Bookshop After Rain.txt').write_text(
        'Chapter 1 The Green Umbrella\n\n'
        'When the rain ended, Mara went back to the bookshop on the corner. An old green umbrella was still leaning in the stand beside the door. The owner said that someone would probably remember it before the next storm, but he had left a note on the window just in case.\n\n'
        'The shop smelled faintly of paper and warm wood. Mara chose a seat by the window and opened a collection of poems. She read one page without looking up. When she finally did, the pavement outside had begun to dry.\n\n'
        'Chapter 2 Time for One More Page\n\n'
        'Afternoon sunlight crossed the sill and rested on the open book. The owner brought a cup of tea to the table, then went back to sorting a box of new arrivals. For a while, the only sound was the quiet movement of pages.\n\n'
        'Mara left the umbrella where it was. In the visitors book, she wrote a thank-you to no one in particular. Then she put on her coat and stepped into the clear evening, carrying the poem she had just read in her memory.\n',
        encoding='utf8', newline='\n')
    (folder/'A Sunday by the River.txt').write_text(
        'Chapter 1 Bread in the Morning\n\n'
        'Sunday began without an alarm. Nora followed the river to the market and bought a bag of bread that was still warm. By the bridge, a musician was trying out a melody, stopping whenever a passing dog took an interest in the open instrument case.\n\n'
        'Nora sat on a bench and ate slowly. She shared a few crumbs with a sparrow, then watched it disappear beneath the hedge. Across the river, someone was opening the shutters of a small cafe. There was no reason to decide what to do next.\n\n'
        'Chapter 2 The Longer Way Home\n\n'
        'The wind moved over the surface of the water. Light gathered under the bridge and broke apart again as the current passed. On the way home, Nora went around the old plane tree and picked up a dry leaf, still whole at its edges.\n\n'
        'She placed it inside the book in her bag. Nothing remarkable had happened that morning, yet she knew she would remember it. When she reached her street, the last piece of bread was gone and the afternoon was still ahead of her.\n',
        encoding='utf8', newline='\n')
    records = [{'file': p.name, 'bytes': p.stat().st_size, 'sha256': hashlib.sha256(p.read_bytes()).hexdigest()}
               for p in sorted(folder.iterdir(), key=lambda p: p.name) if p.suffix in {'.epub', '.txt'}]
    assert len(records) == 4 and len(CHAPTERS) >= 6
    (folder/'FIXTURES.json').write_text(json.dumps({
        'origin': 'New original English fiction written for eBOOK localization/store capture; no external or commercial book input',
        'language': 'en', 'main_book_title': 'Letters by the Lighthouse', 'main_book_chapters': len(CHAPTERS),
        'main_book_characters': sum(len(name)+sum(map(len, paragraphs)) for name, paragraphs in CHAPTERS),
        'files': records}, ensure_ascii=False, indent=2)+'\n', encoding='utf8', newline='\n')


if __name__ == '__main__': main()
