# Branch rules

`main.json` is a GitHub ruleset for the default branch. GitHub does not apply it by itself.
Import it under **Settings > Rules > Rulesets > New ruleset > Import a ruleset**.
On a free GitHub plan, rulesets only work in public repositories.

It allows changes to `main` only through a pull request, merged by squash, with the checks
`check` and `private data and commit format` passing. `main` cannot be force pushed or deleted.
