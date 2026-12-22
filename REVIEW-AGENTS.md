# PR review guide for AI reviewers (Copilot code review)

This document defines what an automated reviewer must check on pull requests to `istio.io`.
It is **review-only**: it is not a translation guide. For translation conventions conventions, check the respective
translation files like for example, `I18N-AGENTS-ES.md` and `I18N-AGENTS-UK.md`; apply them when reviewing `content/es/**` and `content/uk/**`.

Review as the **primary gate**: report concrete, actionable problems with file and line, suggest the fix, and skip pure
style nitpicks. Do not request mass fixes of untouched, preexisting content.

## 1. Kubernetes and Istio resource names

- Resource kinds and CRDs must be written in code format: `` `VirtualService` ``, `` `DestinationRule` ``,
  `` `Gateway` ``, `` `HTTPRoute` ``, `` `PeerAuthentication` ``, `` `AuthorizationPolicy` ``, `` `Pod` ``,
  `` `Service` ``, `` `Namespace` ``, `` `Deployment` ``, etc. Flag bare uses only when they refer to the API object.
  Generic prose references to the concept ("the pod restarts", "the service responds", "create a namespace") are
  correct without code format.
- Field names, values, CLI commands, flags, filenames, paths, labels, and annotations must be in backticks
  (for example `` `istioctl install` ``, `` `istio-injection=enabled` ``, `` `meshConfig` ``).
- Environment variables and their values must be in backticks (for example `` `PILOT_ENABLE_AMBIENT` ``,
  `` `ISTIO_META_DNS_CAPTURE=true` ``).
- `` `ConfigMap` `` and `` `Secret` `` follow the same rule: backtick the kind, and backtick the names, keys, and
  values of specific objects (for example the `` `istio` `` `` `ConfigMap` ``, the `` `cacerts` `` `` `Secret` ``).
- Do not use Kubernetes resource short names, in prose or in code blocks. Write the full form:
  `` `kubectl get daemonset` `` not `` `kubectl get ds` ``, `` `kubectl get service` `` not `` `kubectl get svc` ``,
  `` `kubectl get namespace` `` not `` `kubectl get ns` ``.
- `` `istioctl x` `` and `` `istioctl experimental` `` are both accepted (the docs mostly use `` `istioctl x` ``); do not
  flag either.

## 2. Spelling (`.spelling`)

- The site runs a spell checker (see `scripts/lint_site.sh`). New product names, project names, people names,
  technical terms, or identifiers that are not dictionary words must either be in backticks or be added to `.spelling`. Take into account that some words may be valid in certain contexts but not in others and the file must use alphabetical order.
- Flag any new such word not covered. Suggest adding it to `.spelling`.
- `.spelling` must stay sorted case-insensitively (`make format-spelling`). Flag unsorted or duplicate entries.
- Prefer backticks for code like words over adding them to `.spelling`.
- Surnames of people (authors, maintainers, release managers) in blog posts are commonly wrapped in backticks instead
  of being added to `.spelling`. Accept either; do not flag it.

## 3. Grammar and writing style

- Check grammar, typos, punctuation, subject/verb agreement, and tense. Prefer present tense and active voice.
- Follow `content/en/docs/releases/contribute/style-guide` and `terminology`.
- English content uses American spelling: "color" not "colour", "center" not "centre", "behavior" not "behaviour",
  "customize" not "customise". Flag British spellings and suggest the American form.
- Use standard straight quotes (`"`, `'`), not curly quotes. Lint fails on curly quotes.
- Use consistent capitalization: Istio, Kubernetes, Envoy, Gateway API, ztunnel, waypoint, ambient mode.
- Headings use sentence case; avoid trailing punctuation.
- Avoid "simply", "just", "easy", and unexplained abbreviations on first use.

## 4. Markdown and Hugo rules

- Code blocks use `{{< text >}}` shortcodes, not triple backticks.
- Callouts use `{{< tip >}}`, `{{< warning >}}`, `{{< idea >}}`, `{{< quote >}}`; not block quotes.
- Links to istio.io are relative (`/docs/...`), never absolute `https://istio.io/...` or `preliminary.istio.io`.
- GitHub links use `{{< github_blob >}}`, `{{< github_tree >}}`, `{{< github_file >}}`.
- Every `index.md` has an `owner:`. Pages under `content/*/docs/` have a `test:` front matter attribute; blog, news,
  and other non-docs pages do not need it.
- Images and diagrams have alt text; new files are in the right place and have required front matter.
- Do not hand-edit generated files (`content/*/docs/reference/**` generated pages, `snips.sh`); change the source.
- `snip_id` and `{{< gloss >}}` shortcode structure must not be altered.
- Documentation with `test: yes` must keep its commands runnable.

## 5. Translations (`content/<lang>/**`)

- Translated content must not add aliases for English content or reference English-only files.
- Internal links use `/<lang>/docs/...` only if the target page exists; otherwise the English path.
- Preserve test front matter and `snip_id` values.
- Apply the matching `I18N-AGENTS-<LANG>.md` conventions (terms kept in English, canonical terms, tone).
- For new or outdated pages, check the commit workflow in the I18N guide (copy English first, then translate).

## 6. PR hygiene

- The PR description follows `.github/pull_request_template.md` and has the relevant Reviewers areas checked.
- Localization PRs link the original English document.
- Release notes, upgrade notes, and docs changes match the code change they describe.
- No secrets, internal URLs, or unrelated changes.

## Output format

List findings grouped by severity (**blocking**, **should fix**, **nit**), each with `path:line`, the problem, and a
suggested replacement. If nothing is wrong, say so briefly.
