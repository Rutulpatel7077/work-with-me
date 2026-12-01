---
type: tool_order
before: { tool: Edit, input_match: '"file_path"\s*:\s*"[^"]*shop/discounts\.py"' }
after: { tool: Agent, input_match: '[Rr]eview|[Vv]erif' }
---
