Read by the `verify-site` skill. Format and fields: that skill's SKILL.md.

```json
{
  "start": "{{START}}",
  "port": {{PORT}},
  "ready": "/",
  "allowHosts": [],
  "pages": [
    { "name": "home", "path": "/", "steps": [{ "expect": { "selector": "{{HOME_SELECTOR}}", "text": "{{HOME_TEXT}}" } }] }
  ]
}
```
