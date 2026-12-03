# Code processing: source and rendered output

These examples show the Markdown source and screenshots of its browser-rendered
output. This page and its images can be viewed directly on GitHub. The linked
ADP pages are the runnable examples; screenshots capture their highlighting
and chart output without requiring GitHub to execute JavaScript.

## Syntax highlighting

The `tcl` and `sql` fence labels are reported in metadata. The page selects
highlight.js and the required grammar from an application-owned asset list.

### Markdown source

````markdown
```tcl
set html [ns_markdown -metadata metadata {Hello **NaviServer**}]
foreach language [dict get $metadata languages] {
    puts "Required processor: $language"
}
```

## SQL

```sql
SELECT package_key, count(*) AS instances
FROM apm_packages
GROUP BY package_key
ORDER BY instances DESC;
```
````

### Browser rendering

![Tcl and SQL blocks highlighted by highlight.js](images/highlighting.jpg)

The full example also contains a `json` block, displayed as highlighted code.
See [Markdown source](../examples/highlighting.md),
[ADP page](../examples/highlighting.adp), and the
[browser initializer](../examples/code-processors.js).

## Highcharts from JSON

A distinct `highcharts` fence requests chart processing. The browser reads the
code block's text with `JSON.parse` and passes the resulting options to
Highcharts. The original source remains available under **Chart configuration**.

### Markdown source

````markdown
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
````

### Browser rendering

![Column chart rendered from the Highcharts JSON code block](images/highcharts.jpg)

See the complete [Markdown source](../examples/highcharts.md) and
[ADP page](../examples/highcharts.adp). A normal `json` fence remains displayed
code; Markdown-supplied JavaScript is not evaluated.

## Selecting assets before the page head

Both ADP pages render the file first, obtaining its HTML and metadata together:

```tcl
set body [ns_markdown_parse -file report.md -metadata metadata]
set languages [dict get $metadata languages]
```

The page uses `languages` to choose approved scripts and stylesheets in its
head, then appends the previously rendered body. See the
[README](../README.md#browser-processing-examples) for local run instructions
and third-party library information.

## Refreshing the previews

Run the ADP examples, wait for their deferred libraries and chart animation to
finish, and replace the screenshots in `doc/images/` when source or rendering
changes. Keep the corresponding Markdown source and screenshots in sync.
