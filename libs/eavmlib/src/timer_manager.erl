%
% This file is part of AtomVM.
%
% Copyright 2018-2022 Fred Dushin <fred@dushin.net>
%
% Licensed under the Apache License, Version 2.0 (the "License");
% you may not use this file except in compliance with the License.
% You may obtain a copy of the License at
%
%    http://www.apache.org/licenses/LICENSE-2.0
%
% Unless required by applicable law or agreed to in writing, software
% distributed under the License is distributed on an "AS IS" BASIS,
% WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
% See the License for the specific language governing permissions and
% limitations under the License.
%
% SPDX-License-Identifier: Apache-2.0 OR LGPL-2.1-or-later
%

%%-----------------------------------------------------------------------------
%% @hidden
%%-----------------------------------------------------------------------------
-module(timer_manager).

-export([start/0, start_timer/3, cancel_timer/1, read_timer/1, get_timer_refs/0, send_after/3]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

%% One queue of timers, sorted by deadline (ties in the order they were set),
%% and one timeout for the earliest: timers fire in deadline order, and a
%% timer costs a list entry, not a process.
-record(state, {
    timers = [] :: [{Deadline :: integer(), Seq :: non_neg_integer(), reference(), Dest :: pid() | atom(), Msg :: term()}],
    seq = 0 :: non_neg_integer()
}).

-define(SERVER_NAME, ?MODULE).

-spec start() -> {ok, Pid :: pid()} | {error, Reason :: term()}.
start() ->
    gen_server:start({local, ?SERVER_NAME}, ?MODULE, [], []).

-spec maybe_start() -> {ok, Pod :: pid()}.
maybe_start() ->
    case start() of
        {ok, _Pid} = R -> R;
        {error, {already_started, Pid}} -> {ok, Pid}
    end.

%%-----------------------------------------------------------------------------
%% @param   Time time in milliseconds after which to send the timeout message.
%% @param   Dest Pid or server name to which to send the timeout message.
%% @param   Msg Message to send to Dest after Time ms.
%% @returns a reference that can be used to cancel the timer, if desired.
%% @doc     Start a timer, and send {timeout, TimerRef, Msg} to Dest after
%%          Time ms, where TimerRef is the reference returned from this function.
%% @end
%%-----------------------------------------------------------------------------
-spec start_timer(Time :: non_neg_integer(), Dest :: pid(), Msg :: term()) ->
    TimerRef :: reference().
start_timer(Time, Dest, Msg) ->
    maybe_start(),
    gen_server:call(?SERVER_NAME, {start_timer, deadline(Time), Dest, Msg}).

%%-----------------------------------------------------------------------------
%% @param   TimerRef a timer reference returned from {@link start_timer/3}.
%% @returns the time in milliseconds left until the timer would have expired,
%%          or `false' if the timer was not found.
%% @doc     Cancel a timer.
%% @end
%%-----------------------------------------------------------------------------
-spec cancel_timer(TimerRef :: reference()) -> false | non_neg_integer().
cancel_timer(TimerRef) ->
    maybe_start(),
    gen_server:call(?SERVER_NAME, {cancel, TimerRef}).

%%-----------------------------------------------------------------------------
%% @param   TimerRef a timer reference returned from {@link start_timer/3} or
%%          {@link send_after/3}.
%% @returns the time in milliseconds left until the timer expires, or `false'
%%          if the timer was not found.
%% @doc     Read the time left of a timer.
%% @end
%%-----------------------------------------------------------------------------
-spec read_timer(TimerRef :: reference()) -> false | non_neg_integer().
read_timer(TimerRef) ->
    maybe_start(),
    gen_server:call(?SERVER_NAME, {read, TimerRef}).

-spec get_timer_refs() -> [reference()].
get_timer_refs() ->
    maybe_start(),
    gen_server:call(?SERVER_NAME, get_timer_refs).

%%-----------------------------------------------------------------------------
%% @param   Time time in milliseconds after which to send the message.
%% @param   Dest Pid or server name to which to send the message.
%% @param   Msg Message to send to Dest after Time ms.
%% @returns a reference that can be used to cancel the timer, if desired.
%% @doc     Send Msg to Dest after Time ms.
%% @end
%%-----------------------------------------------------------------------------
-spec send_after(non_neg_integer(), pid() | atom(), term()) -> reference().
send_after(Time, Dest, Msg) ->
    maybe_start(),
    gen_server:call(?SERVER_NAME, {send_after, deadline(Time), Dest, Msg}).

%%
%% ?GEN_SERVER callbacks

%% @hidden
init([]) ->
    {ok, #state{}}.

%% @hidden
handle_call(get_timer_refs, _From, #state{timers = Timers} = State) ->
    reply([TimerRef || {_Deadline, _Seq, TimerRef, _Dest, _Msg} <- Timers], State);
handle_call({cancel, TimerRef}, _From, #state{timers = Timers} = State) ->
    case lists:keyfind(TimerRef, 3, Timers) of
        false ->
            reply(false, State);
        {Deadline, _Seq, TimerRef, _Dest, _Msg} ->
            reply(remaining(Deadline), State#state{timers = lists:keydelete(TimerRef, 3, Timers)})
    end;
handle_call({read, TimerRef}, _From, #state{timers = Timers} = State) ->
    case lists:keyfind(TimerRef, 3, Timers) of
        false -> reply(false, State);
        {Deadline, _Seq, TimerRef, _Dest, _Msg} -> reply(remaining(Deadline), State)
    end;
handle_call({start_timer, Deadline, Dest, Msg}, _From, State) ->
    TimerRef = erlang:make_ref(),
    reply(TimerRef, add(Deadline, TimerRef, Dest, {timeout, TimerRef, Msg}, State));
handle_call({send_after, Deadline, Dest, Msg}, _From, State) ->
    TimerRef = erlang:make_ref(),
    reply(TimerRef, add(Deadline, TimerRef, Dest, Msg, State)).

%% @hidden
handle_cast(_Request, State) ->
    noreply(State).

%% @hidden
handle_info(timeout, State) ->
    noreply(fire(erlang:monotonic_time(millisecond), State));
handle_info(_Info, State) ->
    noreply(State).

%% @hidden
terminate(_Reason, _State) ->
    ok.

%%=============================================================================
%% internal functions

%% @private
%% The deadline is taken when the timer is set, in the caller.
deadline(Time) ->
    erlang:monotonic_time(millisecond) + Time.

%% @private
remaining(Deadline) ->
    erlang:max(0, Deadline - erlang:monotonic_time(millisecond)).

%% @private
add(Deadline, TimerRef, Dest, Msg, #state{timers = Timers, seq = Seq} = State) ->
    State#state{timers = insert({Deadline, Seq, TimerRef, Dest, Msg}, Timers), seq = Seq + 1}.

%% @private
insert(Timer, []) ->
    [Timer];
insert(Timer, [Next | _] = Timers) when Timer < Next ->
    [Timer | Timers];
insert(Timer, [Next | Rest]) ->
    [Next | insert(Timer, Rest)].

%% @private
fire(Now, #state{timers = [{Deadline, _Seq, _Ref, Dest, Msg} | Rest]} = State) when Deadline =< Now ->
    Dest ! Msg,
    fire(Now, State#state{timers = Rest});
fire(_Now, State) ->
    State.

%% @private
reply(Reply, State) ->
    {reply, Reply, State, next_timeout(State)}.

%% @private
noreply(State) ->
    {noreply, State, next_timeout(State)}.

%% @private
next_timeout(#state{timers = []}) ->
    infinity;
next_timeout(#state{timers = [{Deadline, _Seq, _Ref, _Dest, _Msg} | _]}) ->
    remaining(Deadline).
