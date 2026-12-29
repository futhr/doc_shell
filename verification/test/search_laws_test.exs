defmodule DocShell.Verification.SearchLawsTest do
  @moduledoc false
  use ExUnit.Case

  alias DocShell.Presentation.SearchAdapter.JSON.Budget
  alias DocShell.Verification.SearchLaws

  test "each bound holds without a custom model" do
    program = Sequent.Program.new(own: [Budget, SearchLaws])
    assert {:ok, answers} = Sequent.Check.run(program, [SearchLaws], jobs: 1)
    assert length(answers) == 4
    for answer <- answers, do: assert(answer.verdict == :proved, inspect(answer))
  end
end
