%
% This file is part of AtomVM.
%
% Copyright 2026 Brian Meeker <brian@brianmeeker.me>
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

-module(test_erlang).

-export([test/0]).

-include("etest.hrl").

test() ->
    ok = test_send_3(),
    ok = test_get_keys(),
    ok.

test_send_3() ->
    ok = erlang:send(self(), hello, []),
    ok = erlang:send(self(), world, [noconnect, nosuspend]),
    ok =
        receive
            hello -> ok
        after 1000 -> timeout
        end,
    ok =
        receive
            world -> ok
        after 1000 -> timeout
        end,
    ok.

test_get_keys() ->
    Marker = make_ref(),
    Before = erlang:get_keys(),
    undefined = erlang:put({?MODULE, a}, Marker),
    undefined = erlang:put({?MODULE, b}, 2),
    undefined = erlang:put({?MODULE, c}, Marker),
    [{?MODULE, a}, {?MODULE, b}, {?MODULE, c}] = lists:sort(erlang:get_keys() -- Before),
    [{?MODULE, a}, {?MODULE, c}] = lists:sort(erlang:get_keys(Marker)),
    [] = erlang:get_keys(make_ref()),
    Marker = erlang:erase({?MODULE, a}),
    2 = erlang:erase({?MODULE, b}),
    Marker = erlang:erase({?MODULE, c}),
    Before = erlang:get_keys(),
    ok.
