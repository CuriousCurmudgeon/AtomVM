%
% This file is part of AtomVM.
%
% Copyright 2026 Brian Meeker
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

-module(test_max_heap_size_flag).

-export([start/0]).

%% process_flag(max_heap_size, ...) sets the same limit as the spawn_opt
%% option: a process that grows past it fails with out_of_memory.
start() ->
    0 = erlang:process_flag(max_heap_size, 1000),
    1000 = erlang:process_flag(max_heap_size, #{size => 2000}),
    2000 = erlang:process_flag(max_heap_size, 0),
    ok =
        try erlang:process_flag(max_heap_size, -1) of
            _ -> unexpected
        catch
            error:badarg -> ok
        end,
    {Pid, Ref} = spawn_opt(
        fun() ->
            erlang:process_flag(max_heap_size, 500),
            grow([])
        end,
        [monitor]
    ),
    receive
        {'DOWN', Ref, process, Pid, {out_of_memory, _}} -> ok;
        {'DOWN', Ref, process, Pid, out_of_memory} -> ok
    end,
    0.

grow(L) -> grow([erlang:make_tuple(16, 0) | L]).
