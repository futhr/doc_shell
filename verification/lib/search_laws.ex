defmodule DocShell.Verification.SearchLaws do
  @moduledoc false
  use Sequent, check: :contracts

  alias DocShell.Presentation.SearchAdapter.JSON.Budget

  law ceiling(
        plain :: non_neg_integer(),
        short :: non_neg_integer(),
        long :: non_neg_integer(),
        file :: pos_integer(),
        total :: pos_integer()
      ) do
    minimum = plain + short + long
    encoded = plain + 2 * short + 6 * long

    not Budget.guaranteed_fit?(minimum, min(file, total)) or
      (encoded <= file and encoded <= total)
  end

  law inclusive(bytes :: non_neg_integer(), limit :: pos_integer()) do
    fits = 6 * bytes <= limit
    Budget.guaranteed_fit?(bytes, limit) == fits
  end

  law one_byte(byte :: non_neg_integer()) do
    cost = Budget.escape_cost(byte)
    cost >= 0 and cost <= 5
  end

  law accumulation(
        minimum :: non_neg_integer(),
        encoded :: non_neg_integer(),
        byte :: non_neg_integer()
      ) do
    next = encoded + 1 + Budget.escape_cost(byte)

    encoded < minimum or encoded > 6 * minimum or
      (next >= minimum + 1 and next <= 6 * (minimum + 1))
  end
end
