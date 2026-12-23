# Verify

How to prove a change in this repo. Read by agents before they say "done", and by `/setup-repo` for its dry run.

## Checks

Run these, in this order. They are the commands CI runs (`.github/workflows/ci.yml`).

```sh
shellcheck test.sh template/scripts/*.sh template/plugins/devhome/hooks/*.sh
sh test.sh
```

## Site

No website.
