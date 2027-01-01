defmodule ElixirBroker do
  def main, do: loop(:queue.new())

  defp loop(q) do
    case IO.gets("") do
      :eof -> :ok
      line when is_binary(line) ->
        {answer, next} = command(String.split(String.trim_trailing(line, "\n"), " ", trim: true), q)
        IO.puts(answer)
        loop(next)
    end
  end

  defp number(text) do
    case Integer.parse(text) do
      {n, ""} when n >= 0 and n <= 9999 -> n
      _ -> :invalid
    end
  end

  defp command(["P", value], q) do
    case number(value) do
      :invalid -> {"ERR", q}
      n -> {"OK", :queue.in(n, q)}
    end
  end

  defp command(["T"], q) do
    case :queue.out(q) do
      {:empty, _} -> {"EMPTY", q}
      {{:value, n}, next} -> {"V " <> Integer.to_string(n), next}
    end
  end

  defp command(["S"], q) do
    case :queue.to_list(q) do
      [] -> {"S", q}
      values -> {"S " <> Enum.join(values, ","), q}
    end
  end

  defp command(["R"], _), do: {"OK", :queue.new()}
  defp command(["R", data], q) do
    values = data |> String.split(",") |> Enum.map(&number/1)
    if :invalid in values, do: {"ERR", q}, else: {"OK", :queue.from_list(values)}
  end
  defp command(_, q), do: {"ERR", q}
end
