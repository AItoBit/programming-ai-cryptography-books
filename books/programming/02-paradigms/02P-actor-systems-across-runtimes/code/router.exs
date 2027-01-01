defmodule Router do
  defp worker(_parent, :crash_before), do: exit(:injected_before)
  defp worker(parent, mode) do
    send(parent, {:effect, self()})
    receive do
      :committed -> :ok
    after
      5000 -> exit(:commit_timeout)
    end
    if mode == :crash_after, do: exit(:injected_after), else: send(parent, {:ack, self()})
  end

  defp attempt(mode, policy, state) do
    parent = self()
    {pid, ref} = spawn_monitor(fn -> worker(parent, mode) end)
    drain(pid, ref, policy, state, false)
  end

  defp drain(pid, ref, policy, {offers, applied, suppressed} = state, ack) do
    receive do
      {:effect, ^pid} ->
        next =
          if policy == :dedup and applied > 0,
            do: {offers + 1, applied, suppressed + 1},
            else: {offers + 1, applied + 1, suppressed}
        send(pid, :committed)
        drain(pid, ref, policy, next, ack)
      {:ack, ^pid} ->
        drain(pid, ref, policy, state, true)
      {:DOWN, ^ref, :process, ^pid, reason} ->
        {ack, reason, state}
    after
      5000 -> raise "worker timeout"
    end
  end

  defp trial(name, policy, i) do
    {ack, reason, state} = attempt(name, policy, {0, 0, 0})
    expected = %{clean: :normal, crash_before: :injected_before, crash_after: :injected_after}
    ^reason = Map.fetch!(expected, name)
    {tries, {offers, applied, suppressed}, elapsed} =
      if ack do
        {1, state, 0}
      else
        start = System.monotonic_time(:nanosecond)
        {true, :normal, result} = attempt(:clean, policy, state)
        {2, result, System.monotonic_time(:nanosecond) - start}
      end
    IO.puts(Enum.join([name, policy, i, tries, offers, applied, max(0, applied - 1), suppressed, elapsed], ","))
  end

  def main([path, n]) do
    repetitions = String.to_integer(n)
    true = repetitions in 1..300
    modes = %{"clean" => :clean, "crash_before" => :crash_before, "crash_after" => :crash_after}
    policies = %{"plain" => :plain, "dedup" => :dedup}
    for line <- File.stream!(path) do
      [mode, policy] = String.split(String.trim(line), " ")
      for i <- 1..repetitions, do: trial(Map.fetch!(modes, mode), Map.fetch!(policies, policy), i)
    end
  end
end

Router.main(System.argv())
