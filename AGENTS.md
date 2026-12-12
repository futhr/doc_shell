# Repository instructions

Read `README.md` and `usage-rules.md` before changing public behavior. This is an
Elixir library, so preserve compatibility with every Elixir/OTP pair in CI and
keep optional integrations optional. The package and development checkouts use
Elixir 1.20; CI covers OTP 28 and 29.

For collection, site projection, search adapter, renderer, or static-export
work, also read `docs/specs/DSH.01-documentation-sites.md` and implement
`docs/plans/documentation-sites.md` in dependency order.

The plan's coordinated completion checklist owns work sequencing with
`phoenix_assets`; consult the linked renderer tracker before changing shared
shapes. Land portable data/validation and conformance fixtures here first.
Framework controls, slots/snippets, CSS and visual previews belong in Phoenix
Assets. Consumer source selection, route/brand/translation content, authorization,
product state, native readers and producer algorithms remain at their owners.
Keep per-call adapters generic; shared use alone does not establish library
ownership. Library completion uses automated contract, regression and package
checks, including independent renderer consumers. Human verification and a
consumer's native application are not prerequisites for completing this library.

## Architecture

- Keep extraction under `DocShell.Generate`, presentation under
  `DocShell.Presentation`, and optional runtime serving under `DocShell.Web`.
- Treat `DocShell.schema_version/0` and every emitted JSON shape as public API.
- Keep `DocShell` renderer-neutral and free of host application references.
- Keep authorization in the host-provided gate. Do not add product, tenant, or
  identity policy to this package.
- Add a source integration through `DocShell.Generate.OpenApi.Adapter`; do not
  couple the build pipeline directly to a host framework.
- Update `README.md`, `usage-rules.md`, and the `notebooks/` whenever public
  configuration, behavior, or artifact shapes change. Never hand-edit
  `CHANGELOG.md`; git_ops generates it from Conventional Commit subjects.

## Elixir quality rules

- Run `mix format`; do not hand-format against the formatter.
- Compile with `--warnings-as-errors`.
- Keep Credo strict and limit conditional nesting to two levels.
- Document and specify every public function, callback, and struct.
- Prefer pattern matching, guards, small total functions, and explicit tagged
  tuples at system boundaries.
- Preserve native JSON values during normalization and return errors rather than
  raising for expected input or integration failures.
- Write extensive moduledocs that explain what the module is for and why it
  works the way it does. A restatement of the module name is not documentation.
- Do not exclude production code from coverage. Keep line coverage above the
  95% floor by testing behavior or removing genuinely unreachable code.
- Add regression tests with each bug fix and behavior tests with each feature.
  Use StreamData properties for normalization and round-trip code.
- Keep optional libraries out of compile-time references. `mix check` includes
  a `MIX_ENV=no_optional` compile that catches them.

Run the complete gate before finishing:

```sh
mix check
```

## Skills and discovery

Shared skills live in tracked `.agents/skills/<name>/SKILL.md`. Automatically
select matching descriptions and read the selected bodies before proceeding;
users do not invoke skills manually. Keep implicit invocation enabled.
Use [contract-review](.agents/skills/contract-review/SKILL.md) for release
compatibility, adapter or projection behavior, performance comparisons and
consumer drift. Skip it for routine copy edits.
Use [security-review](.agents/skills/security-review/SKILL.md) for requested
security audits or changed import, artifact/path, cache or serving-gate
boundaries. Keep consumer identity and renderer policy at their existing owners.

Codex discovers `.agents/skills` natively. Clients without discovery must inspect
descriptions and read matching files themselves. Claude discovery uses ignored
individual `.claude/skills/<name>` directory symlinks to
`../../.agents/skills/<name>`. Preserve local entries and settings; repair only
repository-owned links. Keep client state ignored and shared skills versioned.

## Git operations

Use GitOps-style Conventional Commit subjects with a natural imperative
sentence:

```text
<type>(<scope>): <imperative sentence>
```

Use the narrowest accurate type and scope, for example:

```text
feat(build): add the renderer-neutral artifact pipeline
fix(cache): preserve the last valid snapshot when reload fails
docs(usage): explain optional host integrations
test(presentation): cover invalid projector results
```

Each commit must represent one coherent, reviewable operation. Commit tests with
the behavior they verify, keep dependency order intact, and never include audit
IDs, specification IDs, ticket IDs, or generated planning metadata in commit
subjects or bodies.
