---
name: contract-review
description: "Check DocShell release compatibility, source adapter behavior, projection or search changes, and consumer drift. Use for correctness reviews, regression tests and benchmarks that must preserve emitted JSON or public errors. Skip routine copy edits and styling."
---

# DocShell contract review

Read [repository guidance](../../../AGENTS.md) and follow the affected value
from its source to a reader. For review-only requests, report findings.
When repairs are requested, reproduce the failure before changing the code.

## Establish the baseline

- Identify the published Hex version and corresponding tag. Compare the
  package contents with that tag, then inspect the changes from the tag to
  the checkout. The version in `mix.exs` can stay unchanged between releases.
- Read [usage rules](../../../usage-rules.md) and the relevant source, tests
  and notebooks. Check whether each example uses a pinned release or the
  checkout. Record the runtime and resolved optional dependencies.
- For site work, follow the linked plan in `AGENTS.md`. Compare the affected
  [contract fixtures](../../../priv/contracts/) with the independent reader
  before proposing changes to shared data.

## Test the observable result

- Exercise adapter options through `DocShell.Build.run/1` with `write: false`.
  Distinguish a missing callback, a malformed reply and a tagged source error.
  For OpenAPI, assert the generated field or operation that depends on the
  option. A version string alone cannot prove the adapter used the option.
- Compare navigation, search and content by document ID. Check expected
  records exist before iterating. Include empty entries and duplicate IDs.
  Check direct projection and the build path when moving validation between
  `StaticGenerator`, `Build` and `GraphProjector`.
- For an optimization, compare successful output and errors against the
  baseline first. Check serialized bytes where callers depend on them.
  Prepare each benchmark input at its advertised size, and measure the same
  operation on both revisions.

## Verify the affected consumers

Use the repository checks in [CONTRIBUTING.md](../../../CONTRIBUTING.md).
Run `python3 scripts/notebook_smoke.py` for executable examples. It skips
installation and disabled cells. Use `scripts/consumer_isolation_smoke.sh`
for packaged core, Plug and Ash hosts. Distinguish the dependency modes run,
fixture comparisons and actual renderer tests in the report.
