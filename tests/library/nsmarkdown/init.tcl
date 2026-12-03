# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

source [file join [file dirname [info script]] markdown-procs.tcl]
ns_register_markdown /*.md
ns_register_adp GET /*.adp
ns_register_adp HEAD /*.adp
ns_register_markdown_docs [file join [file dirname [info script]] .. .. .. examples] /doc/markdown

ns_register_proc GET /metadata-include {
    set html [ns_adp_parse -cwd [ns_server pagedir] {<%
        ns_markdown_include index.md -metadata meta
        ns_adp_append "<aside>[dict get $meta languages]</aside>"
    %>}]
    ns_return 200 text/html $html
}
