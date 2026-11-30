# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

source [file join [file dirname [info script]] .. .. .. markdown-procs.tcl]
ns_register_markdown /*.md
ns_register_adp GET /*.adp
ns_register_adp HEAD /*.adp
ns_register_markdown_docs [file join [file dirname [info script]] .. .. .. examples] /doc/markdown
