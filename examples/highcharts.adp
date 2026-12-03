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
        <script defer src="https://cdn.jsdelivr.net/npm/highcharts@13.1.1/highcharts.js"></script>
        <script defer src="https://cdn.jsdelivr.net/npm/highcharts@13.1.1/modules/accessibility.js"></script>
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
