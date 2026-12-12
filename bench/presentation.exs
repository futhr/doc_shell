Mix.Task.run("compile")
Code.require_file("support/documents.exs", __DIR__)
File.mkdir_p!("bench/output")

alias DocShell.Bench.Documents
alias DocShell.Presentation.GraphProjector
alias DocShell.Presentation.StaticGenerator

{time, warmup, memory_time} =
  if System.get_env("CI"), do: {0.5, 0.1, 0.1}, else: {5, 2, 2}

inputs =
  for count <- [10, 100, 500], into: %{} do
    entries = Documents.entries(count)
    {:ok, presentation} = StaticGenerator.project(entries: entries)
    {"#{count} entries", %{entries: entries, presentation: presentation}}
  end

Benchee.run(
  %{
    "StaticGenerator.project/1" => fn input -> StaticGenerator.project(entries: input.entries) end,
    "GraphProjector.validate/1" => fn input -> GraphProjector.validate(input.presentation) end
  },
  inputs: inputs,
  time: time,
  warmup: warmup,
  memory_time: memory_time,
  formatters: [
    Benchee.Formatters.Console,
    {Benchee.Formatters.Markdown,
     file: "bench/output/presentation.md",
     description: """
     Each input pairs a set of extracted entries with its prebuilt presentation.
     Projection constructs navigation, search and content from those entries.
     Validation checks the matching presentation at the same document count.
     Fixture preparation runs outside the timed functions.
     """}
  ],
  print: [benchmarking: true, fast_warning: false, configuration: true]
)
