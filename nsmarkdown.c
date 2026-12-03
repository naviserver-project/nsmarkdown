/* SPDX-License-Identifier: MPL-2.0
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/.
 */
#include "ns.h"
#include ".md4c-info.h"
#include "vendor/md4c/md4c-html.h"
#include <limits.h>

#define NSMARKDOWN_VERSION "0.1"

NS_EXPORT int Ns_ModuleVersion = 1;
NS_EXPORT Ns_ModuleInitProc Ns_ModuleInit;
static Ns_TclTraceProc AddCommands;
static Tcl_ObjCmdProc MarkdownObjCmd;

typedef struct Output {
    Tcl_DString data;
    int failed;
} Output;

#if defined(NS_MODULE_INFO_VERSION) && defined(NS_MODULE_TAG)
NS_EXPORT Ns_ModuleInfoProc Ns_ModuleGetInfo;

NS_EXPORT void
Ns_ModuleGetInfo(Ns_ModuleInfo *infoPtr)
{
    Ns_ModuleInfoInit(infoPtr, NS_MODULE_INFO_VERSION, NS_MODULE_NAME,
                     NSMARKDOWN_VERSION, NS_MODULE_TAG "; MD4C " NSMARKDOWN_MD4C_VERSION
                     " https://github.com/mity/md4c", "markdown", 1u);
}
#endif

Ns_ReturnCode
Ns_ModuleInit(const char *server, const char *UNUSED(module))
{
    Ns_ReturnCode result;

    if (server == NULL) {
        Ns_Log(Error, "nsmarkdown requires a virtual server");
        return NS_ERROR;
    }
    result = Ns_TclRegisterTrace(server, AddCommands, NULL, NS_TCL_TRACE_CREATE);
    if (result == NS_OK) {
        Ns_Log(Notice, "nsmarkdown: version %s loaded, based on MD4C %s",
               NSMARKDOWN_VERSION, NSMARKDOWN_MD4C_VERSION);
    }
    return result;
}

static int
AddCommands(Tcl_Interp *interp, const void *UNUSED(arg))
{
    Tcl_CreateObjCommand(interp, "ns_markdown", MarkdownObjCmd, NULL, NULL);
    Tcl_CreateObjCommand(interp, "ns_markdown_parse", MarkdownObjCmd, INT2PTR(1), NULL);
    return TCL_OK;
}

static void
AppendHtml(const MD_CHAR *text, MD_SIZE size, void *arg)
{
    Output *out = arg;

    if (size > INT_MAX || Tcl_DStringLength(&out->data) > INT_MAX - (int)size) {
        out->failed = 1;
    } else if (!out->failed) {
        Tcl_DStringAppend(&out->data, text, (int)size);
    }
}

/* Collect code-block attributes without changing the upstream HTML renderer. */
typedef struct Metadata {
    Tcl_Interp  *interp;
    Tcl_Encoding encoding;
    Tcl_Obj     *languages;
    Tcl_Obj     *codeblocks;
    Tcl_Obj     *seen;
} Metadata;

static Tcl_Obj *
AttributeObj(const MD_ATTRIBUTE *attribute, Tcl_Encoding encoding)
{
    Tcl_DString decoded;
    Tcl_Obj    *result;

    if (attribute->size == 0u) {
        return Tcl_NewStringObj("", 0);
    }
    Tcl_ExternalToUtfDString(encoding, attribute->text,
                            (TCL_SIZE_T)attribute->size, &decoded);
    result = Tcl_NewStringObj(Tcl_DStringValue(&decoded), Tcl_DStringLength(&decoded));
    Tcl_DStringFree(&decoded);
    return result;
}

static int
MetadataBlock(MD_BLOCKTYPE type, void *detail, void *arg)
{
    Metadata *metadata = arg;
    int       result = TCL_OK;

    if (type == MD_BLOCK_CODE) {
        const MD_BLOCK_CODE_DETAIL *code = detail;
        Tcl_Obj *language = AttributeObj(&code->lang, metadata->encoding);
        Tcl_Obj *record = Tcl_NewDictObj();
        Tcl_Obj *seen = NULL;

        Tcl_IncrRefCount(language);
        Tcl_IncrRefCount(record);
        result = Tcl_DictObjPut(metadata->interp, record,
                               Tcl_NewStringObj("language", -1), language);
        if (result == TCL_OK) {
            result = Tcl_DictObjPut(metadata->interp, record,
                                   Tcl_NewStringObj("info", -1),
                                   AttributeObj(&code->info, metadata->encoding));
        }
        if (result == TCL_OK) {
            result = Tcl_ListObjAppendElement(metadata->interp, metadata->codeblocks, record);
        }
        if (result == TCL_OK && Tcl_GetCharLength(language) != 0) {
            result = Tcl_DictObjGet(metadata->interp, metadata->seen, language, &seen);
            if (result == TCL_OK && seen == NULL) {
                result = Tcl_DictObjPut(metadata->interp, metadata->seen,
                                       language, Tcl_NewBooleanObj(1));
                if (result == TCL_OK) {
                    result = Tcl_ListObjAppendElement(metadata->interp, metadata->languages, language);
                }
            }
        }
        Tcl_DecrRefCount(record);
        Tcl_DecrRefCount(language);
    }
    return result == TCL_OK ? 0 : 1;
}

static int
IgnoreBlock(MD_BLOCKTYPE UNUSED(type), void *UNUSED(detail), void *UNUSED(arg))
{
    return 0;
}

static int
IgnoreSpan(MD_SPANTYPE UNUSED(type), void *UNUSED(detail), void *UNUSED(arg))
{
    return 0;
}

static int
IgnoreText(MD_TEXTTYPE UNUSED(type), const MD_CHAR *UNUSED(text),
           MD_SIZE UNUSED(size), void *UNUSED(arg))
{
    return 0;
}

static int
SetMetadata(Tcl_Interp *interp, Tcl_Obj *variable, Tcl_Encoding encoding,
            const char *input, MD_SIZE size, unsigned flags)
{
    Metadata metadata;
    MD_PARSER parser = {
        0u, flags, MetadataBlock, IgnoreBlock, IgnoreSpan, IgnoreSpan,
        IgnoreText, NULL, NULL
    };
    Tcl_Obj *dictionary = Tcl_NewDictObj();
    int      result = TCL_ERROR;

    metadata.interp = interp;
    metadata.encoding = encoding;
    metadata.languages = Tcl_NewListObj(0, NULL);
    metadata.codeblocks = Tcl_NewListObj(0, NULL);
    metadata.seen = Tcl_NewDictObj();
    Tcl_IncrRefCount(dictionary);
    Tcl_IncrRefCount(metadata.languages);
    Tcl_IncrRefCount(metadata.codeblocks);
    Tcl_IncrRefCount(metadata.seen);

    /* Match MD_HTML_FLAG_SKIP_UTF8_BOM used for HTML rendering. */
    if (size >= 3u && (unsigned char)input[0] == 0xefu
        && (unsigned char)input[1] == 0xbbu && (unsigned char)input[2] == 0xbfu) {
        input += 3;
        size -= 3u;
    }
    if (md_parse(input, size, &parser, &metadata) != 0) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Markdown metadata parsing failed", -1));
    } else if (Tcl_DictObjPut(interp, dictionary, Tcl_NewStringObj("languages", -1), metadata.languages) == TCL_OK
               && Tcl_DictObjPut(interp, dictionary, Tcl_NewStringObj("codeblocks", -1), metadata.codeblocks) == TCL_OK
               && Tcl_ObjSetVar2(interp, variable, NULL, dictionary, TCL_LEAVE_ERR_MSG) != NULL) {
        result = TCL_OK;
    }
    Tcl_DecrRefCount(metadata.seen);
    Tcl_DecrRefCount(metadata.codeblocks);
    Tcl_DecrRefCount(metadata.languages);
    Tcl_DecrRefCount(dictionary);
    return result;
}

static int
MarkdownObjCmd(ClientData arg, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[])
{
    unsigned     flags =
      MD_FLAG_TABLES | MD_FLAG_STRIKETHROUGH
      | MD_FLAG_TASKLISTS | MD_FLAG_PERMISSIVEAUTOLINKS;
    TCL_SIZE_T   length;
    const char  *input;
    Tcl_Encoding encoding;
    Tcl_DString  utf8, decoded;
    int          allowHtml = 0, hardBreaks = 0, dialect = 1, rc;
    Tcl_Obj     *textObj = NULL, *fileObj = NULL, *metadataObj = NULL;
    bool         parseFile = (arg != NULL);
    Output       out;
    static Ns_ObjvTable dialects[] = {
        {"commonmark", 0u},
        {"gfm",        1u},
        {NULL,         0u}
    };
    Ns_ObjvSpec opts[] = {
        {"-file",     Ns_ObjvObj,   &fileObj, NULL},
        {"-dialect", Ns_ObjvIndex, &dialect, dialects},
        {"-allowhtml",  Ns_ObjvBool,  &allowHtml,  NULL},
        {"-hardbreaks", Ns_ObjvBool,  &hardBreaks, NULL},
        {"-metadata", Ns_ObjvObj, &metadataObj, NULL},
        {"--",       Ns_ObjvBreak, NULL,     NULL},
        {NULL, NULL, NULL, NULL}
    };
    Ns_ObjvSpec args[] = {
        {"text", Ns_ObjvObj, &textObj, NULL},
        {NULL, NULL, NULL, NULL}
    };

    if (Ns_ParseObjv(parseFile ? opts : opts + 1, parseFile ? NULL : args,
                     interp, 1, objc, objv) != NS_OK) {
        return TCL_ERROR;
    }
    if (parseFile) {
        Tcl_Obj *readArgs[2];

        if (fileObj == NULL) {
            Tcl_SetObjResult(interp, Tcl_NewStringObj("missing required option -file", -1));
            return TCL_ERROR;
        }
        readArgs[0] = Tcl_NewStringObj("::nsmarkdown::read_file", -1);
        readArgs[1] = fileObj;
        Tcl_IncrRefCount(readArgs[0]);
        Tcl_IncrRefCount(readArgs[1]);
        rc = Tcl_EvalObjv(interp, 2, readArgs, TCL_EVAL_DIRECT);
        Tcl_DecrRefCount(readArgs[1]);
        Tcl_DecrRefCount(readArgs[0]);
        if (rc != TCL_OK) {
            return rc;
        }
        textObj = Tcl_GetObjResult(interp);
        Tcl_IncrRefCount(textObj);
    }
    if (dialect == 0) {
      flags = MD_DIALECT_COMMONMARK;
    }
    if (!allowHtml) {
      flags |= MD_FLAG_NOHTML;
    }
    if (hardBreaks) {
      flags |= MD_FLAG_HARD_SOFT_BREAKS;
    }
    input = Tcl_GetStringFromObj(textObj, &length);
    encoding = Tcl_GetEncoding(interp, "utf-8");
    if (encoding == NULL) {
        if (parseFile) {
            Tcl_DecrRefCount(textObj);
        }
        return TCL_ERROR;
    }

    Tcl_UtfToExternalDString(encoding, input, length, &utf8);
    if (parseFile) {
        Tcl_DecrRefCount(textObj);
    }
    Tcl_DStringInit(&out.data);
    out.failed = 0;
    rc = md_html(Tcl_DStringValue(&utf8), (MD_SIZE)Tcl_DStringLength(&utf8),
                 AppendHtml, &out, flags, MD_HTML_FLAG_SKIP_UTF8_BOM);
    if (rc != 0 || out.failed) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Markdown rendering failed", -1));
        rc = TCL_ERROR;
    } else if (metadataObj != NULL
               && SetMetadata(interp, metadataObj, encoding, Tcl_DStringValue(&utf8),
                              (MD_SIZE)Tcl_DStringLength(&utf8), flags) != TCL_OK) {
        rc = TCL_ERROR;
    } else {
        Tcl_ExternalToUtfDString(encoding, Tcl_DStringValue(&out.data),
                                Tcl_DStringLength(&out.data), &decoded);
        Tcl_SetObjResult(interp, Tcl_NewStringObj(Tcl_DStringValue(&decoded), Tcl_DStringLength(&decoded)));
        Tcl_DStringFree(&decoded);
        rc = TCL_OK;
    }
    Tcl_DStringFree(&utf8);
    Tcl_DStringFree(&out.data);
    Tcl_FreeEncoding(encoding);
    return rc;
}


/*
 * Local Variables:
 * mode: c
 * c-basic-offset: 4
 * fill-column: 78
 * indent-tabs-mode: nil
 * End:
 */
