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
