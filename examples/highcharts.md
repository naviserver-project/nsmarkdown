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
