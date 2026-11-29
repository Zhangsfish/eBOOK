#ifndef EBOOK_KINDLE_HTML_H
#define EBOOK_KINDLE_HTML_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

enum EbookKindleHTMLResult {
    EBOOK_KINDLE_HTML_OK = 0,
    EBOOK_KINDLE_HTML_INVALID = 1,
    EBOOK_KINDLE_HTML_LIMIT = 2,
    EBOOK_KINDLE_HTML_CALLBACK = 3
};

/* Inert UTF-8 HTML text extraction; no resource loading or script evaluation.
 * consume returns zero to continue, nonzero to cancel. text is valid only for
 * that callback. headingLevel is 1...6 for headings, otherwise zero.
 * All emitted paragraphs are provisional until this function returns OK.
 * On any failure the caller must discard the entire staged import.
 * Empty or ignored-only sections return OK without callbacks; the caller must
 * reject an entire book with no readable text. utf8 may be null only at length 0.
 * Limits: 16 MiB input/output, 100000 events/paragraphs, 96 nesting levels,
 * 256 KiB per paragraph. No global libxml handlers or loader are changed.
 */
int ebook_kindle_html(const char *utf8, size_t length, void *context,
                      int (*consume)(void *context, const char *text,
                                     size_t length, int headingLevel));

#ifdef __cplusplus
}
#endif
#endif
