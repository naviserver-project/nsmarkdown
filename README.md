# nsmarkdown 0.1 (preview)

Server-side Markdown rendering for NaviServer, using bundled MD4C 0.6.0.
No browser JavaScript, external executable, or separately installed Markdown
library is required. Existing URL and ADP handlers remain unchanged.

## Build and installation

```
make NAVISERVER=/usr/local/ns
make install NAVISERVER=/usr/local/ns
```

Uses NaviServer's standard `Makefile.module`; installs `nsmarkdown.so` in
`bin` and `markdown-procs.tcl` plus `markdown-document.adp` in `tcl/nsmarkdown` (or the corresponding
paths configured in your NaviServer build). Tested with NaviServer 5.2.0a,
Tcl 8.6, macOS arm64. Other platforms still need build verification.

Load the native module in the configuration:

```tcl
ns_section ns/server/$server/modules {
    ns_param nsmarkdown nsmarkdown.so
}
```

The module's Tcl support is loaded through the usual module-library mechanism.
In a server startup Tcl file, register the desired Markdown URL patterns:

```tcl
ns_register_markdown /*.md
ns_register_markdown /*.markdown -dialect commonmark
```

This registers GET and HEAD. Paths are resolved through `ns_url2file`, using
NaviServer's configured page directory and URL mappings. Missing/unreadable
files return 404. Existing filters and access controls still apply.
Registration is explicit: merely loading the module does not expose files.

## Tcl rendering

```tcl
set html [ns_markdown {Hello **world**}]
set html [ns_markdown -dialect commonmark -- $text]
set html [ns_markdown -allowhtml true -- $trustedText]
set html [ns_markdown -hardbreaks true -- $text]
```

Returns an HTML fragment. Options:

* `-dialect gfm|commonmark`: default `gfm` enables tables, strikethrough,
  task lists and permissive autolinks, in addition to CommonMark.
* `-allowhtml boolean`: default false treats embedded HTML as text. Enable
  explicitly for trusted documents that need embedded HTML.
* `-hardbreaks boolean`: default false. When true, ordinary newlines inside
  a paragraph render as `<br>` rather than soft breaks. Applies to both
  dialects; paragraph boundaries and code blocks retain their normal behavior.
* `-metadata varName`: write code-block metadata to a variable in the caller's
  scope (including array elements or namespace-qualified names). The HTML
  return value is unchanged.
* `--`: ends options; recommended before arbitrary text.

The GFM setting is a selected set of MD4C extensions, not a promise of identical
GitHub or Marked output. No XoWiki markup, ADP evaluation, syntax highlighting,
or HTML sanitization is performed. In particular, disabling raw HTML does not
constitute a URL sanitizer; applications accepting untrusted input must apply
their own HTML/URL policy before publishing the output.

## Including a snippet from ADP

```html
<article class="ns-markdown">
<% ns_markdown_include introduction.md %>
</article>
```

```tcl
ns_markdown_include fragment.md -dialect commonmark -allowhtml true
```

Relative filenames resolve against `ns_adp_dir`; absolute filenames are also
accepted. Options follow the filename. The result is appended to the current
ADP output. Markdown source is read as UTF-8 and is never evaluated as Tcl or
ADP, including when raw HTML is enabled. Missing files raise an ordinary ADP
include error. Files are read and rendered on every request, so edits take
effect immediately; this preview does not yet cache rendered documents.
`ns_adp_include` itself is not replaced or modified.

## Code-block metadata and pre-rendering

```tcl
set html [ns_markdown -metadata metadata -- $text]
set languages [dict get $metadata languages]
set blocks [dict get $metadata codeblocks]
```

The metadata dictionary always has two keys:

* `languages`: unique nonempty language labels, in first-appearance order.
  Labels are case-sensitive and retain their original case.
* `codeblocks`: one dictionary per code block, in document order, with
  `language` and `info` keys. `info` is the complete MD4C info attribute,
  for example `highcharts title="Sales"`. Unlabelled fences and indented code
  blocks have empty language/info values. Inline code and raw HTML code
  elements are not included.

For example, fences labelled `tcl`, `highcharts`, and `tcl` produce:

```tcl
languages {tcl highcharts}
codeblocks {{language tcl info tcl}
            {language highcharts info {highcharts title="Sales"}}
            {language tcl info tcl}}
```

Info attributes are returned as text, not evaluated or interpreted as Tcl,
HTML, JSON, or asset URLs. Entity spelling such as `&quot;` remains in metadata.
Each call replaces the destination dictionary, including when there are no
code blocks. Metadata assignment errors are propagated as Tcl errors.
There is no implicit page-global accumulation; collect the dictionaries from
individual snippets when a page needs combined metadata.

Metadata collection uses an additional MD4C parser pass only when requested.
The bundled upstream sources and normal HTML rendering are unchanged.

Use `ns_markdown_parse` to render a UTF-8 file **without appending output**:

```tcl
set body [ns_markdown_parse -file report.md -metadata metadata]
```

`-file filename` is required. The command accepts the same renderer options as
`ns_markdown`, before or after `-file`. Relative files resolve against the active
ADP directory, or the process working directory outside ADP; absolute paths
also work. Contents are never evaluated as ADP or Tcl. Missing files raise an
error without overwriting the metadata destination.

In an ADP page, pre-render before emitting the head:

```html
<%
set body [ns_markdown_parse -file report.md -metadata metadata]
set languages [dict get $metadata languages]
# Map these labels to application-approved highlighter/chart assets here.
%>
<!doctype html>
<html>
<head>
  <title>Report</title>
  <!-- Emit the selected stylesheets and scripts here, once per page. -->
</head>
<body>
  <% ns_adp_append $body %>
</body>
</html>
```

For an include, the metadata variable also belongs to the calling ADP frame:

```tcl
ns_markdown_include report.md -metadata metadata
set languages [dict get $metadata languages]
```

Includes append immediately, so pre-render with `ns_markdown_parse` when asset
choices must be known before the page head. To combine several files, append
returned bodies and merge their `languages` lists (or build a dictionary of
required capabilities) before emitting the head.

The application owns the mapping from labels to assets: `tcl` or `json` can
request a syntax highlighter; a distinct `highcharts` label can request a JSON
chart initializer. A plain `json` block remains displayed code unless the
application explicitly configures otherwise. Do not treat labels or info strings
as executable commands or arbitrary script URLs. Chart initializers can read
code-element text with `JSON.parse`; Markdown itself does not execute it.
See `examples/metadata.adp` for a working pre-rendering example.

## Themes and syntax highlighting

The page handler uses `::nsmarkdown::document $content` to wrap the fragment
in a complete HTML document with UTF-8 and viewport metadata and a
`<main class="ns-markdown">` container. Replace this Tcl procedure in a server
startup file to supply a site-specific layout, title, stylesheet, or ADP master.
It receives already rendered HTML; append it as data rather than evaluating it
as an ADP template.

The module installs no CSS or JavaScript and makes no CDN requests. Semantic
headings, lists and tables inherit the site's styling. Scope Markdown-specific
CSS under `.ns-markdown` to avoid affecting surrounding ADP content.
Fenced code language hints produce, for example,
`<pre><code class="language-tcl">…</code></pre>`, suitable for an application
highlighter. Load its assets once in the surrounding page, not per snippet.
The same conventions allow sharing styles and highlighting assets with the
OpenACS Markdown editor, although parser edge cases can differ.

## Browser-processing examples

[View Markdown source and rendered examples](doc/examples.md) directly on GitHub,
including syntax-highlighted code and a Highcharts chart preview.

Two complete examples pre-render Markdown with metadata and select assets in
the page head from a fixed list:

* `examples/highlighting.adp` renders `highlighting.md` with Tcl, SQL and JSON
  fences. It loads highlight.js and its Tcl grammar only when requested
  by metadata, and supplies light/dark highlight themes.
* `examples/highcharts.adp` renders `highcharts.md`. Its `highcharts` fence
  contains a JSON chart configuration, processed with Highcharts. The
  original JSON remains available in a details element after chart creation;
  errors leave the original code visible. A `json` label never selects a chart.

Both use the small shared `code-processors.js` initializer. Deferred scripts
preserve library/initializer order and run after the document is parsed. The
examples make no changes to the core renderer or default page handlers.

The [complete examples page](doc/examples.md) shows all Markdown, ADP,
JavaScript and CSS source, including the unversioned library imports, together
with screenshots of the rendered results. It can be read directly on GitHub
without a local test server.

To run the interactive versions, keep each ADP page and its Markdown input
together with `code-processors.js` and `code-examples.css` in an ADP-enabled
page directory on a server with the updated module installed. Use that server's
own URL to open the ADP page. Repository links show the source files; they are
not links to a publicly hosted running demo.

The automated HTTP tests inspect asset selection without downloading these libraries.
The examples load current upstream releases through unversioned jsDelivr URLs. Internet access
is required for highlighting and chart rendering; the Markdown source content
is still readable without them. Replace those URLs with locally hosted assets
if desired. Library licenses are separate from this module's MPL 2.0 license;
Highcharts use is subject to its own licensing terms. See the
[highlight.js documentation](https://highlightjs.org/#usage),
[Highcharts installation guide](https://www.highcharts.com/docs/getting-started/installation)
and [Highcharts licensing](https://www.highcharts.com/license).

## Tests

From the module directory:

```
make test
make test TESTFLAGS="-verbose bpse"
make test TESTFLAGS="-file render.test"
make test TESTPORT=18087
```

The standard `tcltest` suite runs inside NaviServer. `render.test` checks
Unicode, dialects, code fences, embedded HTML, hard breaks, argument handling,
ADP snippets and documentation templates. `metadata.test` checks code-block
metadata, caller scope, file pre-rendering and include forwarding.
`http.test` uses `ns_http` to check
GET/HEAD delivery, styling, missing pages and rejected documentation paths.
No Python or separate manually started server is required.

The test server listens only on 127.0.0.1 (port 18086 by default). `TESTPORT`
selects another port; `NSD` overrides the executable. Logs and temporary files
are kept under `tests/.test`, excluded from version control. The suite shuts
the server down after testing and reports a nonzero exit status on failure.
The missing-include test temporarily disables Error severity and restores its
previous setting in test cleanup.

## Upstream maintenance

`vendor/md4c` contains unmodified upstream source and its MIT license.
See `vendor/md4c/UPSTREAM` for the exact release and commit. Use `make help`
for build targets and variables. Run `make refresh-md4c` for the latest stable
release, or `make refresh-md4c MD4C_VERSION=0.6.0` to select a release.
The refresh target requires Git and network access, validates all required
files before replacing them, and records the upstream tag and commit.
Unchanged files retain their timestamps. Review the resulting changes.
Update these files
as a unit, preserve the license, and rerun rendering and HTTP tests. The module
currently builds the bundled sources only; system-library selection can be
added without changing the public Tcl interface.

Runtime module information includes the bundled MD4C version and project URL
in the build tag. The module version remains independent. The MD4C version is
derived at build time from `vendor/md4c/UPSTREAM`, including after a refresh.

## Browsing NaviServer documentation

There are two separate installation steps (paths below are relative to the
NaviServer installation prefix, normally `/usr/local/ns`):

* **NaviServer's `make install`** installs the **NaviServer README**, not this
  module's README, as `pages/doc/README.md`, and its release notes as
  `pages/doc/NEWS.md`. The default start page links to `/doc/README.md` and
  `/doc/NEWS.md`.
* **nsmarkdown's `make install`** installs the module binary and Tcl/ADP support,
  plus **this module's README** as `pages/doc/nsmarkdown/README.md`. Its examples
  documentation and screenshots are installed beneath the same directory.
  Browse `/doc/nsmarkdown/README.md` for the module documentation and
  `/doc/nsmarkdown/doc/examples.md` for the complete examples. Executable ADP
  examples are not installed into the public page directory automatically.

The shared `Makefile.module` rules install a module's `README.md` automatically
under `pages/doc/<module>/README.md`. Modules can set `MODULE_DOC_FILES` to include
additional documentation and assets (relative paths are preserved), or set it
empty to opt out. `MODULE_DOC_DIR` overrides the destination; `DESTDIR` is
supported for staged installations. Install the updated NaviServer build rules
before installing nsmarkdown to obtain this documentation installation support.

Optionally, install or refresh only the module documentation, without rebuilding
or reinstalling the binary and Tcl/ADP support:

```sh
make install-module-docs NAVISERVER=/usr/local/ns
```

This target uses the same destination and file list as `make install`, which
already includes this step.

Without nsmarkdown, ordinary fastpath serves these Markdown files using
NaviServer's existing `text/markdown` MIME mapping. The default configuration's
module-specific snippet automatically loads a readable `nsmarkdown.so` from
`[ns_info bindir]`. After installing the module and restarting NaviServer, the
same URLs render as styled HTML; no `extramodules` setting is required.
`make install` itself does not restart the server.

The documentation handler follows `[ns_server pagedir]/doc`. With a custom page
directory, install or copy the documentation there (and set `MODULE_DOC_DIR`
accordingly for module documentation). Only `.md` and `.markdown` URLs are
registered, leaving existing HTML manuals, stylesheets and images to their
normal handlers. The OpenACS configuration also auto-loads the module when
available, but retains OpenACS's own documentation routing.

Other configurations can register the mount in a server startup file:

```tcl
ns_register_markdown_docs /path/to/naviserver /doc/markdown
```

An optional third argument selects a stylesheet URL. The default is the same
`/doc/naviserver/man-5.0.css` used by the start page. `markdown-document.adp`
uses the documentation's header, color/theme variables and `doctools` content
class, including the stylesheet's dark-mode support. It receives rendered HTML
as data, so embedded ADP is never executed. Relative Markdown links retain the
mount prefix. The Markdown handler provides no directory listing or general asset serving: only
`.md` and `.markdown` files are served; dot paths, traversal and symbolic links
are rejected. Images and other assets under the page directory remain available through fastpath.


## License

The module code is licensed under MPL 2.0, following NaviServer; see `LICENSE`.
The bundled, unmodified MD4C sources retain their upstream MIT license and
copyright notices in `vendor/md4c`.
