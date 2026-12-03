/*
 * Offline text-only MOBI/KF8 decoder adapted from foliate-js/mobi.js.
 * Copyright (c) 2022 John Factotum. MIT; see LICENSE.
 * Pinned upstream: 78914aef4466eb960965702401634c2cb348e9b1.
 * eBOOK changes: synchronous byte input, native decoding bridge, no DOM or
 * resource loaders, explicit DRM refusal, bounded parsing and decompression.
 */
(function (global) {
    'use strict';
    const LIMIT = {
        input: 64 * 1024 * 1024, expanded: 32 * 1024 * 1024,
        section: 8 * 1024 * 1024, records: 16384, sections: 4096,
        indexItems: 32768, metadata: 4096, dictionary: 65536,
        operations: 256 * 1024 * 1024,
    };
    const NONE = 0xffffffff;
    function fail(code) { const error = new Error(code); error.code = code; throw error; }
    function requireValue(ok, code) { if (!ok) fail(code || 'KINDLE_INVALID'); }
    function integer(value, maximum) {
        requireValue(Number.isSafeInteger(value) && value >= 0 && value <= maximum);
        return value;
    }
    function asBytes(value) {
        if (ArrayBuffer.isView(value)) return new Uint8Array(value.buffer, value.byteOffset, value.byteLength);
        if (Object.prototype.toString.call(value) === '[object ArrayBuffer]') return new Uint8Array(value);
        requireValue(Array.isArray(value) && value.length <= LIMIT.input, 'KINDLE_LIMIT');
        for (const byte of value) requireValue(Number.isInteger(byte) && byte >= 0 && byte <= 255);
        return Uint8Array.from(value);
    }
    function span(bytes, offset, length) {
        integer(offset, bytes.length); integer(length, bytes.length);
        requireValue(length <= bytes.length - offset);
        return bytes.subarray(offset, offset + length);
    }
    function uint(bytes, offset, length) {
        const view = span(bytes, offset, length);
        let value = 0;
        for (const byte of view) value = value * 256 + byte;
        return value;
    }
    function ascii(bytes, offset, length) {
        let text = '';
        for (const byte of span(bytes, offset, length)) text += String.fromCharCode(byte);
        return text;
    }
    function optionalUint(bytes, offset) { return bytes.length >= offset + 4 ? uint(bytes, offset, 4) : NONE; }
    function decode(bytes, encoding) {
        requireValue(bytes.length <= LIMIT.section, 'KINDLE_LIMIT');
        requireValue(typeof global.ebookDecode === 'function', 'KINDLE_ENCODING');
        let result;
        try { result = global.ebookDecode(bytes, encoding); }
        catch (_) { fail('KINDLE_ENCODING'); }
        requireValue(typeof result === 'string', 'KINDLE_ENCODING');
        requireValue(result.length <= LIMIT.section, 'KINDLE_LIMIT');
        return result;
    }
    function entities(text) {
        return text.replace(/&(#(?:x[0-9a-f]+|[0-9]+)|amp|lt|gt|quot|apos|nbsp);/gi, function (all, entity) {
            const named = { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: ' ' };
            if (entity[0] !== '#') return named[entity.toLowerCase()] || all;
            const hex = entity[1].toLowerCase() === 'x';
            const code = parseInt(entity.slice(hex ? 2 : 1), hex ? 16 : 10);
            return code > 0 && code <= 0x10ffff && !(code >= 0xd800 && code <= 0xdfff)
                ? String.fromCodePoint(code) : all;
        }).replace(/\0/g, '').trim();
    }
    function encodingFor(code) {
        if (code === 65001) return 'utf-8';
        if (code === 1252) return 'windows-1252';
        fail('KINDLE_ENCODING');
    }
    function concat(parts, maximum) {
        let size = 0;
        for (const part of parts) {
            size += part.length;
            requireValue(size <= maximum, 'KINDLE_LIMIT');
        }
        const result = new Uint8Array(size);
        let offset = 0;
        for (const part of parts) { result.set(part, offset); offset += part.length; }
        return result;
    }
    function varLen(bytes, offset, end) {
        let value = 0;
        for (let length = 1; length <= 4; length++) {
            requireValue(offset + length <= end);
            const byte = bytes[offset + length - 1];
            value = value * 128 + (byte & 127);
            if (byte & 128) return { value: value, length: length };
        }
        fail('KINDLE_INVALID');
    }
    function bitsSet(value) {
        let count = 0;
        for (let i = 0; i < 32; i++, value >>>= 1) count += value & 1;
        return count;
    }
    function trailingLength(bytes) {
        let value = 0;
        const first = Math.max(0, bytes.length - 4);
        let found = false;
        for (let i = first; i < bytes.length; i++) {
            const byte = bytes[i];
            if (byte & 128) { value = 0; found = true; }
            value = value * 128 + (byte & 127);
        }
        requireValue(found && value > 0 && value <= bytes.length);
        return value;
    }
    function trimTrailing(bytes, flags) {
        let value = bytes;
        for (let i = 0, count = bitsSet(flags >>> 1); i < count; i++) {
            value = value.subarray(0, value.length - trailingLength(value));
        }
        if (flags & 1) {
            requireValue(value.length > 0);
            const length = (value[value.length - 1] & 3) + 1;
            requireValue(length <= value.length);
            value = value.subarray(0, value.length - length);
        }
        return value;
    }

    // PalmDOC byte classes/backreferences follow the pinned implementation.
    function palmDOC(bytes, maximum, tick) {
        const output = [];
        function push(byte) {
            requireValue(output.length < maximum, 'KINDLE_LIMIT');
            output.push(byte); tick(1);
        }
        for (let i = 0; i < bytes.length; i++) {
            const byte = bytes[i];
            if (byte === 0 || (byte >= 9 && byte <= 127)) push(byte);
            else if (byte <= 8) {
                requireValue(i + byte < bytes.length);
                for (let end = i + byte; i < end;) push(bytes[++i]);
            } else if (byte <= 191) {
                requireValue(i + 1 < bytes.length);
                const pair = (byte << 8) | bytes[++i];
                const distance = (pair & 0x3fff) >>> 3, length = (pair & 7) + 3;
                requireValue(distance > 0 && distance <= output.length);
                for (let j = 0; j < length; j++) push(output[output.length - distance]);
            } else { push(32); push(byte ^ 128); }
        }
        return Uint8Array.from(output);
    }

    // HUFF/CDIC uses the upstream lookup tables and recursive phrases, with
    // cycle/depth/output/work budgets added before expanding any phrase.
    function huffCDIC(header, record, tick) {
        requireValue(header.huff !== NONE && header.huffCount >= 2 && header.huffCount <= 256);
        const huff = record(header.huff);
        requireValue(ascii(huff, 0, 4) === 'HUFF');
        const offset1 = uint(huff, 8, 4), offset2 = uint(huff, 12, 4);
        span(huff, offset1, 256 * 4); span(huff, offset2, 32 * 8);
        const table1 = [];
        for (let i = 0; i < 256; i++) {
            const item = uint(huff, offset1 + i * 4, 4);
            table1.push([item & 128, item & 31, item >>> 8]);
        }
        const table2 = [null];
        for (let i = 0; i < 32; i++) table2.push([uint(huff, offset2 + i * 8, 4), uint(huff, offset2 + i * 8 + 4, 4)]);
        const dictionary = [];
        let dictionaryBytes = 0, expectedCount;
        for (let i = 1; i < header.huffCount; i++) {
            const cdic = record(header.huff + i);
            requireValue(ascii(cdic, 0, 4) === 'CDIC');
            const start = uint(cdic, 4, 4), total = uint(cdic, 8, 4), codeLength = uint(cdic, 12, 4);
            requireValue(start >= 16 && start <= cdic.length && total > 0 && total <= LIMIT.dictionary
                && codeLength <= 16, 'KINDLE_LIMIT');
            if (expectedCount === undefined) expectedCount = total;
            requireValue(total === expectedCount && dictionary.length <= total);
            const count = Math.min(Math.pow(2, codeLength), total - dictionary.length);
            const data = span(cdic, start, cdic.length - start);
            span(data, 0, count * 2);
            for (let j = 0; j < count; j++) {
                const offset = uint(data, j * 2, 2), item = uint(data, offset, 2);
                const value = span(data, offset + 2, item & 0x7fff);
                dictionaryBytes += value.length;
                requireValue(dictionaryBytes <= LIMIT.expanded, 'KINDLE_LIMIT');
                dictionary.push({ data: value, ready: !!(item & 0x8000), busy: false });
            }
        }
        requireValue(dictionary.length === expectedCount);
        function read32(bytes, bit) {
            const start = bit >>> 3, shift = bit & 7;
            const value = (bytes[start] || 0) * 0x1000000 + (bytes[start + 1] || 0) * 0x10000
                + (bytes[start + 2] || 0) * 0x100 + (bytes[start + 3] || 0);
            tick(5);
            return shift === 0 ? value : (value * Math.pow(2, shift)) % 0x100000000
                + ((bytes[start + 4] || 0) >>> (8 - shift));
        }
        function expand(bytes, maximum, depth) {
            requireValue(depth <= 32, 'KINDLE_LIMIT');
            const parts = [];
            let size = 0;
            for (let bit = 0; bit < bytes.length * 8;) {
                const bits = read32(bytes, bit);
                let [found, length, base] = table1[Math.floor(bits / 0x1000000)];
                requireValue(length >= 1 && length <= 32);
                if (!found) {
                    while (length <= 32 && Math.floor(bits / Math.pow(2, 32 - length)) < table2[length][0]) length++;
                    requireValue(length <= 32);
                    base = table2[length][1];
                }
                bit += length;
                if (bit > bytes.length * 8) break; // byte padding after last code
                const index = base - Math.floor(bits / Math.pow(2, 32 - length));
                const item = dictionary[index];
                requireValue(item !== undefined && !item.busy);
                if (!item.ready) {
                    item.busy = true;
                    const expanded = expand(item.data, 65536, depth + 1);
                    dictionaryBytes += expanded.length;
                    requireValue(dictionaryBytes <= LIMIT.expanded, 'KINDLE_LIMIT');
                    item.data = expanded; item.ready = true; item.busy = false;
                }
                requireValue(item.data.length > 0);
                size += item.data.length;
                requireValue(size <= maximum, 'KINDLE_LIMIT');
                tick(item.data.length + 1); parts.push(item.data);
            }
            return concat(parts, maximum);
        }
        return function (bytes, maximum) { return expand(bytes, maximum, 0); };
    }

    // INDX/TAGX/CNCX parsing is shared by KF8 skeletons, fragments and NCX.
    function indexData(index, record, tick) {
        const main = record(index);
        requireValue(ascii(main, 0, 4) === 'INDX');
        const length = uint(main, 4, 4), records = uint(main, 24, 4);
        const indexEncoding = uint(main, 28, 4);
        const encoding = indexEncoding === NONE ? 'utf-8' : encodingFor(indexEncoding);
        const cncxCount = uint(main, 52, 4);
        requireValue(records > 0 && records <= LIMIT.sections && cncxCount <= 256, 'KINDLE_LIMIT');
        const tagx = span(main, length, main.length - length);
        requireValue(ascii(tagx, 0, 4) === 'TAGX');
        const tagLength = uint(tagx, 4, 4), controlBytes = uint(tagx, 8, 4);
        requireValue(tagLength >= 12 && tagLength <= tagx.length && (tagLength - 12) % 4 === 0
            && tagLength <= 4096 && controlBytes > 0 && controlBytes <= 64);
        const tags = [];
        for (let i = 12; i < tagLength; i += 4) tags.push(Array.from(span(tagx, i, 4)));
        const cncx = Object.create(null);
        let cncxBytes = 0, cncxItems = 0;
        for (let i = 0; i < cncxCount; i++) {
            const bytes = record(index + records + 1 + i);
            cncxBytes += bytes.length;
            requireValue(cncxBytes <= LIMIT.section, 'KINDLE_LIMIT');
            for (let position = 0; position < bytes.length;) {
                // CNCX records may have up to three zero alignment bytes.
                if (bytes.length - position <= 3 && bytes.subarray(position).every(function (byte) { return byte === 0; })) break;
                requireValue(++cncxItems <= LIMIT.indexItems, 'KINDLE_LIMIT');
                const offset = position, item = varLen(bytes, position, bytes.length);
                position += item.length;
                requireValue(item.value <= LIMIT.metadata, 'KINDLE_LIMIT');
                cncx[i * 0x10000 + offset] = decode(span(bytes, position, item.value), encoding);
                position += item.value; tick(item.length + item.value + 1);
            }
        }
        const table = [];
        let valuesRead = 0;
        for (let r = 0; r < records; r++) {
            const bytes = record(index + r + 1);
            requireValue(ascii(bytes, 0, 4) === 'INDX');
            const idxt = uint(bytes, 20, 4), count = uint(bytes, 24, 4);
            requireValue(count <= LIMIT.indexItems - table.length, 'KINDLE_LIMIT');
            requireValue(ascii(bytes, idxt, 4) === 'IDXT');
            span(bytes, idxt + 4, count * 2);
            for (let j = 0; j < count; j++) {
                const offset = uint(bytes, idxt + 4 + 2 * j, 2);
                const end = j + 1 < count ? uint(bytes, idxt + 4 + 2 * (j + 1), 2) : idxt;
                requireValue(offset >= 28 && end > offset && end <= idxt);
                const nameLength = uint(bytes, offset, 1), start = offset + 1 + nameLength;
                requireValue(start + controlBytes <= end);
                const name = decode(span(bytes, offset + 1, nameLength), encoding);
                let controlIndex = 0, position = start + controlBytes;
                const pending = [], tagMap = Object.create(null);
                for (const [tag, numValues, mask, terminate] of tags) {
                    tick(1);
                    if (terminate & 1) { controlIndex++; continue; }
                    requireValue(controlIndex < controlBytes && mask !== 0 && numValues > 0 && numValues <= 32);
                    const value = bytes[start + controlIndex] & mask;
                    if (value === mask && bitsSet(mask) > 1) {
                        const item = varLen(bytes, position, end); position += item.length;
                        pending.push([tag, null, item.value, numValues]);
                    } else if (value === mask) pending.push([tag, 1, null, numValues]);
                    else {
                        let shift = 0;
                        while (shift < 8 && ((mask >>> shift) & 1) === 0) shift++;
                        pending.push([tag, value >>> shift, null, numValues]);
                    }
                }
                for (const [tag, valueCount, valueBytes, numValues] of pending) {
                    const values = [];
                    if (valueCount !== null) {
                        requireValue(valueCount * numValues <= 4096, 'KINDLE_LIMIT');
                        for (let k = 0; k < valueCount * numValues; k++) {
                            const item = varLen(bytes, position, end); position += item.length;
                            requireValue(++valuesRead <= 262144, 'KINDLE_LIMIT');
                            values.push(item.value); tick(1);
                        }
                    } else {
                        requireValue(valueBytes <= end - position);
                        const limit = position + valueBytes;
                        while (position < limit) {
                            requireValue(values.length < 4096, 'KINDLE_LIMIT');
                            const item = varLen(bytes, position, limit); position += item.length;
                            requireValue(++valuesRead <= 262144, 'KINDLE_LIMIT');
                            values.push(item.value); tick(1);
                        }
                    }
                    requireValue(tagMap[tag] === undefined);
                    if (values.length) tagMap[tag] = values;
                }
                table.push({ name: name, tagMap: tagMap }); tick(1);
            }
        }
        return { table: table, cncx: cncx };
    }

    function kindleOpen(input) {
        const bytes = asBytes(input);
        requireValue(bytes.length >= 86);
        requireValue(bytes.length <= LIMIT.input, 'KINDLE_LIMIT');
        requireValue(ascii(bytes, 60, 8) === 'BOOKMOBI', 'KINDLE_UNSUPPORTED');
        let work = 0;
        function tick(count) { work += count; requireValue(work <= LIMIT.operations, 'KINDLE_LIMIT'); }
        const number = uint(bytes, 76, 2);
        requireValue(number > 1 && number <= LIMIT.records, 'KINDLE_LIMIT');
        const tableEnd = 78 + 8 * number;
        span(bytes, 78, 8 * number);
        const offsets = [];
        for (let i = 0; i < number; i++) {
            const offset = uint(bytes, 78 + 8 * i, 4);
            requireValue(offset >= tableEnd && offset < bytes.length && (i === 0 || offset > offsets[i - 1]));
            offsets.push(offset);
        }
        offsets.push(bytes.length);
        function absoluteRecord(index) {
            integer(index, number - 1);
            return span(bytes, offsets[index], offsets[index + 1] - offsets[index]);
        }
        function header(index) {
            const raw = absoluteRecord(index);
            requireValue(raw.length >= 40 && ascii(raw, 16, 4) === 'MOBI');
            requireValue(uint(raw, 12, 2) === 0, 'KINDLE_DRM');
            const length = uint(raw, 20, 4);
            requireValue(length >= 116 && length <= raw.length - 16);
            const version = uint(raw, 36, 4);
            requireValue(version >= 2 && version <= 8, 'KINDLE_UNSUPPORTED');
            const encoding = encodingFor(uint(raw, 28, 4));
            const titleStart = uint(raw, 84, 4), titleLength = uint(raw, 88, 4);
            requireValue(titleLength <= LIMIT.metadata, 'KINDLE_LIMIT');
            const metadata = { creators: [] };
            const exthFlags = length >= 116 ? uint(raw, 128, 4) : 0;
            if (exthFlags & 64) {
                const start = 16 + length;
                requireValue(ascii(raw, start, 4) === 'EXTH');
                const total = uint(raw, start + 4, 4), count = uint(raw, start + 8, 4);
                requireValue(total >= 12 && total <= raw.length - start && count <= 2048, 'KINDLE_LIMIT');
                let position = start + 12;
                for (let i = 0; i < count; i++) {
                    requireValue(position + 8 <= start + total);
                    const type = uint(raw, position, 4), size = uint(raw, position + 4, 4);
                    requireValue(size >= 8 && size <= start + total - position);
                    const value = span(raw, position + 8, size - 8);
                    if (type === 121) { requireValue(value.length === 4); metadata.boundary = uint(value, 0, 4); }
                    if ([100, 122, 503].includes(type)) {
                        requireValue(value.length <= LIMIT.metadata && metadata.creators.length <= 32, 'KINDLE_LIMIT');
                        const text = entities(decode(value, encoding));
                        if (type === 100) metadata.creators.push(text);
                        if (type === 122) metadata.fixed = text;
                        if (type === 503) metadata.title = text;
                    }
                    position += size; tick(1);
                }
            }
            requireValue(!/^(true|1)$/i.test(metadata.fixed || ''), 'KINDLE_UNSUPPORTED');
            return {
                version: version, encoding: encoding, metadata: metadata,
                title: metadata.title || entities(decode(span(raw, titleStart, titleLength), encoding)),
                compression: uint(raw, 0, 2), textLength: uint(raw, 4, 4),
                textRecords: uint(raw, 8, 2), recordSize: uint(raw, 10, 2),
                huff: optionalUint(raw.subarray(0, 16 + length), 112),
                huffCount: optionalUint(raw.subarray(0, 16 + length), 116),
                trailing: length >= 228 ? uint(raw, 240, 4) : 0,
                ncx: optionalUint(raw.subarray(0, 16 + length), 244),
                frag: optionalUint(raw.subarray(0, 16 + length), 248),
                skel: optionalUint(raw.subarray(0, 16 + length), 252),
            };
        }
        let start = 0, selected = header(0);
        // A combo's second MOBI header is authoritative. Never silently fall
        // back to a readable legacy half when the KF8 half is protected/broken.
        if (selected.version < 8 && selected.metadata.boundary !== undefined && selected.metadata.boundary !== NONE) {
            start = integer(selected.metadata.boundary, number - 1);
            requireValue(start > 0);
            selected = header(start);
            requireValue(selected.version === 8, 'KINDLE_UNSUPPORTED');
        }
        requireValue(selected.textRecords > 0 && selected.textRecords <= number - start - 1);
        requireValue(selected.textLength > 0 && selected.textLength <= LIMIT.expanded
            && selected.recordSize > 0 && selected.recordSize <= 65536, 'KINDLE_LIMIT');
        function record(index) { integer(index, number - start - 1); return absoluteRecord(start + index); }
        let decompress;
        if (selected.compression === 1) decompress = function (value, maximum) {
            requireValue(value.length <= maximum, 'KINDLE_LIMIT'); tick(value.length); return value;
        };
        else if (selected.compression === 2) decompress = function (value, maximum) { return palmDOC(value, maximum, tick); };
        else if (selected.compression === 17480) decompress = huffCDIC({ huff: selected.huff, huffCount: selected.huffCount }, record, tick);
        else fail('KINDLE_UNSUPPORTED');
        const parts = [];
        let expanded = 0;
        for (let i = 0; i < selected.textRecords; i++) {
            const source = record(i + 1);
            requireValue(source.length <= 1024 * 1024, 'KINDLE_LIMIT');
            const value = decompress(trimTrailing(source, selected.trailing), selected.recordSize);
            expanded += value.length;
            requireValue(expanded <= LIMIT.expanded, 'KINDLE_LIMIT');
            parts.push(value);
        }
        requireValue(expanded >= selected.textLength && expanded - selected.textLength <= selected.recordSize);
        const rawText = concat(parts, LIMIT.expanded).subarray(0, selected.textLength);
        requireValue(rawText.length < 4 || ascii(rawText, 0, 4) !== '%MOP', 'KINDLE_UNSUPPORTED');

        let sections;
        if (selected.version === 8) {
            requireValue(selected.skel !== NONE && selected.frag !== NONE);
            const skeletons = indexData(selected.skel, record, tick).table;
            const fragments = indexData(selected.frag, record, tick).table;
            requireValue(skeletons.length > 0 && skeletons.length <= LIMIT.sections, 'KINDLE_LIMIT');
            let nextFragment = 0, rebuiltTotal = 0;
            sections = skeletons.map(function (skeleton) {
                const tags = skeleton.tagMap;
                requireValue(tags[1] && tags[1].length >= 1 && tags[6] && tags[6].length >= 2);
                const count = tags[1][0], offset = tags[6][0], length = tags[6][1];
                requireValue(count <= LIMIT.sections && count <= fragments.length - nextFragment, 'KINDLE_LIMIT');
                const frags = [];
                let size = length;
                for (let j = 0; j < count; j++) {
                    const frag = fragments[nextFragment++], map = frag.tagMap;
                    requireValue(/^\d+$/.test(frag.name) && map[4] && map[4].length >= 1 && map[6] && map[6].length >= 2);
                    const insert = Number(frag.name), fragOffset = map[6][0], fragLength = map[6][1];
                    integer(insert, LIMIT.expanded); integer(fragOffset, LIMIT.expanded); integer(fragLength, LIMIT.section);
                    size += fragLength;
                    frags.push({ insert: insert - offset, offset: fragOffset, length: fragLength, fid: map[4][0] });
                }
                requireValue(size <= LIMIT.section, 'KINDLE_LIMIT');
                span(rawText, offset, size);
                rebuiltTotal += size;
                requireValue(rebuiltTotal <= LIMIT.expanded, 'KINDLE_LIMIT');
                return { offset: offset, length: length, size: size, fragments: frags, title: '' };
            });
            requireValue(nextFragment === fragments.length);
        } else {
            // The byte-preserving string is used only to find ASCII pagebreak
            // markers. Actual text always goes through the native decoder.
            let latin = '';
            for (let i = 0; i < rawText.length; i += 0x8000) latin += String.fromCharCode.apply(null, rawText.subarray(i, i + 0x8000));
            const offsets = [0], regex = /<\s*(?:mbp:)?pagebreak[^>]*>/gi;
            let match;
            while ((match = regex.exec(latin))) {
                requireValue(offsets.length < LIMIT.sections, 'KINDLE_LIMIT');
                if (match.index > offsets[offsets.length - 1]) offsets.push(match.index);
            }
            sections = offsets.map(function (offset, index) {
                const size = (index + 1 < offsets.length ? offsets[index + 1] : rawText.length) - offset;
                requireValue(size <= LIMIT.section, 'KINDLE_LIMIT');
                return { offset: offset, size: size, title: '' };
            });
        }

        const toc = [];
        if (selected.ncx !== NONE) {
            const data = indexData(selected.ncx, record, tick);
            for (const item of data.table) {
                const map = item.tagMap, label = entities(data.cncx[map[3] && map[3][0]] || '');
                if (!label) continue;
                let section = -1;
                if (selected.version === 8 && map[6] && map[6].length >= 2) {
                    section = sections.findIndex(function (entry) { return entry.fragments.some(function (frag) { return frag.fid === map[6][0]; }); });
                } else if (map[1] && map[1].length) {
                    const offset = map[1][0];
                    section = sections.findIndex(function (entry) { return offset >= entry.offset && offset < entry.offset + entry.size; });
                }
                if (section >= 0) {
                    const depth = Math.min(8, map[4] && map[4].length ? map[4][0] : 0);
                    toc.push({ title: label, section: section, depth: depth });
                    if (!sections[section].title) {
                        sections[section].title = label;
                        sections[section].depth = depth;
                    }
                }
            }
        }
        return {
            title: selected.title,
            author: selected.metadata.creators.filter(function (name) { return !!name; }).join(', '),
            sectionCount: sections.length,
            toc: toc,
            section: function (index) {
                integer(index, sections.length - 1);
                const entry = sections[index];
                let value;
                if (selected.version === 8) {
                    value = span(rawText, entry.offset, entry.length);
                    for (const frag of entry.fragments) {
                        integer(frag.insert, value.length);
                        const data = span(rawText, entry.offset + entry.length + frag.offset, frag.length);
                        value = concat([value.subarray(0, frag.insert), data, value.subarray(frag.insert)], LIMIT.section);
                    }
                } else value = span(rawText, entry.offset, entry.size);
                const html = decode(value, selected.encoding).replace(/<\s*(?:mbp:)?pagebreak[^>]*>/gi, '');
                return { html: html, title: entry.title, depth: entry.depth || 0, anchors: [] };
            },
        };
    }
    global.kindleOpen = kindleOpen;
})(globalThis);
