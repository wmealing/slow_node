%%%-------------------------------------------------------------------
%% @doc Load generator.
%%
%% Starts `Clients' processes that place orders back to back for
%% `Seconds' seconds, then prints throughput and latency.
%% @end
%%%-------------------------------------------------------------------

-module(slow_node_load).

-export([run/2]).

run(Clients, Seconds) ->
    Parent = self(),
    Deadline = erlang:monotonic_time(millisecond) + Seconds * 1000,
    [spawn_link(fun() -> Parent ! {done, client(Deadline, [])} end)
     || _ <- lists:seq(1, Clients)],
    Latencies = lists:sort(lists:append([receive {done, L} -> L end
                                         || _ <- lists:seq(1, Clients)])),
    N = length(Latencies),
    io:format("orders:  ~p (~p/s)~n", [N, N div Seconds]),
    io:format("p50:     ~p us~n", [percentile(50, Latencies)]),
    io:format("p99:     ~p us~n", [percentile(99, Latencies)]),
    io:format("max:     ~p us~n", [lists:last(Latencies)]).

%% internal functions

client(Deadline, Acc) ->
    case erlang:monotonic_time(millisecond) >= Deadline of
        true ->
            Acc;
        false ->
            T0 = erlang:monotonic_time(microsecond),
            {ok, _} = slow_node:place_order(<<"widget">>, 2),
            client(Deadline, [erlang:monotonic_time(microsecond) - T0 | Acc])
    end.

percentile(P, Sorted) ->
    lists:nth(max(1, (P * length(Sorted)) div 100), Sorted).
