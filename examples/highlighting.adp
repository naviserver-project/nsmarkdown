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
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.12.0/styles/github.min.css">
        <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.12.0/styles/github-dark.min.css" media="(prefers-color-scheme: dark)">
        <script defer src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.12.0/highlight.min.js"></script>
      }
      if {"tcl" in $languages} {
          ns_adp_append {<script defer src="https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.12.0/languages/tcl.min.js"></script>}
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
