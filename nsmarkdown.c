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

static Ns_ReturnCode
AddCommands(Tcl_Interp *interp, const void *UNUSED(arg))
{
    Tcl_CreateObjCommand(interp, "ns_markdown", MarkdownObjCmd, NULL, NULL);
    return NS_OK;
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

static int
MarkdownObjCmd(ClientData UNUSED(arg), Tcl_Interp *interp, int objc, Tcl_Obj *const objv[])
{
    unsigned     flags =
      MD_FLAG_TABLES | MD_FLAG_STRIKETHROUGH
      | MD_FLAG_TASKLISTS | MD_FLAG_PERMISSIVEAUTOLINKS;
    TCL_SIZE_T   length;
    const char  *input;
    Tcl_Encoding encoding;
    Tcl_DString  utf8, decoded;
    int          allowHtml = 0, hardBreaks = 0, dialect = 1, rc;
    Tcl_Obj     *textObj = NULL;
    Output       out;
    static Ns_ObjvTable dialects[] = {
        {"commonmark", 0u},
        {"gfm",        1u},
        {NULL,         0u}
    };
    Ns_ObjvSpec opts[] = {
        {"-dialect", Ns_ObjvIndex, &dialect, dialects},
        {"-allowhtml",  Ns_ObjvBool,  &allowHtml,  NULL},
        {"-hardbreaks", Ns_ObjvBool,  &hardBreaks, NULL},
        {"--",       Ns_ObjvBreak, NULL,     NULL},
        {NULL, NULL, NULL, NULL}
    };
    Ns_ObjvSpec args[] = {
        {"text", Ns_ObjvObj, &textObj, NULL},
        {NULL, NULL, NULL, NULL}
    };

    if (Ns_ParseObjv(opts, args, interp, 1, objc, objv) != NS_OK) {
        return TCL_ERROR;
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
      return TCL_ERROR;
    }

    Tcl_UtfToExternalDString(encoding, input, length, &utf8);
    Tcl_DStringInit(&out.data);
    out.failed = 0;
    rc = md_html(Tcl_DStringValue(&utf8), (MD_SIZE)Tcl_DStringLength(&utf8),
                 AppendHtml, &out, flags, MD_HTML_FLAG_SKIP_UTF8_BOM);
    Tcl_DStringFree(&utf8);
    if (rc != 0 || out.failed) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("Markdown rendering failed", -1));
        rc = TCL_ERROR;
    } else {
        Tcl_ExternalToUtfDString(encoding, Tcl_DStringValue(&out.data),
                                Tcl_DStringLength(&out.data), &decoded);
        Tcl_SetObjResult(interp, Tcl_NewStringObj(Tcl_DStringValue(&decoded), Tcl_DStringLength(&decoded)));
        Tcl_DStringFree(&decoded);
        rc = TCL_OK;
    }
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
