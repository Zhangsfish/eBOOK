'use strict';

// Host verification of the bundled decoder against original synthetic files.
// This is Node evidence, not an iOS/JavaScriptCore or physical-device result.
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');

const root = path.resolve(__dirname, '../..');
const source = fs.readFileSync(path.join(__dirname, 'Kindle/KindleDecoder.js'), 'utf8');
const license = fs.readFileSync(path.join(__dirname, 'Kindle/LICENSE'));
assert.equal(crypto.createHash('sha256').update(license).digest('hex'),
    'b621ffc351fe263bc9b09dd0bc1c9332fda9c462a3904c1e4f0b4d3236b9c28c');
const context = vm.createContext({
    ebookDecode: (bytes, encoding) => {
        assert(ArrayBuffer.isView(bytes), 'Native bridge must receive the byte view');
        return new TextDecoder(encoding, { fatal: true }).decode(bytes);
    },
});
vm.runInContext(source, context);
const fixture = name => fs.readFileSync(path.join(root, 'Tests/Fixtures', name));
const mobi = fixture('kindle_original_mobi6.mobi');
const kf8 = fixture('kindle_original_kf8.azw3');
const combo = fixture('kindle_original_combo.mobi');
let passed = 0;

for (const [name, bytes] of [['mobi6', mobi], ['kf8', kf8], ['combo', combo]]) {
    const book = context.kindleOpen(bytes);
    assert(book.sectionCount > 0);
    assert(book.toc.length >= 3);
    let characters = 0;
    for (let index = 0; index < book.sectionCount; index++) {
        const section = book.section(index);
        assert.equal(typeof section.html, 'string');
        assert(Array.isArray(section.anchors));
        assert.equal(typeof section.depth, 'number');
        characters += section.html.length;
    }
    assert(characters > 1000);
    passed++;
    console.log(JSON.stringify({ test: name, status: 'PASS', sections: book.sectionCount,
        toc: book.toc.length, characters }));
}

const codes = new Set(['KINDLE_INVALID', 'KINDLE_UNSUPPORTED', 'KINDLE_DRM', 'KINDLE_LIMIT', 'KINDLE_ENCODING']);
function rejected(name, bytes, code) {
    let thrown = false;
    try { context.kindleOpen(bytes); }
    catch (error) {
        assert(codes.has(error.code), error.stack);
        if (code) assert.equal(error.code, code, name);
        thrown = true;
    }
    assert(thrown, name);
    passed++;
}
function recordStarts(bytes) {
    const count = bytes.readUInt16BE(76);
    return Array.from({ length: count }, (_, index) => bytes.readUInt32BE(78 + index * 8));
}
for (const [name, bytes] of [['mobi6', mobi], ['kf8', kf8], ['combo', combo]]) {
    for (const offset of recordStarts(bytes).filter(offset => bytes.toString('ascii', offset + 16, offset + 20) === 'MOBI')) {
        const protectedFile = Buffer.from(bytes);
        protectedFile.writeUInt16BE(1, offset + 12);
        rejected(name + ' protected header', protectedFile, 'KINDLE_DRM');
    }
    for (const length of [0, 20, 78, bytes.length >> 1]) rejected(name + ' truncated ' + length, bytes.subarray(0, length));
}
let bytes = Buffer.from(mobi);
bytes.writeUInt32BE(999, recordStarts(bytes)[0] + 28);
rejected('unsupported encoding', bytes, 'KINDLE_ENCODING');
bytes = Buffer.from(mobi);
bytes.writeUInt32BE(9, recordStarts(bytes)[0] + 36);
rejected('unsupported version', bytes, 'KINDLE_UNSUPPORTED');
bytes = Buffer.from(mobi);
bytes.writeUInt32BE(0, 78);
rejected('bad record offset', bytes, 'KINDLE_INVALID');
bytes = Buffer.from(mobi);
bytes.writeUInt16BE(65535, 76);
rejected('record budget', bytes, 'KINDLE_LIMIT');
bytes = Buffer.from(mobi);
bytes.writeUInt32BE(0x4000000, recordStarts(bytes)[0] + 4);
rejected('expanded budget', bytes, 'KINDLE_LIMIT');
bytes = Buffer.from(mobi);
const firstText = recordStarts(bytes)[1];
bytes[firstText] = 0x80; bytes[firstText + 1] = 0;
rejected('invalid backreference', bytes, 'KINDLE_INVALID');
bytes = Buffer.from(kf8);
bytes.writeUInt32BE(0xfffffffe, recordStarts(bytes)[0] + 252);
rejected('bad KF8 skeleton index', bytes, 'KINDLE_INVALID');
rejected('input budget', new Uint8Array(64 * 1024 * 1024 + 1), 'KINDLE_LIMIT');
const noDecode = vm.createContext({ ebookDecode: () => null });
vm.runInContext(source, noDecode);
assert.throws(() => noDecode.kindleOpen(mobi), error => error.code === 'KINDLE_ENCODING');
passed++;
console.log(JSON.stringify({ status: 'PASS', checks: passed, engine: process.version,
    scope: 'Node original fixtures + malformed input; not iOS' }));
