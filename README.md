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
`bin` and `markdown-procs.tcl` in `modules/tcl/nsmarkdown` (or the corresponding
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
ADP snippets and documentation templates. `http.test` uses `ns_http` to check
GET/HEAD delivery, styling, missing pages and rejected documentation paths.
No Python or separate manually started server is required.

The test server listens only on 127.0.0.1 (port 18086 by default). `TESTPORT`
selects another port; `NSD` overrides the executable. Logs and temporary files
are kept under `tests/.test`, excluded from version control. The suite shuts
the server down after testing and reports a nonzero exit status on failure.
The missing-include test temporarily disables Error severity and restores its
previous setting in test cleanup.

## License

The module code is licensed under MPL 2.0, following NaviServer; see `LICENSE`.
The bundled, unmodified MD4C sources retain their upstream MIT license and
copyright notices in `vendor/md4c`.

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

The basic NaviServer configuration (`conf/nsd-config.d`) always installs
`README.md` and `NEWS.md` in `pages/doc` and links to `/doc/README.md` and
`/doc/NEWS.md` from the start page. Without nsmarkdown, ordinary fastpath
serves the original files using NaviServer's existing `text/markdown` MIME
mapping; no MIME override or fallback handler is required.

The module-specific configuration snippet automatically loads `nsmarkdown.so`
when it is a readable file in `[ns_info bindir]`. After installing the module
and restarting, the same URLs render as styled HTML. No `extramodules` setting
is required. The handler root follows `[ns_server pagedir]/doc`, including
when a custom page directory is configured; place the documents there.
Only `.md` and `.markdown` URLs are registered, leaving existing HTML manuals,
stylesheets, images and other documentation assets to their normal handlers.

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
