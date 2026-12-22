# SPDX-FileCopyrightText: 2019 ash contributors <https://github.com/ash-project/ash/graphs/contributors>
#
# SPDX-License-Identifier: MIT

defmodule Ash.Test.Calculations.ExpressionReuseTest do
  @moduledoc false
  use ExUnit.Case, async: true

  alias Ash.Test.Domain, as: Domain

  defmodule Shout do
    @moduledoc false
    use Ash.Resource.Calculation

    @impl true
    def expression(_opts, context) do
      if pid = context.source_context[:notify], do: send(pid, :expression_built)

      expr(name <> "!")
    end
  end

  defmodule Person do
    @moduledoc false
    use Ash.Resource, domain: Domain, data_layer: Ash.DataLayer.Ets

    ets do
      private? true
    end

    actions do
      default_accept :*
      defaults [:read, create: :*]
    end

    attributes do
      uuid_primary_key :id
      attribute :name, :string, public?: true
    end

    calculations do
      calculate :shout, :string, Shout
    end
  end

  test "deciding where a calculation runs builds its expression once" do
    Ash.create!(Person, %{name: "fred"})

    assert [%{shout: "fred!"}] =
             Person
             |> Ash.Query.set_context(%{notify: self()})
             |> Ash.Query.load(:shout)
             |> Ash.read!()

    assert built(0) == 3
  end

  defp built(count) do
    receive do
      :expression_built -> built(count + 1)
    after
      0 -> count
    end
  end
end
