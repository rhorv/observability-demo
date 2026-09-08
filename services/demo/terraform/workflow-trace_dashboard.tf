locals {
  all_parents  = { for name, links in var.workflows : name => [for l in links : l.parent] }
  all_children = { for name, links in var.workflows : name => [for l in links : l.child] }

  loki_json_label       = replace(var.correlation_id_path, ".", "_")
  logql_trace_expr      = "{job=\"cloudevents-monitor\"} | json | ${local.loki_json_label}=\"$correlation_id\""
  logql_aggregate_expr  = "sum by (event_type) (count_over_time({job=\"cloudevents-monitor\"} | json | __error__=\"\" [$__interval]))"

# -------------------------------------------------------------------------
  # PANEL 1 LAYOUT COMPILER: Single Trace Pipeline with Animated Active Paths
  # -------------------------------------------------------------------------
  compiled_trace_workflows = {
    for name, links in var.workflows : name => "<pre class=\"mermaid\">\ngraph LR\n${join("\n", concat(
      # Step A: Unique Node Definitions
      distinct(flatten([
        for l in links : [
          "    ${replace(lower(l.parent), " ", "_")}(\"${l.parent}\")",
          "    ${replace(lower(l.child), " ", "_")}(\"${l.child}\")"
        ]
      ])),

# Step B: Graph Connectivity Layout (Clean arrows, NO text)
      [for l in links : "    ${replace(lower(l.parent), " ", "_")} --> ${replace(lower(l.child), " ", "_")}"],

      # Step C: Profile Class Styling Definitions
      [
        "    classDef active_start fill:#1d3557,stroke:#457b9d,stroke-width:2px,color:#f1faee,font-weight:bold,rx:6px,ry:6px;",
        "    classDef active_mid fill:#2c3e50,stroke:#34495e,stroke-width:2px,color:#ffffff,font-weight:bold,rx:6px,ry:6px;",
        "    classDef active_end fill:#d05a3f,stroke:#e67e22,stroke-width:2px,color:#ffffff,font-weight:bold,rx:6px,ry:6px;",
        "    classDef ghost fill:#22252b,stroke:#3a3f47,stroke-width:1px,color:#555b65,font-weight:normal,rx:6px,ry:6px;"
      ],

      # Step D: Dynamic Handlebars Conditionals compiled per node & edge connection
      distinct(flatten([
        for idx, l in links : [
          # Style Parent Node
          "    {{#if (hasLogEvent \"${lookup(var.node_definitions, l.parent, "")}\")}}\n        class ${replace(lower(l.parent), " ", "_")} ${contains(local.all_children[name], l.parent) ? "active_mid" : "active_start"};\n    {{else}}\n        class ${replace(lower(l.parent), " ", "_")} ghost;\n    {{/if}}",

          # Style Child Node
          "    {{#if (hasLogEvent \"${lookup(var.node_definitions, l.child, "")}\")}}\n        class ${replace(lower(l.child), " ", "_")} ${contains(local.all_parents[name], l.child) ? "active_mid" : "active_end"};\n    {{else}}\n        class ${replace(lower(l.child), " ", "_")} ghost;\n    {{/if}}",

          # Style and Animate the Arrow using its structural sequence index
          "    {{#if (hasActiveFlow \"${lookup(var.node_definitions, l.parent, "")}\" \"${lookup(var.node_definitions, l.child, "")}\")}}\n        linkStyle ${idx} stroke:#457b9d,stroke-width:3px,stroke-dasharray: 5,animation: flow 0.5s linear infinite;\n    {{else}}\n        linkStyle ${idx} stroke:#3a3f47,stroke-width:1px;\n    {{/if}}"
        ]
      ]))
    ))}\n</pre>"
  }
  # -------------------------------------------------------------------------
  # PANEL 2 LAYOUT COMPILER: Aggregated Metric Volumes (Static Colors + Counts)
  # -------------------------------------------------------------------------
  compiled_metric_workflows = {
    for name, links in var.workflows : name => "<pre class=\"mermaid\">\ngraph LR\n${join("\n", concat(
      # Step A: Unique Node Definitions with embedded Handlebars dynamic volume metrics
      distinct(flatten([
        for l in links : [
          "    ${replace(lower(l.parent), " ", "_")}(\"${l.parent} [ {{#with (getMetricCount \"${lookup(var.node_definitions, l.parent, "")}\")}}{{this}}{{else}}0{{/with}} ]\")",
          "    ${replace(lower(l.child), " ", "_")}(\"${l.child} [ {{#with (getMetricCount \"${lookup(var.node_definitions, l.child, "")}\")}}{{this}}{{else}}0{{/with}} ]\")"
        ]
      ])),
      # Step B: Graph Connectivity Layout
      [for l in links : "    ${replace(lower(l.parent), " ", "_")} --> ${replace(lower(l.child), " ", "_")}"],
      # Step C: Profile Class Styling Definitions
      [
        "    classDef active_start fill:#1d3557,stroke:#457b9d,stroke-width:2px,color:#f1faee,font-weight:bold,rx:6px,ry:6px;",
        "    classDef active_mid fill:#2c3e50,stroke:#34495e,stroke-width:2px,color:#ffffff,font-weight:bold,rx:6px,ry:6px;",
        "    classDef active_end fill:#d05a3f,stroke:#e67e22,stroke-width:2px,color:#ffffff,font-weight:bold,rx:6px,ry:6px;"
      ],
      # Step D: Permanent, stable bright styling definitions across all active pipeline elements
      distinct(flatten([
        for l in links : [
          "    class ${replace(lower(l.parent), " ", "_")} ${contains(local.all_children[name], l.parent) ? "active_mid" : "active_start"};",
          "    class ${replace(lower(l.child), " ", "_")} ${contains(local.all_parents[name], l.child) ? "active_mid" : "active_end"};"
        ]
      ]))
    ))}\n</pre>"
  }

# -------------------------------------------------------------------------
  # PANEL 1 JAVASCRIPT: Dynamic Tracing + Animated Arrow Flow Keyframes
  # -------------------------------------------------------------------------
  javascript_before_trace = <<EOT
// Inject the continuous CSS animation keyframe into the head so the browser knows how to slide the dashes
if (!document.getElementById('mermaid-flow-keyframes')) {
  const style = document.createElement('style');
  style.id = 'mermaid-flow-keyframes';
  style.textContent = `
    @keyframes flow {
      to {
        stroke-dashoffset: -10;
      }
    }
  `;
  document.head.appendChild(style);
}

import("https://esm.sh/mermaid@10.9.1").then(({ default: mermaid }) => {
  mermaid.initialize({ startOnLoad: true, securityLevel: 'loose' });
  mermaid.run({ querySelector: ".mermaid", suppressErrors: false });
});

// Helper 1: Base event checker
context.handlebars.registerHelper('hasLogEvent', function (eventName) {
  try {
    const values = context.panelData.series[0].fields.find(f => f.name === 'Line').values;
    const combinedLogs = values.join(" ").toLowerCase();
    return combinedLogs.includes(eventName.toLowerCase());
  } catch (e) {
    return false;
  }
});

// Helper 2: New active connection engine checker (Ensures both sides touched a transaction)
context.handlebars.registerHelper('hasActiveFlow', function (parentEvent, childEvent) {
  try {
    const values = context.panelData.series[0].fields.find(f => f.name === 'Line').values;
    const combinedLogs = values.join(" ").toLowerCase();
    return combinedLogs.includes(parentEvent.toLowerCase()) && combinedLogs.includes(childEvent.toLowerCase());
  } catch (e) {
    return false;
  }
});
EOT

# -------------------------------------------------------------------------
  # PANEL 2 JAVASCRIPT: Robust Label Inspector Engine
  # -------------------------------------------------------------------------
  javascript_before_metrics = <<EOT
import("https://esm.sh/mermaid@10.9.1").then(({ default: mermaid }) => {
  mermaid.initialize({ startOnLoad: true, securityLevel: 'loose' });
  mermaid.run({ querySelector: ".mermaid", suppressErrors: false });
});

context.handlebars.registerHelper('getMetricCount', function (eventName) {
  try {
    const seriesList = context.panelData?.series;
    if (!seriesList || seriesList.length === 0) return 0;

    for (let i = 0; i < seriesList.length; i++) {
      const frame = seriesList[i];

      // 1. Check all standard locations for labels (meta object)
      let labels = frame.meta?.custom?.labels || {};

      // 2. If meta is empty, look inside the individual fields where matrix data often links them
      if (!labels.event_type && frame.fields) {
        const numericField = frame.fields.find(f => f.type === 'number' || f.name === 'Value');
        if (numericField && numericField.labels) {
          labels = numericField.labels;
        }
      }

      // Extract the event name
      const matchedEvent = labels.event_type || labels.labels?.event_type || "";

      // 3. Match and extract value
      if (matchedEvent.toLowerCase() === eventName.toLowerCase()) {
        const valueField = frame.fields.find(f => f.type === 'number' || f.name === 'Value');
        if (valueField && valueField.values && valueField.values.length > 0) {
          const lastValue = valueField.values[valueField.values.length - 1];
          return lastValue !== undefined && lastValue !== null ? lastValue : 0;
        }
      }
    }
    return 0;
  } catch (e) {
    return 0;
  }
});
EOT
}

# =========================================================================
# 3. GRAFANA DASHBOARD DEPLOYMENT
# =========================================================================
resource "grafana_dashboard" "coordinate_free_workflow" {
  folder = grafana_folder.service_folder.uid
  config_json = jsonencode({
    id            = null
    uid           = "split-topology-pipelines"
    title         = "Media Processing Pipeline Metrics"
    style         = "dark"
    timezone      = "browser"
    editable      = true
    schemaVersion = 39

    templating = {
      list = [
        {
          type        = "textbox"
          name        = "correlation_id"
          label       = "Correlation ID Filter"
          current     = { value = "" }
          hide        = 0
          skipUrlSync = false
        }
      ]
    }

panels = flatten([
      for idx, name in keys(var.workflows) : [
        # 1. Trace Panel (Top)
        {
          type  = "marcusolsson-dynamictext-panel"
          title = "${name} - Single Trace Path"
          id    = (idx * 2) + 1
          gridPos = { h = 10, w = 24, x = 0, y = idx * 20 }

          targets = [
            {
              refId        = "A"
              datasource   = { type = "loki", uid = "loki-logs" }
              expr         = local.logql_trace_expr
              queryType    = "range"
            }
          ]

          options = {
            mode           = "html"
            renderMode     = "allRows"
            wrap           = true
            editors        = ["helpers"]
            content        = local.compiled_trace_workflows[name]
            defaultContent = ""
            emptyContent   = "<div style=\"padding: 20px; font-weight: bold; color: #a1a8b3; text-align: center;\">No results found</div>"

            beforeRender   = local.javascript_before_trace
            helpers        = local.javascript_before_trace
            defaultContent = "No results found"
            emptyContent   = "No results found"
            externalStyles = []
            editor         = { language = "markdown", format = "auto" }
          }
        },

# 2. Metric Panel (Placed Directly Below)
        {
          type  = "marcusolsson-dynamictext-panel"
          title = "${name} - Global Event Counters (Time Window)"
          id    = (idx * 2) + 2
          gridPos = { h = 10, w = 24, x = 0, y = (idx * 20) + 10 }

          targets = [
            {
              refId        = "A"
              datasource   = { type = "loki", uid = "loki-logs" }
              expr         = local.logql_aggregate_expr
              queryType    = "range"
            }
          ]

          options = {
            mode           = "html"
            renderMode     = "data"   # <-- THE FIX: Consolidated view eliminates the phantom dropdown
            wrap           = true
            editors        = ["helpers"]
            content        = local.compiled_metric_workflows[name]
            defaultContent = local.compiled_metric_workflows[name]
            emptyContent   = local.compiled_metric_workflows[name]

            beforeRender   = local.javascript_before_metrics
            helpers        = local.javascript_before_metrics
            afterRender    = ""
            styles         = ""
            externalStyles = []
            editor = {
              language = "markdown"
              format   = "auto"
            }
          }
        }
      ]
    ])
  })
}