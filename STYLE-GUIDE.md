# istio.io documentation style guide

This guide is for anyone who writes or reviews English content in this repository, including
automated agents. It covers `content/en/docs/**` first and `content/en/blog/**` second.

It is based on two sources:

- The published contributor guides under [`content/en/docs/releases/contribute/`](content/en/docs/releases/contribute/),
  rendered at <https://istio.io/latest/docs/releases/contribute/>.
- A survey of what the existing docs do in practice (about 340 docs pages and 30 recent blog posts).

The published [style guide page](content/en/docs/releases/contribute/style-guide/index.md) still
exists. The plan is to turn it into a short page that points to this file. Until that happens, if
you change a rule in one of the two files, change it in the other one too.

Where the published guides and the existing pages disagree, or where neither says anything, this
guide makes a decision and marks it **Settled here**. For anything not covered, follow the
[Google developer documentation style guide](https://developers.google.com/style).

If an existing page breaks these rules, do not mass-fix it in an unrelated PR. Apply the rules to
the text you add or change, and fix nearby problems when it is cheap to do so.

For translated content, see the locale-specific files such as [`I18N-AGENTS-ES.md`](I18N-AGENTS-ES.md).

## Contents

- [Voice and tone](#voice-and-tone)
- [Word choice](#word-choice)
- [Terminology and product names](#terminology-and-product-names)
- [Titles and headings](#titles-and-headings)
- [Page structure](#page-structure)
- [Front matter](#front-matter)
- [Inline formatting](#inline-formatting)
- [Lists and tables](#lists-and-tables)
- [Links](#links)
- [Code blocks](#code-blocks)
- [Commands and sample conventions](#commands-and-sample-conventions)
- [Shortcodes](#shortcodes)
- [Images and diagrams](#images-and-diagrams)
- [Tested documents](#tested-documents)
- [Blog posts](#blog-posts)
- [Release notes](#release-notes)
- [What the linter enforces](#what-the-linter-enforces)
- [Pre-submit checklist](#pre-submit-checklist)

## Voice and tone

Write so a reader who knows Kubernetes, but not Istio, can follow along. Many readers speak English
as a second language.

- Address the reader as "you". Avoid "we", "our", and "let's" in docs pages. "We" makes it
  unclear whether the reader is included.

  | Do | Don't |
  |----|-------|
  | You can create a `Deployment` by ... | We'll create a `Deployment` by ... |
  | Istio provides a feature for ... | We provide a feature for ... |

- Use present tense. Use future tense only when the meaning requires it.

  | Do | Don't |
  |----|-------|
  | This command starts a proxy. | This command will start a proxy. |
  | The request is denied. | The request will be denied. |

- Use active voice. Say who or what does the action.

  | Do | Don't |
  |----|-------|
  | The YAML file specifies the replica count. | The replica count is specified in the YAML file. |
  | The proxies get their configuration from istiod. | The configuration is pushed to the proxies. |

- Use the imperative for steps. "Deploy the sample application", not "Now you should deploy the
  sample application".
- Be direct. Drop "please", "simply", "just", "easy", and "easily". What is easy for you may not
  be easy for the reader.
- Avoid jargon and idioms. "Internally", not "under the hood". "Initially", not "out of the box".
- Avoid statements that go out of date. Do not write "currently", "new", "soon", or "recently".
  Name the version instead ("In Istio 1.24 and later, ...").
- Do not promise future work. If a page describes an unfinished feature, use a status
  boilerplate such as `{{< boilerplate alpha >}}` or `{{< boilerplate work-in-progress >}}`.

## Word choice

| Use | Instead of |
|-----|------------|
| for example | e.g. |
| that is | i.e. |
| and so on (or list the items) | etc. |
| through, by using, with | via (in prose) |
| to | in order to |
| make sure | ensure (either is fine; be consistent within a page) |
| can | may (when you mean ability, not permission) |

- Contractions are fine in docs and blogs ("don't", "isn't"). Avoid them in warnings, where
  "do not" is clearer.
- Cut "Note that". It rarely adds anything. If the point must stand out, use a `{{< tip >}}`.
- Use US English spelling ("behavior", "customize", "color"). The spell checker runs with `--en-us`.
- For punctuation:
  - Use the serial comma ("Istio, Envoy, and Kubernetes").
  - Use straight quotes and apostrophes (`"` and `'`), never curly ones. The linter rejects `“`.
  - Prefer commas, colons, or parentheses over em dashes. Long dashes make sentences harder to parse
    and translate.

## Terminology and product names

The published [terminology guide](content/en/docs/releases/contribute/terminology/index.md) and the
[glossary](content/en/docs/reference/glossary/) are the reference. This section adds the names that
the docs most often get wrong.

| Use | Don't use | Notes |
|-----|-----------|-------|
| Istio | istio | Except in code, paths, and namespaces such as `istio-system`. |
| istiod | Istiod (mid-sentence) | **Settled here.** Lowercase. Rephrase so the sentence does not start with it. If you cannot, "Istiod" is fine at the start of a sentence. Always `istiod` in code. |
| ztunnel | Ztunnel (mid-sentence) | Same rule as istiod. |
| Envoy | envoy | Capitalize in prose. Use `envoy` only in code. |
| xDS | XDS, Xds | **Settled here.** Envoy's name for its discovery service APIs. The lowercase "x" stands for any of them (LDS, CDS, RDS, EDS, and so on). Matches the Envoy docs. |
| Kubernetes | kubernetes, k8s, K8s | |
| Gateway API | gateway API, Gateway Api | The Kubernetes Gateway API project. |
| ambient mode, sidecar mode | Ambient mode, Ambient Mode, Sidecar mode | Lowercase unless at the start of a sentence. |
| waypoint, waypoint proxy | Waypoint | Lowercase unless at the start of a sentence. |
| sidecar | Sidecar, SideCar, side-car | |
| ingress gateway, egress gateway | Ingress Gateway | Lowercase in prose. |
| control plane, data plane | controlplane, dataplane, Control Plane, Data Plane | **Settled here.** Each is two words, lowercase. |
| service mesh | Service Mesh | |
| mutual TLS, mTLS | mtls, MTLS | |
| multicluster | multi-cluster | |
| Helm | helm | Use `helm` only for the command. |
| `istioctl` | Istioctl | Always lowercase and in backticks when it names the tool. |
| Bookinfo | bookinfo, BookInfo | Use `bookinfo` only in code or paths. |
| workload | service | When you mean the thing that runs. See the terminology guide. |
| configuration, certificate | config, cert | |
| addon | add-on | |

When you mean a specific Istio or Kubernetes API kind, write the kind exactly
as it appears in YAML, in backticks: `VirtualService`, `DestinationRule`, `AuthorizationPolicy`,
`ServiceEntry`, `PeerAuthentication`, `HTTPRoute`. When you talk about the general idea, plain
lowercase is fine: "an authorization policy that denies the request". Never title-case the spaced
form ("Destination Rule", "Service Entry").

For common English words that are also Kubernetes kinds (`Service`, `Gateway`, `Pod`,
`Deployment`), use backticks only when you mean the API object. Make it clear which `Gateway` you
mean: the Istio `Gateway` or the Kubernetes Gateway API `Gateway`.

## Titles and headings

- Page titles (`title:` in front matter) use title case. Capitalize every word except articles,
  conjunctions, and short prepositions: "Configure Trace Sampling", "Migrate from Sidecar to Ambient".
  This is the published rule, and most existing pages follow it.
- Headings in the body use sentence case. Capitalize only the first word, proper nouns, and acronyms.

  | Do | Don't |
  |----|-------|
  | Configure rate limits | Configure Rate Limits |
  | Using Envoy for ingress | Using envoy for ingress |
  | Apply weight-based routing | Apply Weight-Based Routing |

- Start body headings at H2 (`##`). The page title is the H1. The linter requires the first
  heading to be H2.
- Do not skip levels. H2, then H3, then H4. Go deeper than H4 only if you have no other choice.
- Start task headings with an imperative verb, such as "Install Istio" or "Configure the gateway".
- Do not end headings with `.`, `,`, `;`, `:`, or `!`. A question mark is allowed.
- Keep headings unique on a page. The linter flags duplicate headings.
- Add an explicit anchor (`## Install Istio {#install}`) when other pages link to the heading,
  or when the heading text is long or likely to change. Anchors are short, lowercase, and use hyphens.
- You can use backticks in headings for kinds and commands (``## Configure `PeerAuthentication` ``).
  Do not put links in headings.

## Page structure

Choose the content type before you write. The
[add content guide](content/en/docs/releases/contribute/add-content/index.md) lists all eight
types. These four are the ones you write most often:

- Concepts explain how something works. No step-by-step procedures. Link to the related tasks.
- Tasks show how to reach one goal with numbered steps. They must be tested.
- Examples show a complete scenario or integration. They must be tested.
- Setup and operations pages cover installation, upgrade, and running Istio in production.

A task page normally has this shape. Use these exact section names (**Settled here**):

1. A short introduction: one or two sentences about what the reader will do and why.
2. `## Before you begin`: prerequisites as a list. Not "Prerequisites" or "Requirements".
3. One H2 per major step, each named with an imperative verb.
4. `## Understanding what happened` (optional): a short explanation of the result.
5. `## Cleanup`: commands that remove everything the task created. Not "Clean up" or "Cleaning up".
6. `## Next steps` (optional): links to related tasks. Not "Next Steps" or "What's next".

Other rules:

- Put the most important information first.
- Explain why a step is needed when it is not obvious, but keep concept detail on concept pages and
  link to it.
- Reuse text with boilerplates instead of copying it between pages. Boilerplates live in
  `content/en/boilerplates/`.
- A docs page lives in its own folder as `index.md`. A section landing page is `_index.md`.

## Front matter

Every docs page starts with YAML front matter. Use this field order:

```yaml
---
title: Configure Trace Sampling
description: Shows how to configure the trace sampling rate for proxies.
weight: 30
keywords: [telemetry,tracing,sampling]
aliases:
    - /docs/tasks/observability/distributed-tracing/configure-sampling/
owner: istio/wg-policies-and-telemetry-maintainers
test: yes
---
```

| Field | Required | Rules |
|-------|----------|-------|
| `title` | Yes | Title case. Do not quote it unless it contains a colon. |
| `description` | Yes | One sentence that ends with a period. It appears in search results and link previews. |
| `weight` | Yes | Order within the section. Leave gaps (10, 20, 30) so pages can be inserted later. |
| `keywords` | Yes | Inline list: `[a,b,c]`. Used to build "See also" links. |
| `aliases` | When the page moved | Old paths, one per line, indented 4 spaces, ending in `/`. Add one every time you move or rename a page. |
| `owner` | Yes, on every `index.md` | The owning working group. The linter fails without it. |
| `test` | Yes, on every docs `.md` | The linter fails without it. |

### Valid `owner` values

- `istio/wg-networking-maintainers`
- `istio/wg-environments-maintainers` (plural; some pages have the typo
  `wg-environment-maintainers`)
- `istio/wg-policies-and-telemetry-maintainers`
- `istio/wg-security-maintainers`
- `istio/wg-user-experience-maintainers`
- `istio/wg-docs-maintainers`
- `istio/wg-docs-maintainers-english` (a few overview pages)

Translated pages under `content/es/` and `content/zh/` keep the `owner` of the English page they
come from. Do not set the locale maintainers team (such as `wg-docs-maintainers-spanish`) as the
`owner`. [`CODEOWNERS`](CODEOWNERS) already assigns translated content to those teams.

### Valid `test` values

| Value | Meaning |
|-------|---------|
| `yes` | The page has a `snips.sh` and at least one `*test.sh`. CI runs it. |
| `no` | The page has runnable steps but no test yet. Add `{{< boilerplate untested-document >}}` near the top. |
| `n/a` | The page has nothing to run (concepts, reference, FAQ). |
| `table-of-contents` | The page is a section index with no content of its own. |

### Optional fields

These optional fields are in common use: `linktitle` (a shorter title for navigation), `status` (`Alpha`,
`Beta`, `Experimental`, or `Stable`), `skip_seealso`, `force_inline_toc`, and the section-page
fields `simple_list`, `list_below`, and `skip_list`. See the
[front matter guide](content/en/docs/releases/contribute/front-matter/index.md) for the full list.

## Inline formatting

| Use | For | Example |
|-----|-----|---------|
| `` `backticks` `` | Commands, flags, file names, paths, field names, labels, annotations, values, namespaces, API kinds | Set the `meshConfig.accessLogFile` field. |
| `**bold**` | UI elements, and rare strong emphasis | Click **Save**. |
| `_italics_` | A new term at the point where you define it | A _waypoint_ is ... |

- Use `**` for bold and `_` for italics (**Settled here**). Do not use `__bold__` or `*italics*`
  in new text.
- Do not use capital letters, bold, or quotes for emphasis on code values. Write the value exactly as
  it appears in the code, in backticks: `IstioRoleBinding`, not "Istio Role Binding".
- Do not use bold or italics as a heading. Use a real heading. The linter flags emphasis used as a heading.
- Do not use a bold "**Congratulations!**" or similar at the end of a task. Say what the reader achieved.
- When you introduce a term that is in the glossary, mark its first use on the page with `gloss`
  (see [Shortcodes](#shortcodes)).

## Lists and tables

- Use numbered lists for steps that must happen in order. Number every item `1.`. Markdown
  renders the real numbers, and reordering steps does not create noise in the diff. Use one space
  after the period. Do not use `1)`.
- Use bulleted lists for items in no particular order. Use `-` in new files (**Settled here**).
  Never mix `-` and `*` in one file; the linter rejects it.
- Indent nested content by 4 spaces. This includes nested lists, code blocks, callouts, and
  paragraphs that belong to a list item. The linter requires 4 spaces.
- Introduce a list with a complete sentence that ends in a colon.
- Keep list items parallel. If one item starts with a verb, they all start with a verb.
- End list items with a period when they are full sentences. Leave fragments without one.
- Use tables for comparisons and reference values. Add a header row and keep cells short. Put
  long explanations in text before or after the table.

## Links

- Link to other istio.io pages with a root-relative path that ends in a slash:
  `[request routing](/docs/tasks/traffic-management/request-routing/)`. Add the trailing slash to
  new links. About 180 existing links lack it.
- Link to a heading with `/docs/path/#anchor`, or `#anchor` on the same page.
- Do not use full `https://istio.io/...` URLs for current content. The linter rejects them,
  except for versioned (`/v1.6/`), `archive`, and `latest/news` links. Never link to
  `preliminary.istio.io`.
- Link to files in the `istio/istio` repository with shortcodes so the link follows the docs
  release branch. The linter rejects raw URLs.

  | Shortcode | Target | Example |
  |-----------|--------|---------|
  | `{{< github_tree >}}` | A directory | `[httpbin]({{< github_tree >}}/samples/httpbin)` |
  | `{{< github_blob >}}` | A file, shown in GitHub | `[README]({{< github_blob >}}/samples/README.md)` |
  | `{{< github_file >}}` | A raw file, such as YAML to download | `[curl]({{< github_file >}}/samples/curl/curl.yaml)` |

- Link to API reference pages with the kind in backticks as the link text:
  ``[`VirtualService`](/docs/reference/config/networking/virtual-service/)``.
- Write descriptive link text. The text should say where the link goes. Do not use "here",
  "this link", or "click here".

  | Do | Don't |
  |----|-------|
  | See the [Gateway API task](/docs/tasks/traffic-management/ingress/gateway-api/). | See [here](/docs/tasks/traffic-management/ingress/gateway-api/). |

- External links use HTTPS. Do not paste bare URLs into prose; the linter flags them.

## Code blocks

Never use Markdown fences (```` ``` ````) in content files. The linter rejects them. Use the `text`
shortcode:

```markdown
{{< text bash >}}
$ kubectl get pods -n istio-system
{{< /text >}}
```

- Choose the syntax. The common ones are `bash`, `yaml`, `json`, `plain`, `go`, and `markdown`.
  Use `plain` when nothing else fits.
- Use the short form `{{< text bash >}}` when the block has no other
  attributes. When you add attributes, every attribute must be named:
  `{{< text syntax=bash snip_id=config_all_v1 >}}`. Do not quote simple values (`syntax=bash`, not
  `syntax="bash"`).
- Commands start with `$ `. The prompt tells the copy button what to copy and tells the test
  generator what to run. Put the output in the same block, directly after the command, with no prompt:

  ```markdown
  {{< text bash >}}
  $ kubectl get svc -n istio-system istio-ingressgateway
  NAME                   TYPE           CLUSTER-IP     EXTERNAL-IP   PORT(S)
  istio-ingressgateway   LoadBalancer   10.0.12.34     34.1.2.3      80:31380/TCP
  {{< /text >}}
  ```

- One output per block. A block can hold several commands, but only the last one can have output.
  Split the block if more than one command produces output that matters.
- Use `outputis=yaml` (or `json`) on a `bash` block when the output is structured, so it is
  highlighted correctly. It only works on `bash` blocks.
- To break a long command, end the line with ` \` and indent the continued lines by
  4 spaces.
- Inside a list item, indent the whole block by 4 spaces, including the shortcode lines.
- Reference sample files from the `istio/istio` repository with `@...@`, for example
  `$ kubectl apply -f @samples/bookinfo/platform/kube/bookinfo.yaml@`. The site turns this into a
  link to the right release branch, and the tests resolve it to a local file.
- Use `expandlinks="false"` only when `@...@` text in a block must not become a link.
- Import longer files with `text_import` instead of copying them into the page. See the
  [code blocks guide](content/en/docs/releases/contribute/code-blocks/index.md).

## Commands and sample conventions

- Pass the namespace with `-n <namespace>`, not `--namespace`.
- Write placeholders in lowercase kebab-case inside angle brackets, like `<pod-name>`. Say what each one
  means right after the block ("where `<pod-name>` is the name of your pod"). A command with a
  placeholder cannot run in a test, so give its block `snip_id=none`.
- Quote and brace shell variables: `"${SOURCE_POD}"`, `--context="${CTX_CLUSTER1}"`. Reuse the
  names the docs already use:

  | Variable | Meaning |
  |----------|---------|
  | `INGRESS_HOST`, `INGRESS_PORT`, `SECURE_INGRESS_PORT` | Ingress gateway address and ports |
  | `GATEWAY_URL` | `$INGRESS_HOST:$INGRESS_PORT` |
  | `SOURCE_POD` | The client pod used to send test requests |
  | `CTX_CLUSTER1`, `CTX_CLUSTER2` | `kubectl` contexts in multicluster pages |

- Apply inline YAML with a heredoc, `kubectl apply -f - <<EOF`, so the reader can copy one block.
- Use the standard samples (Bookinfo, `httpbin`, `curl`, `helloworld`) from `samples/`
  in `istio/istio`. Do not invent new sample apps when an existing one works.
- Commands must work as written. Every command in a tested page runs in CI. In untested pages,
  run the commands yourself before you submit.

## Shortcodes

The [shortcodes guide](content/en/docs/releases/contribute/shortcodes/index.md) has the details.
Here are the ones people use most.

### Callouts

The callouts are `{{< tip >}}`, `{{< warning >}}`, `{{< idea >}}`, and `{{< quote >}}`.

- `warning` is for anything that can break a mesh, lose data, or weaken security.
- `tip` is for helpful information the reader can skip.
- One or two callouts per page is plenty.
- Do not start a callout with "Note:". The box already says it is a note.
- Never use Markdown blockquotes (`>`). The linter rejects them. Use a callout instead.

### Glossary terms

`{{< gloss >}}workload{{< /gloss >}}` marks the first use of a glossary term on
a page. To use a different form of the word, name the entry: `{{< gloss "ambient" >}}ambient mode{{< /gloss >}}`.
If you introduce a new Istio term, add it to `content/en/docs/reference/glossary/`.

### Tabs

Use `tabset` when the same step differs by method. Use these existing category names so
the reader's choice carries across pages:

- `category-name="config-api"` with tabs `istio-apis` and `gateway-api`.
- `category-name="install-method"` with tabs such as `istioctl`, `helm`, and `iop`.

### Boilerplates

`{{< boilerplate name >}}` inserts shared text from `content/en/boilerplates/`.
Common ones are `gateway-api-support`, `gateway-api-install-crds`, `alpha`, `work-in-progress`,
`experimental-feature-warning`, and `untested-document`.

### Versions

Do not hard-code a release number that has to change every release. Use these instead:

| Shortcode | Renders as (example) |
|-----------|----------------------|
| `{{< istio_version >}}` | `1.33` |
| `{{< istio_full_version >}}` | `1.33.0` |
| `{{< istio_previous_version >}}` | `1.32` |
| `{{< istio_full_version_revision >}}` | `1-33-0` (for revision names) |
| `{{< k8s_gateway_api_version >}}` | The supported Gateway API version |
| `{{< supported_kubernetes_versions >}}` | The supported Kubernetes versions |

Fixed version numbers are fine when the text is about a specific release ("fixed in 1.23.4").

## Images and diagrams

- Use the `image` shortcode, not Markdown image syntax:

  ```markdown
  {{< image width="75%"
      link="./failover.svg"
      caption="Locality failover"
      >}}
  ```

- Always set `caption`. It is the alt text and the visible caption.
- Store images next to the page's `index.md`.
- Prefer SVG for diagrams and PNG for screenshots. Keep files small.
- Follow the [diagram guide](content/en/docs/releases/contribute/diagrams/index.md) for new diagrams.
- `mermaid` is supported for simple diagrams that are easier to maintain as text.

## Tested documents

Tasks and examples must have automated tests. The full guide is in [`tests/README.md`](tests/README.md).
In short:

1. Set `test: yes` in the front matter.
1. Run `make snips`. This generates `snips.sh` next to `index.md`, with one function per `bash`
   block and one variable per other block.
1. Write `test.sh` (or several `*_test.sh` files) next to it. Call the snip functions and check
   their output with `_verify_same`, `_verify_contains`, `_verify_like`, and the other `_verify_`
   helpers.
1. Run `make lint-fast` to check the generated scripts.

Rules that affect how you write the page:

- Never edit `snips.sh` by hand. Change `index.md` and run `make snips` again.
- Snip names come from the heading, as `snip_<heading_slug>_<n>`. Renaming a heading or reordering
  blocks renames the snips and breaks `test.sh`. Run the tests after any heading change.
- Use `snip_id` to give a block a stable name (lower snake case, for example `config_all_v1`).
  Gateway API variants of a block usually use a `gtw_` prefix.
- Use `snip_id=none` for commands that cannot run in a test, such as commands with placeholders.
- Wait for resources to be ready in `test.sh`. Use the helpers in `tests/util/helpers.sh`, such as
  `_wait_for_deployment` and `_wait_for_gateway`, instead of `sleep`. Do not wait for a resource that
  another controller creates later (for example, a waypoint `Deployment`) as if it already existed.

## Blog posts

Blog posts live in `content/en/blog/<year>/<slug>/index.md`. The rules above apply, with these changes:

- The front matter has `title`, `description`, `publishdate` (`YYYY-MM-DD`), `attribution`, and
  `keywords`. Blog posts do not use `owner` or `test`. Add `target_release` for posts about a release.
- Write the author as `attribution: "Name (Company)"` (**Settled here**). For several authors:
  `"Name One (Company), Name Two (Company)"`.
- "We" is fine when the authors speak for themselves or for the Istio project. Address the
  reader as "you".
- Headings use sentence case, like docs pages.
- Keep the tone plain. Skip the marketing language, the heavy bold, and the long dashes. A post adapted from
  another blog must say so and link to the original at the end.
- Images use the `image` shortcode with a caption, stored next to the post.
- Posts are not tested, so run every command yourself before you submit.

## Release notes

Release notes live in `content/en/news/releases/<minor>.x/announcing-<version>/index.md`. Most of
the text comes from note files in the `istio/istio` repository, in
[`releasenotes/notes/`](https://github.com/istio/istio/tree/master/releasenotes/notes). The
[release notes README](https://github.com/istio/istio/blob/master/releasenotes/README.md) explains
how to write a note. In short:

- Write each note as a complete sentence that starts with a bold action word, such as `**Fixed**`.
- Describe what changed for the user, not how the code changed.
- Link the GitHub issue that the change fixes.
- Put breaking or surprising changes in `upgradeNotes`, not only in `releaseNotes`.

Notes are grouped by action word, and the groups always appear in this order. Each section of a
release notes page (`## Changes` in a patch release, each area such as `## Traffic Management` in a
minor release) uses it:

1. `**Promoted**`
1. `**Improved**`
1. `**Updated**`
1. `**Added**`
1. `**Deprecated**`
1. `**Enabled**`
1. `**Fixed**`
1. `**Upgraded**`
1. `**Removed**`
1. `**Optimized**`

Any other action word fails the release notes tool. In a minor release, `**Deprecated**` notes go in
their own `## Deprecation Notices` section at the top of the page instead. When you add or move a
note by hand, put it in the right group, after the notes already in that group.

To fix a note before a release, change the note file in `istio/istio`. To fix a note that is
already published, edit the page in this repository. The other rules in this guide (terminology,
backticks, links) apply to release notes too.

## What the linter enforces

`make lint` (and the `lint_istio.io` check in CI) fails on any of these:

- Markdown code fences (```` ``` ````) in content files.
- Full `https://istio.io/` links, except versioned, `archive`, and `latest/news` links.
- Links to `preliminary.istio.io`.
- Raw links to `github.com/istio/istio/blob`, `github.com/istio/istio/tree`, or
  `raw.githubusercontent.com/istio/istio` (use the `github_*` shortcodes).
- The curly quote character `“`.
- Blockquotes in the rendered page.
- A docs `.md` file without `test:`, or a docs `index.md` without `owner:`.
- Spelling errors (`mdspell`, US English). Code in backticks and `text` blocks is not checked.
  For a real word that the checker does not know (a product name, a CVE ID, a surname), add it to
  [`.spelling`](.spelling), one entry per line. `make gen` sorts the file.
- Markdown style (`mdl` with [`mdl.rb`](mdl.rb)). The rules people hit most often:
  - The first heading must be H2, and heading levels cannot be skipped.
  - Nested list content must be indented 4 spaces.
  - Headings cannot end with `.`, `,`, `;`, `:`, or `!`.
  - No duplicate headings, trailing spaces, hard tabs, or multiple blank lines in a row.
  - One bullet style per file. Ordered lists use `1.` for every item.
  - Blank lines around code blocks. No bare URLs.
- Broken internal links and HTML problems (`htmlproofer` and `linkinator` on the built site).

Line length is not enforced. Wrap prose at a natural point near 100 to 120 characters, or write one
sentence per line. Do not rewrap existing paragraphs that you are not changing; it hides the real
change in the diff.

## Pre-submit checklist

- [ ] The page uses "you", present tense, and active voice.
- [ ] Product and component names match the [terminology table](#terminology-and-product-names).
- [ ] `title` is title case; body headings are sentence case and start at H2.
- [ ] Front matter has `title`, `description`, `weight`, `keywords`, `owner`, and `test`.
- [ ] A moved or renamed page has an `aliases` entry for its old path.
- [ ] Every code block uses `{{< text >}}`, and every command starts with `$ `.
- [ ] Links to istio.io are root-relative with a trailing slash; links to `istio/istio` use `github_*`
      shortcodes or `@...@`.
- [ ] No hard-coded current version numbers; version shortcodes are used instead.
- [ ] A tested page has a regenerated `snips.sh`, and `test.sh` still passes.
- [ ] `make lint` passes, or at least `make lint-fast` plus the spell check.
