<%# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.
lassign [lrange [ns_adp_argv] end-2 end] title content stylesheet
%>
<!doctype html>
<html lang="en"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><%= [ns_quotehtml $title] %> - NaviServer</title>
<link rel="stylesheet" href="<%= [ns_quotehtml $stylesheet] %>" type="text/css">
</head><body>
<header class="man-header">
  <div class="header-main"><div class="header-left">
    <a href="/"><strong>NaviServer</strong></a>
    <span class="tagline">Programmable Web Server</span>
  </div></div>
  <div class="man-info"><h1 class="man-title"><%= [ns_quotehtml $title] %></h1>
    <p class="man-details">NaviServer documentation</p></div>
</header>
<nav><a href="/">Start page</a> | <a href="/doc/toc.html">Documentation</a></nav>
<main class="doctools ns-markdown"><% ns_adp_append $content %></main>
</body></html>
