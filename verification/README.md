# When can search skip counting escapes?

A query has to enforce the same file limit as the index writer, even
when it returns no matches. Serializing the entire index on every query
would allocate the very file we may need to reject.

The first walk of the records counts quotes, keys, separators and raw
string bytes. Call that count `n`. A plain byte takes one byte in JSON,
a quote takes two and a control byte can take six. So an encoded corpus
fits between `n` and `6 * n` bytes. If even the upper bound fits the
smaller active limit, we can skip looking for escapes. Otherwise we count
their exact cost. Export always checks the final encoded length.

## What is checked

The [four laws](lib/search_laws.ex) run against DocShell's compiled
[search budget](../lib/doc_shell/presentation/search_adapter/json/budget.ex).
Sequent checks the cost bound for a byte, the step that preserves the
running size bounds, the inclusive cutoff and the implication for both
ceilings given any counts of plain, short and long encodings.

These arithmetic results depend on charging the right bytes. They do
not establish which bytes Jason prints or which records the exporter
visits. [Encoder comparisons](../test/doc_shell/presentation/search_adapter/json/encoded_limit_test.exs)
cover ASCII and paired escaped strings. The [site tests](../test/doc_shell/presentation/site_projector_test.exs)
publish a complete site at its index limit and verify that a failed
replacement leaves the existing tree intact. The packaged consumer
also compares the actual search asset with the adapter's output.

## Reproduce

From this directory run

```sh
export MIX_ENV=test
mix deps.get --check-locked
mix hex.audit
mix format --check-formatted
mix compile --warnings-as-errors
mix sequent.setup
mix test --seed 23
```

The setup task installs cvc5 and Ethos for development. The verification
project and its solver dependency stay out of the Hex package. Run
`mix check` and `mix bench.site` from the repository root for the library
checks and measurements.
