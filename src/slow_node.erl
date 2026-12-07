%%%-------------------------------------------------------------------
%% @doc slow_node public API.
%%
%% A tiny order service. Placing an order does a little arithmetic and
%% writes one line to an audit log. Nothing here burns CPU.
%% @end
%%%-------------------------------------------------------------------

-module(slow_node).

-export([place_order/2, health/0]).

place_order(Item, Qty) ->
    Total = price(Item) * Qty,
    Line = io_lib:format("~p order ~s x~p = ~p~n",
                         [erlang:system_time(millisecond), Item, Qty, Total]),
    ok = slow_node_audit:write(Line),
    {ok, Total}.

%% Roughly what you'd look at in observer: how busy the schedulers are,
%% the longest mailbox, the busiest process and total memory.
health() ->
    [{total, Util, _} | _] = scheduler:utilization(1),
    Procs = [{P, I} || P <- erlang:processes(),
                       I <- [erlang:process_info(P, [registered_name,
                                                     message_queue_len,
                                                     reductions])],
                       I =/= undefined],
    {LongestP, LongestI} = top(message_queue_len, Procs),
    {BusiestP, BusiestI} = top(reductions, Procs),
    io:format("scheduler utilization: ~.1f%~n", [Util * 100]),
    io:format("longest mailbox:       ~p messages (~p)~n",
              [proplists:get_value(message_queue_len, LongestI), name(LongestP, LongestI)]),
    io:format("most reductions:       ~p (~p)~n",
              [proplists:get_value(reductions, BusiestI), name(BusiestP, BusiestI)]),
    io:format("memory:                ~p MB~n",
              [erlang:memory(total) div (1024 * 1024)]).

%% internal functions

price(<<"widget">>) -> 3;
price(<<"gadget">>) -> 7;
price(_) -> 1.

top(Key, Procs) ->
    hd(lists:sort(fun({_, A}, {_, B}) ->
                          proplists:get_value(Key, A) >= proplists:get_value(Key, B)
                  end, Procs)).

name(Pid, Info) ->
    case proplists:get_value(registered_name, Info) of
        [] -> Pid;
        Name -> Name
    end.
