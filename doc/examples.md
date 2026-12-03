# Code processing: complete source and rendered output

This page shows the Markdown source, complete ADP templates, JavaScript library
imports, browser initialization code and styles used by both examples. The
screenshots show their actual browser rendering directly on GitHub.

GitHub displays this source and the screenshots; running the interactive pages
requires an ADP-enabled NaviServer with the updated nsmarkdown module. All files
needed for the examples are included below. The third-party libraries are loaded
from the explicit, unversioned CDN URLs shown in the ADP templates.

## Syntax highlighting

The page pre-renders its Markdown and checks the metadata for recognised
languages before emitting the head. It selects highlight.js, a light/dark theme,
and the Tcl grammar from a fixed list. SQL and JSON are included in the common
highlight.js build. No language name is turned into an arbitrary script URL.

### Markdown source: highlighting.md

````markdown
# Syntax highlighting from Markdown metadata

This page pre-renders the file with `ns_markdown_parse -metadata` and loads
highlight.js only because it contains recognised code languages.

## Tcl

```tcl
set html [ns_markdown -metadata metadata {Hello **NaviServer**}]
foreach language [dict get $metadata languages] {
    ns_log notice "Required processor: $language"
}
```

## SQL

```sql
SELECT package_key, count(*) AS instances
FROM apm_packages
GROUP BY package_key
ORDER BY instances DESC;
```

## JSON is displayed code

A `json` fence is highlighted, not turned into a chart or executed.

```json
{
  "module": "nsmarkdown",
  "features": ["Markdown", "ADP snippets", "code metadata"],
  "serverSideRendering": true
}
```

The language labels select entries in a fixed asset list. They are never used
as script URLs or executable commands. Try the [Highcharts example](highcharts.adp)
for a fence that requests a different browser processor.
````

### Browser rendering

![Tcl and SQL blocks highlighted by highlight.js](images/highlighting.jpg)

### Complete ADP page: highlighting.adp

This template includes the unversioned highlight.js imports. The shared initializer
and stylesheet it references are shown in full below.

```html
<%
# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

# The metadata controls a fixed list of assets, before any HTML is emitted.
set body [ns_markdown_parse -file highlighting.md -metadata metadata]
set languages [dict get $metadata languages]
set needHighlight 0
foreach language {tcl sql json} {
    if {$language in $languages} {set needHighlight 1}
}
%><!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>nsmarkdown: syntax highlighting</title>
  <link rel="stylesheet" href="code-examples.css">
  <%
  if {$needHighlight} {
      ns_adp_append {
        <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets/styles/github.min.css">
        <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets/styles/github-dark.min.css" media="(prefers-color-scheme: dark)">
        <script defer src="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets/highlight.min.js"></script>
      }
      if {"tcl" in $languages} {
          ns_adp_append {<script defer src="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets/languages/tcl.min.js"></script>}
      }
  }
  %>
  <script defer src="code-processors.js"></script>
</head>
<body>
  <nav><a href="highlighting.adp">Syntax highlighting</a> | <a href="highcharts.adp">Highcharts</a> | <a href="metadata.adp">Metadata</a></nav>
  <main class="ns-markdown"><% ns_adp_append $body %></main>
</body>
</html>
```

## Highcharts from JSON

The `highcharts` fence selects chart processing. The ADP page includes Highcharts
and its accessibility module in the head. The initializer reads the code block
with `JSON.parse`, creates the chart, and retains the original JSON under
**Chart configuration**. A normal `json` fence remains displayed code.

### Markdown source: highcharts.md

````markdown
# A chart described in a Markdown code block

The server reports the `highcharts` language in metadata. The page uses that
information to include Highcharts before sending its body. The browser reads
the code block as JSON and creates this column chart.

```highcharts
{
  "chart": {"type": "column"},
  "title": {"text": "Example requests handled by NaviServer"},
  "subtitle": {"text": "Illustrative data from a Markdown code block"},
  "xAxis": {"categories": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]},
  "yAxis": {"min": 0, "title": {"text": "Requests"}},
  "series": [
    {"name": "Read", "data": [120, 160, 130, 190, 210]},
    {"name": "Write", "data": [50, 70, 55, 80, 100]}
  ]
}
```

After rendering, the original configuration remains available under
**Chart configuration**. Without JavaScript, or if the library cannot load,
the original JSON remains visible. Invalid JSON produces a message next to
the unchanged source.

This example accepts JSON data, not JavaScript callbacks or expressions.
A normal `json` fence stays displayed code; the distinct `highcharts` label
explicitly selects chart processing. See also the
[syntax-highlighting example](highlighting.adp).
````

### Browser rendering

![Column chart rendered from the Highcharts JSON code block](images/highcharts.jpg)

### Complete ADP page: highcharts.adp

```html
<%
# SPDX-License-Identifier: MPL-2.0
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.

set body [ns_markdown_parse -file highcharts.md -metadata metadata]
set languages [dict get $metadata languages]
%><!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>nsmarkdown: Highcharts from JSON</title>
  <link rel="stylesheet" href="code-examples.css">
  <%
  if {"highcharts" in $languages} {
      ns_adp_append {
        <script defer src="https://cdn.jsdelivr.net/npm/highcharts/highcharts.js"></script>
        <script defer src="https://cdn.jsdelivr.net/npm/highcharts/modules/accessibility.js"></script>
      }
  }
  %>
  <script defer src="code-processors.js"></script>
</head>
<body>
  <nav><a href="highlighting.adp">Syntax highlighting</a> | <a href="highcharts.adp">Highcharts</a> | <a href="metadata.adp">Metadata</a></nav>
  <main class="ns-markdown"><% ns_adp_append $body %></main>
</body>
</html>
```

## Complete browser initializer: code-processors.js

Both pages load this deferred script after the selected library scripts. It
processes only the explicitly supported language labels. Chart configuration
is JSON data; it is not evaluated as JavaScript. If chart processing fails,
the original source remains visible with an error message.

```javascript
/* SPDX-License-Identifier: MPL-2.0
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/.
 */
"use strict";

// This deferred script runs after the DOM and the selected libraries are ready.
// Only these application-approved languages get a processor.
const highlightLanguages = new Set(["tcl", "sql", "json"]);
for (const code of document.querySelectorAll("main.ns-markdown pre > code")) {
    const languageClass = Array.from(code.classList).find(name => name.startsWith("language-"));
    const language = languageClass ? languageClass.slice("language-".length) : "";
    if (highlightLanguages.has(language) && window.hljs && window.hljs.getLanguage(language)) {
        window.hljs.highlightElement(code);
    } else if (language === "highcharts") {
        const pre = code.parentElement;
        let figure;
        try {
            if (!window.Highcharts) {
                throw new Error("the Highcharts library could not be loaded");
            }
            // textContent restores the JSON from its HTML-escaped representation.
            // No eval, Function constructor, or Markdown-supplied script URL.
            const options = JSON.parse(code.textContent);
            if (!options || typeof options !== "object" || Array.isArray(options)) {
                throw new Error("the chart configuration must be a JSON object");
            }
            figure = document.createElement("figure");
            figure.className = "markdown-chart";
            const container = document.createElement("div");
            figure.append(container);
            pre.before(figure);
            window.Highcharts.chart(container, options);

            const details = document.createElement("details");
            const summary = document.createElement("summary");
            summary.textContent = "Chart configuration";
            details.append(summary);
            pre.replaceWith(details);
            details.append(pre);
        } catch (error) {
            if (figure) figure.remove();
            const message = document.createElement("p");
            message.className = "code-processing-error";
            message.setAttribute("role", "alert");
            message.textContent = `Chart could not be displayed: ${error.message}`;
            pre.before(message);
        }
    }
}
```

## Complete stylesheet: code-examples.css

```css
/* SPDX-License-Identifier: MPL-2.0
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at https://mozilla.org/MPL/2.0/.
 */
:root { color-scheme: light dark; }
body {
    max-width: 64rem;
    margin: 0 auto;
    padding: 1.5rem;
    font: 1rem/1.6 system-ui, sans-serif;
    color: CanvasText;
    background: Canvas;
}
nav { margin-bottom: 2rem; }
pre { overflow-x: auto; padding: 1rem; border: 1px solid GrayText; border-radius: .25rem; }
code { font-family: ui-monospace, monospace; }
.markdown-chart { margin: 1.5rem 0; }
.markdown-chart > div { min-height: 24rem; }
summary { cursor: pointer; }
.code-processing-error { padding: .5rem; border-inline-start: .25rem solid #b33; }
```

## Files and running the examples

Keep these files together in an ADP-enabled page directory:

| Example | ADP page | Markdown input |
| --- | --- | --- |
| Syntax highlighting | [highlighting.adp](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/highlighting.adp) | [highlighting.md](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/highlighting.md) |
| Chart | [highcharts.adp](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/highcharts.adp) | [highcharts.md](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/highcharts.md) |

Both pages also use [code-processors.js](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/code-processors.js) and
[code-examples.css](https://github.com/naviserver-project/nsmarkdown/blob/main/examples/code-examples.css). Open the ADP pages through
your server's own URL. No particular hostname, port or server installation is
assumed by these links: the links above show the source files in this repository.

The required Tcl code at the beginning of each page is:

```tcl
set body [ns_markdown_parse -file report.md -metadata metadata]
set languages [dict get $metadata languages]
```

This obtains the HTML and metadata before the head. After emitting the chosen
scripts and stylesheets, the page appends the stored HTML body. See the
[README](../README.md#browser-processing-examples) for third-party library
information and licensing links. Internet access is needed for the referenced
CDN assets; they can also be hosted locally by adjusting the explicit URLs.

## Refreshing this page

The code blocks above reproduce the complete files in `examples/`. Keep these
blocks synchronized when an example changes. Refresh the screenshots under
`doc/images/` after changing the visible output, waiting for the deferred
libraries and chart animation to finish before capturing them.
