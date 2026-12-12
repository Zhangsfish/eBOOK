#include "KindleHTML.h"

#include <libxml/HTMLparser.h>
#include <libxml/parser.h>
#include <libxml/xmlerror.h>
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <memory>
#include <new>
#include <string>
#include <vector>

namespace {
constexpr size_t maxBytes = 16 * 1024 * 1024;
constexpr size_t maxParagraph = 256 * 1024;
constexpr size_t maxEvents = 100000;
constexpr size_t maxDepth = 96;

struct Frame {
    std::string name;
    bool ignored;
    bool block;
    int heading;
};

struct State {
    htmlParserCtxtPtr parser = nullptr;
    void *context = nullptr;
    int (*consume)(void *, const char *, size_t, int) = nullptr;
    int result = EBOOK_KINDLE_HTML_OK;
    size_t events = 0, total = 0, paragraphs = 0;
    std::vector<Frame> frames;
    std::string pending;
    int pendingHeading = 0;

    void stop(int reason) {
        if (result == EBOOK_KINDLE_HTML_OK) result = reason;
        if (parser) xmlStopParser(parser);
    }
    bool event() {
        if (result != EBOOK_KINDLE_HTML_OK) return false;
        if (++events > maxEvents) { stop(EBOOK_KINDLE_HTML_LIMIT); return false; }
        return true;
    }
    bool ignored() const { return !frames.empty() && frames.back().ignored; }
    int heading() const {
        for (auto item = frames.rbegin(); item != frames.rend(); ++item)
            if (item->heading) return item->heading;
        return 0;
    }
    void flush() {
        if (result != EBOOK_KINDLE_HTML_OK) return;
        while (!pending.empty() && (pending.back() == ' ' || pending.back() == '\n')) pending.pop_back();
        if (pending.empty()) return;
        if (pending.size() > maxBytes - total || ++paragraphs > maxEvents) { stop(EBOOK_KINDLE_HTML_LIMIT); return; }
        total += pending.size();
        if (consume(context, pending.data(), pending.size(), pendingHeading) != 0) {
            stop(EBOOK_KINDLE_HTML_CALLBACK); return;
        }
        pending.clear(); pendingHeading = 0;
    }
    void append(const char *text, size_t length) {
        if (result != EBOOK_KINDLE_HTML_OK || ignored()) return;
        if (pending.empty()) pendingHeading = heading();
        for (size_t i = 0; i < length; ++i) {
            const auto byte = static_cast<unsigned char>(text[i]);
            bool space = byte == ' ' || byte == '\t' || byte == '\r' || byte == '\n' || byte == '\f';
            if (byte == 0xC2 && i + 1 < length && static_cast<unsigned char>(text[i + 1]) == 0xA0) { space = true; ++i; }
            if (space) {
                if (!pending.empty() && pending.back() != ' ' && pending.back() != '\n') pending.push_back(' ');
            } else { pending.push_back(static_cast<char>(byte)); }
            if (pending.size() > maxParagraph || pending.size() > maxBytes - total) { stop(EBOOK_KINDLE_HTML_LIMIT); return; }
        }
    }
    void lineBreak() {
        while (!pending.empty() && pending.back() == ' ') pending.pop_back();
        if (!pending.empty() && pending.back() != '\n') pending.push_back('\n');
    }
};

bool equal(const std::string &name, const char *expected) { return name == expected; }
bool isBlock(const std::string &name) {
    static const char *names[] = {"p", "div", "section", "article", "blockquote", "pre", "li", "ul", "ol", "dl", "dt", "dd",
        "table", "thead", "tbody", "tfoot", "tr", "td", "th", "address", "header", "footer", "nav", "hr", "mbp:pagebreak"};
    if (name.size() == 2 && name[0] == 'h' && name[1] >= '1' && name[1] <= '6') return true;
    for (const auto *item : names) if (equal(name, item)) return true;
    return false;
}
bool isIgnored(const std::string &name) {
    static const char *names[] = {"head", "title", "script", "style", "iframe", "frame", "frameset", "object", "embed", "applet",
        "svg", "math", "canvas", "audio", "video", "source", "track", "picture", "noscript", "template", "nav", "form",
        "button", "input", "select", "textarea", "option", "link", "meta", "base", "area", "map", "menu"};
    for (const auto *item : names) if (equal(name, item)) return true;
    return false;
}
std::string lower(const xmlChar *value) {
    std::string result(reinterpret_cast<const char *>(value));
    for (auto &byte : result) if (byte >= 'A' && byte <= 'Z') byte = static_cast<char>(byte + ('a' - 'A'));
    return result;
}
bool token(const std::string &value, const char *expected) {
    size_t start = 0;
    while (start < value.size()) {
        start = value.find_first_not_of(" \t\r\n\f", start);
        if (start == std::string::npos) return false;
        size_t end = value.find_first_of(" \t\r\n\f", start);
        if (end == std::string::npos) end = value.size();
        if (value.compare(start, end - start, expected) == 0) return true;
        start = end;
    }
    return false;
}

void startElement(void *context, const xmlChar *rawName, const xmlChar **attributes) {
    auto &state = *static_cast<State *>(context);
    if (!state.event()) return;
    try {
        if (!rawName || std::strlen(reinterpret_cast<const char *>(rawName)) > 128 || state.frames.size() >= maxDepth) {
            state.stop(EBOOK_KINDLE_HTML_LIMIT); return;
        }
        const std::string name = lower(rawName);
        bool ignored = state.ignored() || isIgnored(name);
        if (attributes) for (size_t index = 0; attributes[index]; index += 2) {
            if (index >= 512) { state.stop(EBOOK_KINDLE_HTML_LIMIT); return; }
            const std::string key = lower(attributes[index]);
            if (key == "hidden") ignored = true;
            if (key != "role" && key != "epub:type" && key != "class" && key != "id" && key != "aria-hidden" && key != "style") continue;
            if (!attributes[index + 1]) continue;
            if (std::strlen(reinterpret_cast<const char *>(attributes[index + 1])) > 4096) { state.stop(EBOOK_KINDLE_HTML_LIMIT); return; }
            std::string value = lower(attributes[index + 1]);
            if ((key == "role" && (token(value, "navigation") || token(value, "doc-toc")))
                || (key == "epub:type" && token(value, "toc"))
                || ((key == "id" || key == "class") && (token(value, "toc") || token(value, "navigation")))
                || (key == "id" && value == "calibre_generated_inline_toc")
                || (key == "aria-hidden" && value == "true")) ignored = true;
            if (key == "style") {
                value.erase(std::remove_if(value.begin(), value.end(), [](char c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; }), value.end());
                if (value.find("display:none") != std::string::npos || value.find("visibility:hidden") != std::string::npos) ignored = true;
            }
        }
        const bool block = isBlock(name);
        if (block && !state.ignored()) state.flush();
        const int heading = name.size() == 2 && name[0] == 'h' && name[1] >= '1' && name[1] <= '6' ? name[1] - '0' : 0;
        state.frames.push_back({name, ignored, block, heading});
        if (name == "br" && !ignored) state.lineBreak();
    } catch (const std::bad_alloc &) { state.stop(EBOOK_KINDLE_HTML_LIMIT); }
      catch (...) { state.stop(EBOOK_KINDLE_HTML_INVALID); }
}

void endElement(void *context, const xmlChar *rawName) {
    auto &state = *static_cast<State *>(context);
    if (!state.event()) return;
    try {
        const std::string name = lower(rawName);
        for (size_t index = state.frames.size(); index > 0; --index) {
            if (state.frames[index - 1].name != name) continue;
            if (state.frames[index - 1].block && !state.frames[index - 1].ignored) state.flush();
            state.frames.resize(index - 1); return;
        }
    } catch (const std::bad_alloc &) { state.stop(EBOOK_KINDLE_HTML_LIMIT); }
      catch (...) { state.stop(EBOOK_KINDLE_HTML_INVALID); }
}
void characters(void *context, const xmlChar *text, int length) {
    auto &state = *static_cast<State *>(context);
    if (!state.event() || length <= 0) return;
    try { state.append(reinterpret_cast<const char *>(text), static_cast<size_t>(length)); }
    catch (const std::bad_alloc &) { state.stop(EBOOK_KINDLE_HTML_LIMIT); }
    catch (...) { state.stop(EBOOK_KINDLE_HTML_INVALID); }
}
void comment(void *context, const xmlChar *) { static_cast<State *>(context)->event(); }
void instruction(void *context, const xmlChar *, const xmlChar *) { static_cast<State *>(context)->event(); }
void ignoreMessage(void *, const char *, ...) {}
void fatal(void *context, const char *, ...) { static_cast<State *>(context)->stop(EBOOK_KINDLE_HTML_INVALID); }
xmlParserInputPtr resolveEntity(void *, const xmlChar *, const xmlChar *) { return nullptr; }
void ignoreSubset(void *, const xmlChar *, const xmlChar *, const xmlChar *) {}
void entityDeclaration(void *context, const xmlChar *, int, const xmlChar *, const xmlChar *, xmlChar *) {
    static_cast<State *>(context)->stop(EBOOK_KINDLE_HTML_INVALID);
}

bool validUTF8(const char *text, size_t length) {
    for (size_t i = 0; i < length;) {
        const auto first = static_cast<unsigned char>(text[i++]);
        if (first < 0x80) {
            if (first == 0 || first == 0x7F || (first < 0x20 && first != '\t' && first != '\r' && first != '\n' && first != '\f')) return false;
            continue;
        }
        size_t trailing = 0;
        unsigned char minimum = 0x80, maximum = 0xBF;
        if (first >= 0xC2 && first <= 0xDF) trailing = 1;
        else if (first >= 0xE0 && first <= 0xEF) { trailing = 2; if (first == 0xE0) minimum = 0xA0; if (first == 0xED) maximum = 0x9F; }
        else if (first >= 0xF0 && first <= 0xF4) { trailing = 3; if (first == 0xF0) minimum = 0x90; if (first == 0xF4) maximum = 0x8F; }
        else return false;
        if (trailing > length - i) return false;
        const auto second = static_cast<unsigned char>(text[i]);
        if (second < minimum || second > maximum) return false;
        for (size_t j = 1; j < trailing; ++j) {
            const auto byte = static_cast<unsigned char>(text[i + j]);
            if (byte < 0x80 || byte > 0xBF) return false;
        }
        i += trailing;
    }
    return true;
}
bool hasEntityDeclaration(const char *text, size_t length) {
    static const char keyword[] = "<!ENTITY";
    size_t matched = 0;
    for (size_t index = 0; index < length; ++index) {
        char byte = text[index];
        if (byte >= 'a' && byte <= 'z') byte = static_cast<char>(byte - ('a' - 'A'));
        matched = byte == keyword[matched] ? matched + 1 : (byte == '<' ? 1 : 0);
        if (matched == sizeof(keyword) - 1) return true;
    }
    return false;
}
} // namespace

extern "C" int ebook_kindle_html(const char *utf8, size_t length, void *context,
                                 int (*consume)(void *, const char *, size_t, int)) {
    if (!consume || (!utf8 && length != 0)) return EBOOK_KINDLE_HTML_INVALID;
    if (length == 0) return EBOOK_KINDLE_HTML_OK;
    if (length > maxBytes) return EBOOK_KINDLE_HTML_LIMIT;
    if (!validUTF8(utf8, length) || hasEntityDeclaration(utf8, length)) return EBOOK_KINDLE_HTML_INVALID;
    try {
        State state;
        state.context = context; state.consume = consume;
        state.frames.reserve(maxDepth); state.pending.reserve(4096);
        htmlSAXHandler sax = {};
        sax.startElement = startElement; sax.endElement = endElement;
        sax.characters = characters; sax.cdataBlock = characters;
        sax.comment = comment; sax.processingInstruction = instruction;
        sax.warning = ignoreMessage; sax.error = ignoreMessage; sax.fatalError = fatal;
        sax.resolveEntity = resolveEntity; sax.externalSubset = ignoreSubset;
        sax.internalSubset = ignoreSubset; sax.entityDecl = entityDeclaration;
        std::unique_ptr<htmlParserCtxt, decltype(&htmlFreeParserCtxt)> parser(
            htmlCreatePushParserCtxt(&sax, &state, nullptr, 0, nullptr, XML_CHAR_ENCODING_UTF8), htmlFreeParserCtxt);
        if (!parser) return EBOOK_KINDLE_HTML_LIMIT;
        state.parser = parser.get();
        htmlCtxtUseOptions(parser.get(), HTML_PARSE_RECOVER | HTML_PARSE_NONET | HTML_PARSE_NODEFDTD
            | HTML_PARSE_NOERROR | HTML_PARSE_NOWARNING | HTML_PARSE_COMPACT);
        parser->replaceEntities = 0; parser->loadsubset = 0; parser->validate = 0;
        // Feed incrementally so SAX limits can stop parsing before a DOM could
        // grow. NONET is defense in depth; there are no file/URL input callbacks,
        // external subsets are ignored and entity resolution returns null.
        for (size_t offset = 0; offset < length && state.result == EBOOK_KINDLE_HTML_OK;) {
            const size_t amount = std::min<size_t>(4096, length - offset);
            htmlParseChunk(parser.get(), utf8 + offset, static_cast<int>(amount), 0);
            offset += amount;
        }
        if (state.result == EBOOK_KINDLE_HTML_OK) htmlParseChunk(parser.get(), nullptr, 0, 1);
        if (state.result != EBOOK_KINDLE_HTML_OK) return state.result;
        const xmlError *error = xmlCtxtGetLastError(parser.get());
        if (error && error->code == XML_ERR_NO_MEMORY) return EBOOK_KINDLE_HTML_LIMIT;
        if (error && error->level == XML_ERR_FATAL) return EBOOK_KINDLE_HTML_INVALID;
        state.flush();
        if (state.result != EBOOK_KINDLE_HTML_OK) return state.result;
        return EBOOK_KINDLE_HTML_OK;
    } catch (const std::bad_alloc &) { return EBOOK_KINDLE_HTML_LIMIT; }
      catch (...) { return EBOOK_KINDLE_HTML_INVALID; }
}
