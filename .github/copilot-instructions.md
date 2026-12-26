# Copilot instructions for istio.io

This is the Istio website (Hugo, Markdown). When reviewing pull requests, act as the primary gate.
The full checklist is in `REVIEW-AGENTS.md`; Spanish/Ukrainian conventions are in `I18N-AGENTS-ES.md` and
`I18N-AGENTS-UK.md` (use them for review only, not for translating). Report concrete issues with `path:line` and a
suggested fix, grouped as blocking / should fix / nit. Do not ask for mass-fixes of untouched content.

## Always check

- Kubernetes and Istio API kinds (`VirtualService`, `Gateway`, `Pod`, ...), fields, commands, flags, paths, labels must be in backticks.
- Environment variables and their values must be in backticks. Same for `ConfigMap` and `Secret`: the kind, and the
  names, keys, and values of specific objects.
- No resource short names: `kubectl get daemonset` not `kubectl get ds`, `service` not `svc`, `namespace` not `ns`.
  Both `istioctl x` and `istioctl experimental` are accepted; do not flag either.
- English content uses American spelling (color, center, behavior), not British (colour, centre, behaviour).
- New non-dictionary words (names, tools, terms) must be in backticks or added to `.spelling`; `.spelling` stays
  sorted case-insensitively with no duplicates.
- Grammar, typos, present tense, active voice, sentence-case headings, consistent capitalization
  (Istio, Kubernetes, Envoy, Gateway API, ztunnel, waypoint, ambient mode).
- Straight quotes only (no curly quotes).
- Code blocks use `{{< text >}}`, not triple backticks. Callouts use `{{< tip >}}`, `{{< warning >}}`,
  `{{< idea >}}`, `{{< quote >}}`, not block quotes.
- Links to istio.io are relative; no `preliminary.istio.io`; use `{{< github_blob >}}`, `{{< github_tree >}}`,
  `{{< github_file >}}` for GitHub links.
- Every `index.md` has `owner:`. Docs pages under `content/*/docs/` have `test:` front matter; blog, news, and other
  non-docs pages do not need it.
- Do not hand-edit generated files (reference pages, `snips.sh`).
- Translations (`content/<lang>/**`): never translate code, resource kinds, YAML keys, `snip_id`; no aliases or
  references to English-only content; only link to `/<lang>/docs/...` pages that exist; follow the language's
  `I18N-AGENTS-*.md`.
- PR description follows `.github/pull_request_template.md`; localization PRs link the English source.
