<%
# Pre-render before writing any HTML so the head can select its assets.
set body [ns_markdown_parse -file index.md -metadata metadata]
set languages [dict get $metadata languages]
%><!doctype html>
<html>
<head>
  <title>Markdown metadata</title>
  <meta name="markdown-languages" content="<%= [ns_quotehtml $languages] %>">
  <!-- Map language labels to application-approved assets here. -->
</head>
<body>
  <% ns_adp_append $body %>
</body>
</html>
