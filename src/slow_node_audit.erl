%%%-------------------------------------------------------------------
%% @doc Append-only audit log.
%%
%% Every order is written and flushed to disk before the caller gets a
%% reply, because "we must never lose an audit record". Set the
%% application env `sync' to false to skip the flush.
%% @end
%%%-------------------------------------------------------------------

-module(slow_node_audit).

-behaviour(gen_server).

-export([start_link/0, write/1]).

-export([init/1, handle_call/3, handle_cast/2]).

-define(SERVER, ?MODULE).

start_link() ->
    gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

write(Line) ->
    gen_server:call(?SERVER, {write, Line}).

init([]) ->
    Path = application:get_env(slow_node, audit_path, "audit.log"),
    {ok, Fd} = file:open(Path, [append, raw, binary]),
    {ok, Fd}.

handle_call({write, Line}, _From, Fd) ->
    ok = file:write(Fd, Line),
    case application:get_env(slow_node, sync, true) of
        true -> ok = file:datasync(Fd);
        false -> ok
    end,
    {reply, ok, Fd}.

handle_cast(_Msg, Fd) ->
    {noreply, Fd}.
