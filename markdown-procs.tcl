# SPDX-License-Identifier: MPL-2.0
#
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

namespace eval ::nsmarkdown {}

nsv_set nsmarkdown documentation_template \
    [file join [file dirname [info script]] markdown-document.adp]

# Read each time: changes are immediately visible; no stale application cache.
proc ::nsmarkdown::read {path} {
    set channel [open $path r]
    try {
        fconfigure $channel -encoding utf-8 -translation auto
        return [::read $channel]
    } finally {
        close $channel
    }
}

# ns_markdown_parse resolves relative files against the active ADP directory,
# or the process working directory when called outside ADP.
proc ::nsmarkdown::read_file {path} {
    if {[file pathtype $path] eq "relative"} {
        set directory [ns_adp_dir]
        if {$directory ne ""} {
            set path [file join $directory $path]
        }
    }
    return [::nsmarkdown::read $path]
}

# Like ns_adp_include, relative paths require an active ADP directory.
# Evaluate the native command in the caller's frame for -metadata variables.
proc ns_markdown_include {path args} {
    if {[file pathtype $path] eq "relative" && [ns_adp_dir] eq ""} {
        error "relative Markdown include requires an ADP directory"
    }
    set source [::nsmarkdown::read_file $path]
    ns_adp_append [uplevel 1 [list ns_markdown {*}$args -- $source]]
}

# Register explicitly; loading the module never changes existing URL mappings.
proc ns_register_markdown {url args} {
    # Validate renderer options before registering the handler.
    ns_markdown {*}$args -- ""
    foreach method {GET HEAD} {
        ns_register_proc $method $url ::nsmarkdown::page $args
    }
}

proc ::nsmarkdown::page {options} {
    set path [ns_url2file [ns_conn url]]
    if {![file isfile $path] || ![file readable $path]} {
        ns_returnnotfound
        return
    }
    set content [ns_markdown {*}$options -- [::nsmarkdown::read $path]]
    # A site can replace this proc to supply an ADP master or theme assets.
    ns_return 200 text/html [::nsmarkdown::document $content]
}

proc ::nsmarkdown::document {content} {
    return [subst -nocommands -nobackslashes [ns_trim -delimiter | {
        |<!doctype html>
        |<html>
        |  <head>
        |    <meta charset="utf-8">
        |    <meta name="viewport" content="width=device-width, initial-scale=1">
        |    <title>Markdown</title>
        |  </head>
        |  <body>
        |    <main class="ns-markdown">$content</main>
        |  </body>
        |</html>
    }]]
}

# A separate documentation mount leaves the normal page-directory handler intact.
proc ns_register_markdown_docs {root {url /doc/markdown} {stylesheet /doc/naviserver/man-5.0.css}} {
    set root [file normalize $root]
    set url [string trimright $url /]
    if {![file isdirectory $root]} {
        error "Markdown documentation root is not a directory: $root"
    }
    if {![string match /* $url] || $url eq "" || [regexp {[?*\[\]#]} $url]} {
        error "Markdown documentation URL must be an absolute literal path"
    }
    foreach pattern [list $url/*.md $url/*.markdown] {
        foreach method {GET HEAD} {
            ns_register_proc $method $pattern ::nsmarkdown::documentation $root $url $stylesheet
        }
    }
    nsv_set nsmarkdown documentation_url $url
}

proc ::nsmarkdown::documentation {root url stylesheet} {
    set request [ns_conn url]
    set relative [string range $request [string length $url/] end]
    set parts [split $relative /]
    set path $root
    # Reject traversal and symlinks, including a final symlink to an outside file.
    foreach part $parts {
        if {$part in {"" . ..} || [string index $part 0] eq "."
            || [string first \\ $part] >= 0 || [string first : $part] >= 0} {
            ns_returnnotfound
            return
        }
        set path [file join $path $part]
        if {![catch {file type $path} type] && $type eq "link"} {
            ns_returnnotfound
            return
        }
    }
    if {[string tolower [file extension $path]] ni {.md .markdown}
        || ![file isfile $path] || ![file readable $path]} {
        ns_returnnotfound
        return
    }
    set content [ns_markdown -- [::nsmarkdown::read $path]]
    set template [nsv_get nsmarkdown documentation_template]
    ns_return 200 text/html [ns_adp_parse -file $template [file tail $path] $content $stylesheet]
}

# Local variables:
#    mode: tcl
#    tcl-indent-level: 4
#    indent-tabs-mode: nil
# End:
