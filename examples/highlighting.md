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
