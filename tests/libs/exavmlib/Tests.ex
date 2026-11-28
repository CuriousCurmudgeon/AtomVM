#
# This file is part of AtomVM.
#
# Copyright 2024 Davide Bettio <davide@uninstall.it>
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# SPDX-License-Identifier: Apache-2.0 OR LGPL-2.1-or-later
#

defmodule Tests do
  #  defstruct [
  #    :field1,
  #    field2: 42
  #  ]

  @compile {:no_warn_undefined, :undef}

  def start() do
    :ok = IO.puts("Running Elixir tests")
    :ok = Some.Submodule.start()
    :ok = test_funs()
    :ok = test_enum()
    :ok = test_process()
    :ok = test_map()
    :ok = test_string()
    :ok = test_integer()
    :ok = test_keyword()
    :ok = test_exception()
    :ok = test_map_field()
    :ok = test_chars_protocol()
    :ok = test_inspect()
    :ok = test_base()
    :ok = test_json()
    :ok = test_gen_server()
    :ok = test_supervisor()
    :ok = IO.puts("Finished Elixir tests")
  end

  defp test_funs() do
    add = fn a, b -> a + b end

    :ok =
      case add.(1, 2) do
        3 -> :ok
        _ -> :error
      end

    2 =
      Function.info(add)
      |> Keyword.get(:arity)

    {:module, Tests} = Function.info(add, :module)

    42 = Function.identity(42)

    :ok
  end

  defp test_enum() do
    # list
    3 = Enum.count([1, 2, 3])
    true = Enum.member?([1, 2, 3], 1)
    false = Enum.member?([1, 2, 3], 4)
    [0, 2, 4] = Enum.map([0, 1, 2], fn x -> x * 2 end)
    6 = Enum.reduce([1, 2, 3], 0, fn x, acc -> acc + x end)
    [2, 3] = Enum.slice([1, 2, 3], 1, 2)
    :test = Enum.at([0, 1, :test, 3], 2)
    :atom = Enum.find([1, 2, :atom, 3, 4], -1, fn item -> not is_integer(item) end)
    1 = Enum.find_index([:a, :b, :c], fn item -> item == :b end)
    true = Enum.find_value([-2, -3, -1, 0, 1], fn item -> item >= 0 end)
    true = Enum.all?([1, 2, 3], fn n -> n >= 0 end)
    true = Enum.any?([1, -2, 3], fn n -> n < 0 end)
    [2] = Enum.filter([1, 2, 3], fn n -> rem(n, 2) == 0 end)
    [1, 3] = Enum.reject([1, 2, 3], fn n -> rem(n, 2) == 0 end)
    :ok = Enum.each([1, 2, 3], fn n -> true = is_integer(n) end)

    # map
    2 = Enum.count(%{a: 1, b: 2})
    true = Enum.member?(%{a: 1}, {:a, 1})
    false = Enum.member?(%{a: 1}, {:b, 1})
    kw = Enum.map(%{a: 1, b: 2}, fn x -> x end)
    1 = kw[:a]
    2 = kw[:b]
    kw2 = Enum.reduce(%{a: :A, b: :B}, [], fn {k, v}, acc -> [{v, k} | acc] end)
    :a = kw2[:A]
    :b = kw2[:B]
    kw3 = Enum.slice(%{a: 1, b: 2}, 0, 1)
    true = length(kw3) == 1 and (kw3[:a] == 1 or kw3[:b] == 2)
    at_0 = Enum.at(%{a: 1, b: 2}, 0)
    at_1 = Enum.at(%{a: 1, b: 2}, 1)
    true = at_0 == {:a, 1} or at_0 == {:b, 2}
    true = at_1 == {:a, 1} or at_1 == {:b, 2}
    true = at_0 != at_1
    {:c, :atom} = Enum.find(%{a: 1, b: 2, c: :atom, d: 3}, fn {_k, v} -> not is_integer(v) end)
    {:d, 3} = Enum.find(%{a: 1, b: 2, c: :atom, d: 3}, fn {k, _v} -> k == :d end)
    true = Enum.find_value(%{"a" => 1, b: 2}, fn {k, _v} -> is_atom(k) end)
    true = Enum.all?(%{a: 1, b: 2}, fn {_k, v} -> v >= 0 end)
    true = Enum.any?(%{a: 1, b: -2}, fn {_k, v} -> v < 0 end)
    [b: 2] = Enum.filter(%{a: 1, b: 2, c: 3}, fn {_k, v} -> rem(v, 2) == 0 end)
    [] = Enum.reject(%{a: 1, b: 2, c: 3}, fn {_k, v} -> v > 0 end)
    :ok = Enum.each(%{a: 1, b: 2}, fn {_k, v} -> true = is_integer(v) end)

    # map set
    3 = Enum.count(MapSet.new([0, 1, 2]))
    true = Enum.member?(MapSet.new([1, 2, 3]), 1)
    false = Enum.member?(MapSet.new([1, 2, 3]), 4)
    [0, 2, 4] = Enum.map(MapSet.new([0, 1, 2]), fn x -> x * 2 end)
    6 = Enum.reduce(MapSet.new([1, 2, 3]), 0, fn x, acc -> acc + x end)
    [] = Enum.slice(MapSet.new([1, 2]), 1, 0)
    ms_at_0 = Enum.at(MapSet.new([1, 2]), 0)
    ms_at_1 = Enum.at(MapSet.new([1, 2]), 1)
    true = ms_at_0 == 1 or ms_at_0 == 2
    true = ms_at_1 == 1 or ms_at_1 == 2
    :atom = Enum.find(MapSet.new([1, 2, :atom, 3, 4]), fn item -> not is_integer(item) end)
    nil = Enum.find_value([-2, -3, -1, 0, 1], fn item -> item > 100 end)
    true = Enum.all?(MapSet.new([1, 2, 3]), fn n -> n >= 0 end)
    true = Enum.any?(MapSet.new([1, -2, 3]), fn n -> n < 0 end)
    [2] = Enum.filter(MapSet.new([1, 2, 3]), fn n -> rem(n, 2) == 0 end)
    [1] = Enum.reject(MapSet.new([1, 2, 3]), fn n -> n > 1 end)
    :ok = Enum.each(MapSet.new([1, 2, 3]), fn n -> true = is_integer(n) end)

    # range
    4 = Enum.count(1..4)
    true = Enum.member?(1..4, 2)
    false = Enum.member?(1..4, 5)
    [1, 2, 3, 4] = Enum.map(1..4, fn x -> x end)
    55 = Enum.reduce(1..10, 0, fn x, acc -> x + acc end)
    [6, 7, 8, 9, 10] = Enum.slice(1..10, 5, 100)
    7 = Enum.at(1..10, 6)
    8 = Enum.find(-10..10, fn item -> item >= 8 end)
    true = Enum.find_value(-10..10, fn item -> item >= 0 end)
    true = Enum.all?(0..10, fn n -> n >= 0 end)
    true = Enum.any?(-1..10, fn n -> n < 0 end)
    [0, 1, 2] = Enum.filter(-10..2, fn n -> n >= 0 end)
    [-1] = Enum.reject(-1..10, fn n -> n >= 0 end)
    :ok = Enum.each(-5..5, fn n -> true = is_integer(n) end)

    # range with step
    5 = Enum.count(1..10//2)
    0 = Enum.count(1..0//1)
    4 = Enum.count(10..1//-3)
    [1, 3, 5, 7, 9] = Enum.map(1..10//2, fn x -> x end)
    [10, 7, 4, 1] = Enum.map(10..1//-3, fn x -> x end)
    [] = Enum.map(1..0//1, fn x -> x end)
    [3, 2, 1] = Enum.map(3..1//-1, fn x -> x end)
    25 = Enum.reduce(1..10//2, 0, fn x, acc -> x + acc end)
    true = Enum.member?(1..10//2, 5)
    false = Enum.member?(1..10//2, 4)
    true = Enum.member?(10..1//-3, 4)
    false = Enum.member?(10..1//-3, 5)
    false = Enum.member?(1..0//1, 1)
    [5, 7] = Enum.slice(1..10//2, 2, 2)
    [7, 4] = Enum.slice(10..1//-3, 1, 2)
    [] = Enum.slice(1..0//1, 0, 2)
    7 = Enum.at(1..10//2, 3)
    nil = Enum.at(1..10//2, 5)
    7 = Enum.find(1..10//2, fn x -> x > 6 end)

    # into
    %{a: 1, b: 2} = Enum.into([a: 1, b: 2], %{})
    %{a: 2} = Enum.into([a: 1, a: 2], %{})
    expected_mapset = MapSet.new([1, 2, 3])
    ^expected_mapset = Enum.into([1, 2, 3], MapSet.new())

    # Enum.flat_map
    [:a, :a, :b, :b, :c, :c] = Enum.flat_map([:a, :b, :c], fn x -> [x, x] end)
    [1, 2, 3, 4, 5, 6] = Enum.flat_map([{1, 3}, {4, 6}], fn {x, y} -> Range.new(x, y) end)
    [[:a], [:b], [:c]] = Enum.flat_map([:a, :b, :c], fn x -> [[x]] end)

    # Enum.join
    "1, 2, 3" = Enum.join(["1", "2", "3"], ", ")
    "1, 2, 3" = Enum.join([1, 2, 3], ", ")
    "123" = Enum.join([1, 2, 3], "")

    # Enum.reverse
    [4, 3, 2] = Enum.reverse([2, 3, 4])

    # other enum functions
    test_enum_chunk_while()
    :ok = test_enum_reductions()
    :ok = test_enum_min_max()
    :ok = test_enum_sort()
    :ok = test_enum_slicing()
    :ok = test_enum_combining()
    :ok = test_enum_grouping()

    # We are about to call Enum.map on an un-enumerable tuple, on purpose.
    IO.puts("Any warnings about Elixir.Enumerable.Tuple.beam are expected and to be ignored.")

    undef =
      try do
        Enum.map({1, 2}, fn x -> x end)
      rescue
        e -> e
      end

    case undef do
      %Protocol.UndefinedError{description: "", protocol: Enumerable, value: {1, 2}} ->
        :ok

      %UndefinedFunctionError{arity: 3, function: :reduce, module: Enumerable} ->
        # code compiled with OTP != 25 doesn't raise Protocol.UndefinedError
        :ok
    end

    :ok
  end

  defp test_enum_reductions() do
    24 = Enum.reduce([1, 2, 3, 4], fn x, acc -> x * acc end)
    10 = Enum.reduce(1..4, fn x, acc -> x + acc end)
    %Enum.EmptyError{} = catch_error(fn -> Enum.reduce([], fn x, acc -> x + acc end) end)

    10 =
      Enum.reduce_while(1..100, 0, fn x, acc ->
        if x < 5, do: {:cont, acc + x}, else: {:halt, acc}
      end)

    6 = Enum.reduce_while([1, 2, 3], 0, fn x, acc -> {:cont, acc + x} end)
    3 = Enum.reduce_while(%{a: 1, b: 2}, 0, fn {_k, v}, acc -> {:cont, acc + v} end)

    {[2, 4, 6], 6} = Enum.map_reduce([1, 2, 3], 0, fn x, acc -> {x * 2, x + acc} end)
    {[1, 2], 3} = Enum.map_reduce(1..2, 0, fn x, acc -> {x, x + acc} end)
    [1, 3, 6, 10, 15] = Enum.scan(1..5, &(&1 + &2))
    [] = Enum.scan([], &(&1 + &2))
    [1, 3, 6, 10, 15] = Enum.scan(1..5, 0, &(&1 + &2))

    55 = Enum.sum(1..10)
    0 = Enum.sum([])
    3.5 = Enum.sum([1, 2.5])
    6 = Enum.sum(MapSet.new([1, 2, 3]))
    3 = Enum.sum_by([%{count: 1}, %{count: 2}], fn x -> x.count end)
    3 = Enum.sum_by(%{a: 1, b: 2}, fn {_k, v} -> v end)
    24 = Enum.product([2, 3, 4])
    1 = Enum.product([])
    120 = Enum.product(1..5)
    24 = Enum.product_by([1, 2, 3], fn x -> x + 1 end)

    2 = Enum.count([1, 2, 3, 4, 5], fn x -> rem(x, 2) == 0 end)
    1 = Enum.count(%{a: 1, b: 2}, fn {_k, v} -> v > 1 end)
    5 = Enum.count(1..10, fn x -> x > 5 end)

    true = Enum.empty?([])
    false = Enum.empty?([1])
    true = Enum.empty?(%{})
    false = Enum.empty?(%{a: 1})
    true = Enum.empty?(MapSet.new())
    false = Enum.empty?(1..2)
    true = Enum.empty?(1..0//1)

    :ok
  end

  defp test_enum_min_max() do
    3 = Enum.max([1, 3, 2])
    10 = Enum.max(1..10)
    :b = Enum.max([:a, :b])
    0 = Enum.max([], fn -> 0 end)
    1 = Enum.max([1, 3, 2], &<=/2)
    -1 = Enum.max([], &>=/2, fn -> -1 end)
    {:b, 2} = Enum.max(%{a: 1, b: 2})
    # The first of the maximal elements is returned
    1 = Enum.max([1, 1.0])
    %Enum.EmptyError{} = catch_error(fn -> Enum.max([]) end)

    1 = Enum.min([1, 3, 2])
    1 = Enum.min(1..10)
    0 = Enum.min([], fn -> 0 end)
    3 = Enum.min([1, 3, 2], &>=/2)
    %Enum.EmptyError{} = catch_error(fn -> Enum.min([]) end)

    "aaa" = Enum.max_by(["a", "aaa", "aa"], fn x -> byte_size(x) end)
    "a" = Enum.max_by(["a", "aaa", "aa"], fn x -> byte_size(x) end, &<=/2)
    "bb" = Enum.max_by(["a", "bb", "cc"], fn x -> byte_size(x) end)
    nil = Enum.max_by([], fn x -> x end, fn -> nil end)
    "a" = Enum.min_by(["a", "aaa", "aa"], fn x -> byte_size(x) end)
    "aaa" = Enum.min_by(["a", "aaa", "aa"], fn x -> byte_size(x) end, &>=/2)
    "bb" = Enum.min_by(["bb", "cc", "aaa"], fn x -> byte_size(x) end)
    nil = Enum.min_by([], fn x -> x end, fn -> nil end)
    {:a, 1} = Enum.min_by(%{a: 1, b: 2}, fn {_k, v} -> v end)
    %Enum.EmptyError{} = catch_error(fn -> Enum.min_by([], fn x -> x end) end)

    {1, 3} = Enum.min_max([2, 3, 1])
    {1, 10} = Enum.min_max(1..10)
    {5, 5} = Enum.min_max([5])
    {nil, nil} = Enum.min_max([], fn -> {nil, nil} end)
    {3, 1} = Enum.min_max([2, 3, 1], &>/2)
    %Enum.EmptyError{} = catch_error(fn -> Enum.min_max([]) end)

    :ok
  end

  defp test_enum_sort() do
    [1, 2, 3] = Enum.sort([3, 1, 2])
    [1, 2, 3] = Enum.sort(MapSet.new([3, 1, 2]))
    [a: 1, b: 2] = Enum.sort(%{b: 2, a: 1})
    [1, 2, 3] = Enum.sort([3, 1, 2], :asc)
    [3, 2, 1] = Enum.sort([3, 1, 2], :desc)
    [3, 2, 1] = Enum.sort(1..3, &>=/2)
    [3, 2, 1] = Enum.sort([1, 2, 3], fn a, b -> a > b end)
    [] = Enum.sort([], :desc)

    # stable sort
    ["of", "some", "kind", "monster"] =
      Enum.sort(["some", "kind", "of", "monster"], &(byte_size(&1) <= byte_size(&2)))

    ["monster", "some", "kind", "of"] =
      Enum.sort(["some", "kind", "of", "monster"], &(byte_size(&1) >= byte_size(&2)))

    ["of", "some", "kind", "monster"] =
      Enum.sort_by(["some", "kind", "of", "monster"], &byte_size/1)

    ["monster", "some", "kind", "of"] =
      Enum.sort_by(["some", "kind", "of", "monster"], &byte_size/1, :desc)

    [%{n: 3}, %{n: 2}, %{n: 1}] = Enum.sort_by([%{n: 1}, %{n: 3}, %{n: 2}], & &1.n, :desc)
    [%{n: 1}, %{n: 2}] = Enum.sort_by([%{n: 2}, %{n: 1}], & &1.n, &<=/2)
    [b: 1, a: 2] = Enum.sort_by(%{a: 2, b: 1}, fn {_k, v} -> v end)

    [{1, :a}, {1, :b}, {1, :c}, {2, :d}] =
      Enum.sort_by([{2, :d}, {1, :a}, {1, :b}, {1, :c}], &elem(&1, 0))

    [{2, :d}, {1, :a}, {1, :b}, {1, :c}] =
      Enum.sort_by([{1, :a}, {2, :d}, {1, :b}, {1, :c}], &elem(&1, 0), :desc)

    :ok
  end

  defp test_enum_slicing() do
    [1, 2] = Enum.take([1, 2, 3], 2)
    [1, 2, 3] = Enum.take([1, 2, 3], 10)
    [] = Enum.take([1, 2, 3], 0)
    [3] = Enum.take([1, 2, 3], -1)
    [1, 2, 3] = Enum.take([1, 2, 3], -10)
    [1, 2, 3] = Enum.take(1..1_000_000, 3)
    [9, 10] = Enum.take(1..10, -2)
    [_] = Enum.take(%{a: 1, b: 2}, 1)

    [3] = Enum.drop([1, 2, 3], 2)
    [] = Enum.drop([1, 2, 3], 10)
    [1, 2, 3] = Enum.drop([1, 2, 3], 0)
    [1, 2] = Enum.drop([1, 2, 3], -1)
    [] = Enum.drop([1, 2, 3], -10)
    [8, 9, 10] = Enum.drop(1..10, 7)

    [1, 2] = Enum.take_while([1, 2, 3, 1], fn x -> x < 3 end)
    [] = Enum.take_while([], fn x -> x < 3 end)
    [1, 2] = Enum.take_while(1..10, fn x -> x < 3 end)
    [3, 1] = Enum.drop_while([1, 2, 3, 1], fn x -> x < 3 end)
    [] = Enum.drop_while([1, 2], fn x -> x < 3 end)

    {[1, 2], [3]} = Enum.split([1, 2, 3], 2)
    {[1, 2, 3], []} = Enum.split([1, 2, 3], 10)
    {[], [1, 2, 3]} = Enum.split([1, 2, 3], 0)
    {[1, 2], [3]} = Enum.split([1, 2, 3], -1)
    {[], [1, 2, 3]} = Enum.split([1, 2, 3], -10)
    {[1], [2, 3]} = Enum.split(1..3, 1)
    {[1, 2], [3, 4]} = Enum.split_while([1, 2, 3, 4], fn x -> x < 3 end)
    {[], [1, 2]} = Enum.split_while(1..2, fn x -> x > 3 end)

    {:ok, 2} = Enum.fetch([2, 4, 6], 0)
    {:ok, 6} = Enum.fetch([2, 4, 6], -1)
    :error = Enum.fetch([2, 4, 6], 4)
    {:ok, 5} = Enum.fetch(1..10, 4)
    6 = Enum.fetch!([2, 4, 6], 2)

    %Enum.OutOfBoundsError{index: 4, enumerable: [2, 4, 6]} =
      catch_error(fn -> Enum.fetch!([2, 4, 6], 4) end)

    [[1, 2], [3, 4], [5]] = Enum.chunk_every([1, 2, 3, 4, 5], 2)
    [[1, 2, 3], [3, 4, 5]] = Enum.chunk_every([1, 2, 3, 4, 5, 6], 3, 2, :discard)
    [[1, 2, 3], [3, 4, 5], [5, 6]] = Enum.chunk_every([1, 2, 3, 4, 5, 6], 3, 2)
    [[1, 2, 3], [4, 7]] = Enum.chunk_every([1, 2, 3, 4], 3, 3, [7])
    [[1, 2, 3], [4, 5, 6]] = Enum.chunk_every(1..6, 3)
    [[1, 2, 3], [4, 0, 1]] = Enum.chunk_every(1..4, 3, 3, 0..9)
    [] = Enum.chunk_every([], 2)

    :ok
  end

  defp test_enum_combining() do
    [1, 2, 3, 4, 5] = Enum.concat([1..3, [4, 5]])
    [1, 2, 3] = Enum.concat([[1], [2, 3], []])
    [] = Enum.concat([])
    [1, 2, 3, 4, 5] = Enum.concat(1..3, [4, 5])
    [1, 2, 3] = Enum.concat([1], [2, 3])

    [3, 2, 1, 4, 5] = Enum.reverse([1, 2, 3], [4, 5])
    [3, 2, 1, 4, 5] = Enum.reverse(1..3, 4..5)

    [1, 0, 2, 0, 3] = Enum.intersperse([1, 2, 3], 0)
    [1] = Enum.intersperse([1], 0)
    [] = Enum.intersperse([], 0)
    [1, :x, 2] = Enum.intersperse(1..2, :x)

    [a: 0, b: 1] = Enum.with_index([:a, :b])
    [a: 1, b: 2] = Enum.with_index([:a, :b], 1)
    [{0, :a}, {1, :b}] = Enum.with_index([:a, :b], fn x, i -> {i, x} end)
    [{1, 0}, {2, 1}] = Enum.with_index(1..2)

    [{1, :a}, {2, :b}] = Enum.zip([1, 2, 3], [:a, :b])
    [{1, :a}, {2, :b}] = Enum.zip(1..2, [:a, :b, :c])
    [] = Enum.zip([], [:a])
    [{1, :a, "x"}, {2, :b, "y"}] = Enum.zip([[1, 2, 3], [:a, :b], ["x", "y"]])
    [] = Enum.zip([])
    [4, 6] = Enum.zip_with([1, 2], [3, 4], fn x, y -> x + y end)
    [9, 12] = Enum.zip_with([[1, 2], [3, 4], 5..6], fn [x, y, z] -> x + y + z end)

    {[:a, :b], [1, 2]} = Enum.unzip([{:a, 1}, {:b, 2}])
    {[], []} = Enum.unzip([])
    {keys, values} = Enum.unzip(%{a: 1, b: 2})
    [:a, :b] = Enum.sort(keys)
    [1, 2] = Enum.sort(values)

    :ok
  end

  defp test_enum_grouping() do
    [1, 2, 3] = Enum.uniq([1, 2, 3, 3, 2, 1])
    [1, 1.0] = Enum.uniq([1, 1.0, 1])
    [] = Enum.uniq([])
    [{1, :x}, {2, :y}] = Enum.uniq_by([{1, :x}, {2, :y}, {1, :z}], fn {x, _} -> x end)
    [1, 2] = Enum.uniq_by(1..10, fn x -> rem(x, 2) end)

    [1, 2, 3, 2, 1] = Enum.dedup([1, 2, 3, 3, 2, 1])
    [1, 1.0, 2] = Enum.dedup([1, 1.0, 2, 2])
    [] = Enum.dedup([])
    [5, 1, 3, 2] = Enum.dedup_by([5, 1, 2, 3, 2, 1], fn x -> x > 2 end)

    %{3 => ["ant", "cat"], 5 => ["dingo"], 7 => ["buffalo"]} =
      Enum.group_by(["ant", "buffalo", "cat", "dingo"], &byte_size/1)

    %{3 => ["a", "c"], 5 => ["d"], 7 => ["b"]} =
      Enum.group_by(["ant", "buffalo", "cat", "dingo"], &byte_size/1, &binary_part(&1, 0, 1))

    %{true: [2, 4], false: [1, 3]} = Enum.group_by(1..4, &(rem(&1, 2) == 0))
    %{} = Enum.group_by([], & &1)

    %{"ant" => 3, "buffalo" => 1} = Enum.frequencies(["ant", "buffalo", "ant", "ant"])
    %{} = Enum.frequencies([])
    %{true: 2, false: 3} = Enum.frequencies_by(1..5, &(rem(&1, 2) == 0))

    :ok
  end

  defp test_enum_chunk_while() do
    initial_col = 4
    lines_list = ~c"-1234567890\nciao\n12345\nabcdefghijkl\n12"
    columns = 5

    chunk_fun = fn char, {count, rchars} ->
      cond do
        char == ?\n -> {:cont, Enum.reverse(rchars), {0, []}}
        count == columns -> {:cont, Enum.reverse(rchars), {1, [char]}}
        true -> {:cont, {count + 1, [char | rchars]}}
      end
    end

    after_fun = fn
      {_count, []} -> {:cont, [], []}
      {_count, rchars} -> {:cont, Enum.reverse(rchars), []}
    end

    [~c"-", ~c"12345", ~c"67890", ~c"ciao", ~c"12345", ~c"abcde", ~c"fghij", ~c"kl", ~c"12"] =
      Enum.chunk_while(lines_list, {initial_col, []}, chunk_fun, after_fun)
  end

  defp test_process() do
    # process dictionary
    nil = Process.get(:exavmlib_test_key)
    :default = Process.get(:exavmlib_test_key, :default)
    nil = Process.put(:exavmlib_test_key, 1)
    1 = Process.put(:exavmlib_test_key, 2)
    2 = Process.get(:exavmlib_test_key)
    true = {:exavmlib_test_key, 2} in Process.get()
    true = :exavmlib_test_key in Process.get_keys()
    [:exavmlib_test_key] = Process.get_keys(2)
    2 = Process.delete(:exavmlib_test_key)
    nil = Process.delete(:exavmlib_test_key)
    false = :exavmlib_test_key in Process.get_keys()

    # send/3
    :ok = Process.send(self(), :hello, [])
    :ok = Process.send(self(), :world, [:noconnect])
    :ok = receive(do: (:hello -> :ok), after: (1000 -> :timeout))
    :ok = receive(do: (:world -> :ok), after: (1000 -> :timeout))

    # monitor/demonitor, alive?, exit
    pid = Process.spawn(fn -> receive(do: (:stop -> :ok)) end, [])
    true = Process.alive?(pid)
    true = pid in Process.list()
    ref = Process.monitor(pid)
    send(pid, :stop)
    :ok = receive(do: ({:DOWN, ^ref, :process, ^pid, :normal} -> :ok), after: (1000 -> :timeout))
    false = Process.alive?(pid)

    pid = Process.spawn(fn -> receive(do: (:stop -> :ok)) end, [])
    ref = Process.monitor(pid)
    true = Process.demonitor(ref)
    true = Process.exit(pid, :kill)
    :ok = receive(do: ({:DOWN, ^ref, _, _, _} -> :unexpected), after: (100 -> :ok))

    {pid, ref} = Process.spawn(fn -> receive(do: (:stop -> :ok)) end, [:monitor])
    true = Process.exit(pid, :bye)
    :ok = receive(do: ({:DOWN, ^ref, :process, ^pid, :bye} -> :ok), after: (1000 -> :timeout))

    ref = Process.monitor(pid)
    true = Process.demonitor(ref, [:flush])
    :ok = receive(do: ({:DOWN, ^ref, _, _, _} -> :unexpected), after: (100 -> :ok))

    # link/unlink and trap_exit
    false = Process.flag(:trap_exit, true)
    pid = Process.spawn(Tests, :wait_for_stop, [], [:link])
    true = Process.exit(pid, :oops)
    :ok = receive(do: ({:EXIT, ^pid, :oops} -> :ok), after: (1000 -> :timeout))

    pid = Process.spawn(fn -> receive(do: (:stop -> :ok)) end, [])
    true = Process.link(pid)
    {:links, links} = Process.info(self(), :links)
    true = pid in links
    true = Process.unlink(pid)
    {:links, links} = Process.info(self(), :links)
    false = pid in links
    send(pid, :stop)
    true = Process.flag(:trap_exit, false)

    # timers
    process_mod = as_term(Process)
    ref = Process.send_after(self(), :timer_fired, 10)
    :ok = receive(do: (:timer_fired -> :ok), after: (1000 -> :timeout))
    false = Process.read_timer(ref)
    false = Process.cancel_timer(ref)

    ref = Process.send_after(self(), :timer_canceled, 60_000)
    remaining = Process.read_timer(ref)
    true = is_integer(remaining) and remaining > 0 and remaining <= 60_000
    remaining = process_mod.read_timer(ref)
    true = is_integer(remaining) and remaining > 0
    remaining = Process.cancel_timer(ref)
    true = is_integer(remaining) and remaining > 0
    false = Process.read_timer(ref)
    false = process_mod.cancel_timer(ref)
    :ok = receive(do: (:timer_canceled -> :unexpected), after: (100 -> :ok))

    :ok
  end

  def wait_for_stop(), do: receive(do: (:stop -> :ok))

  defp test_map() do
    # Functions the compiler inlines into :maps calls are also called through a
    # runtime module, to exercise their exavmlib definitions.
    map_mod = as_term(Map)
    m = %{a: 1, b: 2, c: 3}

    %{} = Map.new()
    %{a: 1} = Map.new(a: 1)
    %{1 => 1, 2 => 2} = Map.new(MapSet.new([1, 2]), fn x -> {x, x} end)
    %{1 => 2, 2 => 4} = Map.new(1..2, fn x -> {x, x * 2} end)
    %{a: :a, b: :b} = Map.new([:a, :b], fn x -> {x, x} end)
    %{a: 0, b: 0} = Map.from_keys([:a, :b], 0)
    %{a: 0, b: 0} = map_mod.from_keys([:a, :b], 0)

    [:a, :b, :c] = :lists.sort(Map.keys(m))
    [:a, :b, :c] = :lists.sort(map_mod.keys(m))
    [1, 2, 3] = :lists.sort(Map.values(m))
    [1, 2, 3] = :lists.sort(map_mod.values(m))
    [a: 1, b: 2, c: 3] = :lists.sort(Map.to_list(m))
    [a: 1, b: 2, c: 3] = :lists.sort(map_mod.to_list(m))

    %{a: 1, b: 3, d: 4} = Map.merge(%{a: 1, b: 2}, %{b: 3, d: 4})
    %{a: 1, b: 3} = map_mod.merge(%{a: 1, b: 2}, %{b: 3})
    %{a: 4, b: 2, d: 4} = Map.merge(%{a: 1, b: 2}, %{a: 3, d: 4}, fn :a, v1, v2 -> v1 + v2 end)
    %{b: 20} = Map.intersect(%{a: 1, b: 2}, %{b: 20, c: 30})
    %{b: 20} = map_mod.intersect(%{a: 1, b: 2}, %{b: 20, c: 30})
    %{b: {2, 20}} = Map.intersect(%{a: 1, b: 2}, %{b: 20, c: 30}, fn :b, v1, v2 -> {v1, v2} end)

    %{a: 1, b: 2} = Map.put_new(%{a: 1}, :b, 2)
    %{a: 1} = Map.put_new(%{a: 1}, :a, 2)
    %{a: 1, b: 2} = Map.put_new_lazy(%{a: 1}, :b, fn -> 2 end)
    %{a: 1} = Map.put_new_lazy(%{a: 1}, :a, fn -> raise "not called" end)
    1 = Map.get_lazy(%{a: 1}, :a, fn -> raise "not called" end)
    2 = Map.get_lazy(%{a: 1}, :b, fn -> 2 end)

    %{a: 2} = Map.update(%{a: 1}, :a, 13, fn v -> v * 2 end)
    %{a: 1, b: 11} = Map.update(%{a: 1}, :b, 11, fn v -> v * 2 end)
    %{a: 2} = Map.update!(%{a: 1}, :a, fn v -> v * 2 end)
    %KeyError{key: :b, term: %{a: 1}} = catch_error(fn -> Map.update!(%{a: 1}, :b, & &1) end)
    %{a: 2} = Map.replace_lazy(%{a: 1}, :a, fn v -> v * 2 end)
    %{a: 1} = Map.replace_lazy(%{a: 1}, :b, fn v -> v * 2 end)

    {1, %{b: 2}} = Map.pop(%{a: 1, b: 2}, :a)
    {nil, %{a: 1}} = Map.pop(%{a: 1}, :b)
    {3, %{a: 1}} = Map.pop(%{a: 1}, :b, 3)
    {1, %{}} = Map.pop!(%{a: 1}, :a)
    %KeyError{key: :b} = catch_error(fn -> Map.pop!(%{a: 1}, :b) end)

    %{a: 1, c: 3} = Map.take(m, [:a, :c, :e])
    %{b: 2} = Map.drop(m, [:a, :c, :e])
    {%{a: 1, c: 3}, %{b: 2}} = Map.split(m, [:a, :c, :e])
    {%{b: 2}, %{a: 1, c: 3}} = Map.split_with(m, fn {_k, v} -> rem(v, 2) == 0 end)
    %{b: 2, c: 3} = Map.filter(m, fn {_k, v} -> v > 1 end)
    %{a: 1} = Map.reject(m, fn {_k, v} -> v > 1 end)
    %{a: 1} = Map.filter(m, fn {k, _v} -> if k == :a, do: :truthy end)

    %BadMapError{term: :not_a_map} = catch_error(fn -> Map.take(as_term(:not_a_map), [:a]) end)
    %BadMapError{term: :not_a_map} = catch_error(fn -> Map.pop(as_term(:not_a_map), :a) end)

    :ok
  end

  defp test_string() do
    # Functions the compiler inlines into :erlang or :binary calls are also
    # called through a runtime module, to exercise their exavmlib definitions.
    string_mod = as_term(String)

    6 = String.length("elixir")
    5 = String.length("héllo")
    0 = String.length("")
    2 = String.length("日本")
    # invalid UTF-8 bytes count as one character each
    2 = String.length(<<0xFF, ?a>>)

    ["h", "é", "l", "l", "o"] = String.codepoints("héllo")
    [] = String.codepoints("")
    [<<0xFF>>, "a"] = String.codepoints(<<0xFF, ?a>>)
    ["日", "本"] = String.graphemes("日本")
    {"o", "lá"} = String.next_codepoint("olá")
    {"é", ""} = String.next_codepoint("é")
    nil = String.next_codepoint("")

    true = String.valid?("olá")
    true = String.valid?("")
    false = String.valid?(<<0xFF>>)
    false = String.valid?(<<?a, 0xC3>>)
    true = String.printable?("abc\n\té")
    false = String.printable?("abc" <> <<0>>)
    false = String.printable?(<<0xFF>>)
    true = String.printable?("abc" <> <<0>>, 3)

    "ABCD" = String.upcase("abcd")
    "HÉLLO 123" = String.upcase("hÉllo 123")
    "abcd" = String.downcase("ABCD")
    "ab é" = String.downcase("AB é")
    "abcd" = String.downcase("ABCD", :ascii)
    "Abcd" = String.capitalize("abcd")
    "Abcd" = String.capitalize("ABCD")
    "" = String.capitalize("")
    "1st" = String.capitalize("1ST")

    "abc" = String.trim("\n  abc\n  ")
    "abc" = String.trim("abc")
    "" = String.trim("  \t ")
    "a b" = String.trim("\u3000a b\u00A0")
    " abc " = String.trim("_ abc __", "_")
    %ArgumentError{} = catch_error(fn -> String.trim("abc", "") end)
    "abc   " = String.trim_leading("\n  abc   ")
    "" = String.trim_leading("")
    " abc _" = String.trim_leading("__ abc _", "_")
    "abc" = String.trim_leading("xyxyabc", "xy")
    "   abc" = String.trim_trailing("   abc\n  ")
    "héllo" = String.trim_trailing("héllo \u2003")
    "" = String.trim_trailing(" ")
    "_ abc " = String.trim_trailing("_ abc __", "_")
    "abc" = String.trim_trailing("abcxyxy", "xy")

    "  abc" = String.pad_leading("abc", 5)
    "121abc" = String.pad_leading("abc", 6, "12")
    "abc" = String.pad_leading("abc", 2)
    "abc" = String.pad_leading("abc", 3)
    "0042" = String.pad_leading("42", 4, "0")
    "ééabc" = String.pad_leading("abc", 5, "é")
    "  é" = String.pad_leading("é", 3)
    "abc  " = String.pad_trailing("abc", 5)
    "abc121" = String.pad_trailing("abc", 6, "12")
    "abc" = String.pad_trailing("abc", 0)
    "abc--" = String.pad_trailing("abc", 5, ["-"])
    %FunctionClauseError{} = catch_error(fn -> String.pad_leading("abc", 5, "") end)

    true = String.starts_with?("elixir", "eli")
    true = String.starts_with?("elixir", "")
    false = String.starts_with?("eli", "elixir")
    true = String.starts_with?("elixir", ["erlang", "elixir"])
    false = String.starts_with?("elixir", [])
    true = String.ends_with?("language", "age")
    true = String.ends_with?("language", ["youth", "age"])
    false = String.ends_with?("age", "language")
    true = String.ends_with?("language", "")
    true = String.contains?("elixir of life", "of")
    true = String.contains?("elixir of life", ["death", "life"])
    false = String.contains?("elixir of life", ["death", "mercury"])
    true = String.contains?("elixir", "")
    false = String.contains?("elixir", [])

    ["foo", "bar", "baz"] = String.split(" foo   bar\tbaz\n")
    [] = String.split("")
    [] = String.split("   ")
    ["foo\u00A0bar", "baz"] = String.split("foo\u00A0bar\u2003baz")
    ["héllo", "wörld"] = String.split("héllo wörld")
    ["a", "b", "c"] = String.split("a,b,c", ",")
    ["a", "b,c"] = String.split("a,b,c", ",", parts: 2)
    ["a,b,c"] = String.split("a,b,c", ",", parts: 1)
    ["", "a", "b", "c", ""] = String.split(",a,b,c,", ",")
    ["a", "b", "c"] = String.split(",a,b,,c,", ",", trim: true)
    ["a", "b c "] = String.split(" a b c ", " ", trim: true, parts: 2)
    ["a", "b", "c"] = String.split("a,b;c", [",", ";"])
    ["a", "b"] = String.split("a, b", ", ")
    ["abc"] = String.split("abc", ",")
    [""] = String.split("", ",")
    [] = String.split("", ",", trim: true)
    ["", "a", "b", "c", ""] = String.split("abc", "")
    ["a", "b", "c"] = String.split("abc", "", trim: true)
    ["", "abc"] = String.split("abc", "", parts: 2)
    ["a", "bc"] = String.split("abc", "", trim: true, parts: 2)
    {"sweet", "elixir"} = String.split_at("sweetelixir", 5)
    {"sweet", "elixir"} = String.split_at("sweetelixir", -6)
    {"", "abc"} = String.split_at("abc", -10)
    {"abc", ""} = String.split_at("abc", 10)
    {"é", "à"} = String.split_at("éà", 1)

    "a-b-c" = String.replace("a,b,c", ",", "-")
    "a-b,c" = String.replace("a,b,c", ",", "-", global: false)
    "a,,b,,c" = String.replace("a,b,c", ",", fn match -> match <> match end)
    "a-b-c" = String.replace("a,b;c", [",", ";"], "-")
    "abc" = String.replace("abc", "x", "y")
    "-a-b-c-" = String.replace("abc", "", "-")
    "-abc" = String.replace("abc", "", "-", global: false)

    "hèllö wörld" =
      String.replace("hello world", ["e", "o"], fn
        "e" -> "è"
        "o" -> "ö"
      end)

    "lix" = String.slice("elixir", 1, 3)
    "ix" = String.slice("elixir", -4, 2)
    "" = String.slice("elixir", 10, 3)
    "elixir" = String.slice("elixir", -10, 10)
    "" = String.slice("elixir", 1, 0)
    "éà" = String.slice("aéàb", 1, 2)
    "lix" = String.slice("elixir", 1..3)
    "lixir" = String.slice("elixir", 1..10)
    "ixir" = String.slice("elixir", -4..-1)
    "ixir" = String.slice("elixir", -4..6)
    "elixir" = String.slice("elixir", -100..100)
    "ixir" = String.slice("elixir", 2..-1//1)
    "lixi" = String.slice("elixir", 1..-2//1)
    "eii" = String.slice("elixir", 0..-1//2)
    "" = String.slice("elixir", 10..3//1)
    "" = String.slice("a", 1..1500)
    "àb" = String.slice("aéàb", 2..3)

    "e" = String.at("elixir", 0)
    "r" = String.at("elixir", -1)
    nil = String.at("elixir", 10)
    nil = String.at("elixir", -10)
    "à" = String.at("éàb", 1)
    "e" = String.first("elixir")
    "é" = String.first("élixir")
    nil = String.first("")
    "r" = String.last("elixir")
    "à" = String.last("éà")
    nil = String.last("")
    "dcba" = String.reverse("abcd")
    "àé" = String.reverse("éà")
    "" = String.reverse("")

    "abcabc" = String.duplicate("abc", 2)
    "abcabc" = string_mod.duplicate("abc", 2)
    "" = string_mod.duplicate("abc", 0)
    123 = String.to_integer("123")
    123 = string_mod.to_integer("123")
    -1023 = string_mod.to_integer("-3FF", 16)
    1.5 = String.to_float("1.5")
    1.5 = string_mod.to_float("1.5")
    :elixir = String.to_atom("elixir")
    :elixir = string_mod.to_atom("elixir")
    :héllo = string_mod.to_atom("héllo")
    :elixir = String.to_existing_atom("elixir")
    :elixir = string_mod.to_existing_atom("elixir")
    [104, 233, 108, 108, 111] = String.to_charlist("héllo")
    [] = String.to_charlist("")

    :ok
  end

  defp test_integer() do
    {34, ""} = Integer.parse("34")
    {34, ".5"} = Integer.parse("34.5")
    {-12, " apples"} = Integer.parse("-12 apples")
    {12, ""} = Integer.parse("+12")
    {-255, " rest"} = Integer.parse("-ff rest", 16)
    {255, "g"} = Integer.parse("FFg", 16)
    {1, "2"} = Integer.parse("12", 2)
    :error = Integer.parse("three")
    :error = Integer.parse("")
    :error = Integer.parse("-")
    :error = Integer.parse("+x")
    %ArgumentError{} = catch_error(fn -> Integer.parse("12", 37) end)

    [1, 2, 3] = Integer.digits(123)
    [0] = Integer.digits(0)
    [-1, -2, -3] = Integer.digits(-123)
    [1, 0, 1, 0] = Integer.digits(10, 2)
    [1, 15] = Integer.digits(31, 16)
    123 = Integer.undigits([1, 2, 3])
    20 = Integer.undigits([1, 4], 16)
    0 = Integer.undigits([])
    %ArgumentError{} = catch_error(fn -> Integer.undigits([1, 10]) end)

    :ok
  end

  defp test_keyword() do
    [] = Keyword.new()
    [a: 2, b: 3] = Keyword.new([{:b, 1}, {:a, 2}, {:b, 3}])
    [a: :a, b: :b] = Keyword.new([:a, :b], fn x -> {x, x} end)
    [a: 1, b: 2] = Keyword.new(%{a: 1, b: 2}) |> Enum.sort()
    [:a, :b, :a] = Keyword.keys(a: 1, b: 2, a: 3)
    [] = Keyword.keys([])
    [1, 2, 3] = Keyword.values(a: 1, b: 2, a: 3)
    [a: 1] = Keyword.to_list(a: 1)
    [b: 2] = Keyword.drop([a: 1, b: 2, a: 3], [:a])
    [a: 1, b: 2] = Keyword.drop([a: 1, b: 2], [:c])
    [a: 2, b: 2] = Keyword.update([a: 1, b: 2, a: 3], :a, 13, fn v -> v * 2 end)
    [a: 1, b: 11] = Keyword.update([a: 1], :b, 11, fn v -> v * 2 end)
    [a: 2] = Keyword.update!([a: 1], :a, fn v -> v * 2 end)
    %KeyError{key: :b, term: [a: 1]} = catch_error(fn -> Keyword.update!([a: 1], :b, & &1) end)

    :ok
  end

  defp catch_error(fun) do
    try do
      fun.()
      :no_error
    rescue
      e -> e
    end
  end

  defp test_exception() do
    ex1 =
      try do
        raise "This is a test"
      rescue
        e -> e
      end

    %RuntimeError{message: "This is a test"} = ex1

    # We are about to call the undefined :undef module, on purpose.
    IO.puts("Any warnings about undef.beam are expected and to be ignored.")

    ex2 =
      try do
        :undef.ined(1, 2)
      rescue
        e -> e
      end

    # TODO: match for arity: 2, function: :ined, module: :undef
    %UndefinedFunctionError{} = ex2

    ex3 =
      try do
        fact(5) + fact(-2)
      rescue
        e -> e
      end

    %ArithmeticError{} = ex3

    ex4 =
      try do
        :erlang.integer_to_list(fact(-2))
      rescue
        e -> e
      end

    %ArgumentError{} = ex4

    ex5 =
      try do
        a = fact(-1)
        b = fact(3)
        ^a = b
      rescue
        e -> e
      end

    %MatchError{} = ex5

    :ok
  end

  defp test_map_field() do
    map = a_map()
    1 = map.a

    # Both receivers are hidden from the type checker, which reports the
    # deprecated spelling with parentheses and a missing key at compile time.
    1 = as_term(map).a()

    %KeyError{key: :b, term: %{a: 1}} =
      try do
        as_term(map).b
      rescue
        e -> e
      end

    :ok = test_non_map_dot()

    # The answers themselves, which every version reaches the same way.
    {:ok, %{}} = :elixir_erl_pass.no_parens_remote(:maps, :new)
    {:error, {:badmap, nil}} = :elixir_erl_pass.no_parens_remote(nil, :a)
    {:error, {:badmap, false}} = :elixir_erl_pass.no_parens_remote(false, :a)
    {:error, {:badmap, true}} = :elixir_erl_pass.no_parens_remote(true, :a)
    {:error, {:badmap, {:tuple, 1}}} = :elixir_erl_pass.no_parens_remote({:tuple, 1}, :a)
    {:error, {:badkey, :b, %{a: 1}}} = :elixir_erl_pass.no_parens_remote(map, :b)

    :ok
  end

  # Elixir 1.19 is the first version whose generated code raises what
  # no_parens_remote/2 answers. Before it the answer is discarded and a badkey
  # of the caller's own raised instead, whatever the term was.
  if Version.match?(System.version(), ">= 1.19.0") do
    defp test_non_map_dot() do
      %BadMapError{term: {:tuple, 1}} = dot_a(a_tuple())
      %BadMapError{term: nil} = dot_a(a_nil())
      :ok
    end
  else
    defp test_non_map_dot() do
      %KeyError{key: :a, term: {:tuple, 1}} = dot_a(a_tuple())
      %KeyError{key: :a, term: nil} = dot_a(a_nil())
      :ok
    end
  end

  defp dot_a(term) do
    try do
      as_term(term).a
    rescue
      e -> e
    end
  end

  defp as_term(term), do: :erlang.element(1, {term})

  defp a_map(), do: %{a: 1}

  defp a_tuple(), do: {:tuple, 1}

  defp a_nil(), do: nil

  def test_chars_protocol() do
    "" = String.Chars.to_string(nil)
    "hello" = String.Chars.to_string(:hello)
    "hellø" = String.Chars.to_string(:hellø)
    "123" = String.Chars.to_string(123)
    "1.0" = String.Chars.to_string(1.0)
    "abc" = String.Chars.to_string(~c"abc")
    "test" = String.Chars.to_string("test")
    :ok
  end

  def test_inspect() do
    "true" = inspect(true)
    "false" = inspect(false)
    "nil" = inspect(nil)

    ":test" = inspect(:test)
    ":アトム" = inspect(:アトム)
    "Test" = inspect(Test)

    "5" = inspect(5)
    "5.0" = inspect(5.0)

    ~s[""] = inspect("")
    ~s["hello"] = inspect("hello")
    ~s["アトム"] = inspect("アトム")

    "<<10>>" = inspect("\n")
    "<<0, 1, 2, 3>>" = inspect(<<0, 1, 2, 3>>)
    "<<195, 168, 0>>" = inspect(<<195, 168, 0>>)

    "[]" = inspect([])
    "[0]" = inspect([0])
    "[9, 10]" = inspect([9, 10])
    ~s(["test"]) = inspect(["test"])
    "'hello'" = inspect(~c"hello")
    "[127]" = inspect([127])
    "[104, 101, 108, 108, 248]" = inspect(~c"hellø")

    ~s([5 | "hello"]) = inspect([5 | "hello"])

    "{}" = inspect({})
    "{1, 2}" = inspect({1, 2})
    "{:test, 1}" = inspect({:test, 1})

    "%{}" = inspect(%{})
    either("%{a: 1, b: 2}", "%{b: 2, a: 1}", inspect(%{a: 1, b: 2}))
    either(~s[%{"a" => 1, "b" => 2}], ~s[%{"b" => 2, "a" => 1}], inspect(%{"a" => 1, "b" => 2}))

    # TODO: structs are not yet supported
    # either(
    #   ~s[%#{__MODULE__}{field1: nil, field2: 42}],
    #   ~s[%#{__MODULE__}{field2: 42, field1: nil}],
    #   inspect(%__MODULE__{})
    # )

    :ok
  end

  def test_supervisor do
    # https://github.com/elixir-lang/elixir/blob/v1.17/lib/elixir/test/elixir/supervisor_test.exs

    # test "start_link/3 with local"
    {:ok, pid} = Supervisor.start_link([], strategy: :one_for_one, name: :my_sup)

    true = Supervisor.which_children(:my_sup) == []
    Supervisor.stop(pid)

    # test "start_link/2"
    children = [{SupervisorTest.Stack, {[:hello], [name: :dyn_stack]}}]
    {:ok, pid} = Supervisor.start_link(children, strategy: :one_for_one)

    wait_until_registered(:dyn_stack)
    true = GenServer.call(:dyn_stack, :pop) == :hello
    true = GenServer.call(:dyn_stack, :stop) == :ok

    wait_until_registered(:dyn_stack)
    true = GenServer.call(:dyn_stack, :pop) == :hello
    Supervisor.stop(pid)

    # test "start_link/2 with old and new specs"
    children = [
      {SupervisorTest.Stack, {[:hello], []}},
      {:old_stack, {SupervisorTest.Stack, :start_link, [{[:hello], []}]}, :permanent, 5000,
       :worker, [SupervisorTest.Stack]}
    ]

    {:ok, pid} = Supervisor.start_link(children, strategy: :one_for_one)
    Supervisor.stop(pid)

    # test "start_link/3"
    {:ok, pid} = Supervisor.start_link(SupervisorTest.Stack.Sup, {[:hello], [name: :stat_stack]})
    wait_until_registered(:stat_stack)
    true = GenServer.call(:stat_stack, :pop) == :hello
    Supervisor.stop(pid)

    # test "with invalid child spec"
    # do_check_childspec not available atomvm supervisor.erl
    # {:ok, pid} = Supervisor.start_link([], strategy: :one_for_one)

    # true = Supervisor.start_child(pid, %{}) == {:error, :missing_id}
    # true = Supervisor.start_child(pid, {1, 2, 3, 4, 5, 6}) == {:error, {:invalid_mfa, 2}}

    # true =
    #   Supervisor.start_child(pid, %{id: 1, start: {Task, :foo, :bar}}) ==
    #     {:error, {:invalid_mfa, {Task, :foo, :bar}}}

    # true =
    #   Supervisor.start_child(pid, %{id: 1, start: {Task, :foo, [:bar]}, shutdown: -1}) ==
    #     {:error, {:invalid_shutdown, -1}}

    # test "child life cycle"
    {:ok, pid} = Supervisor.start_link([], strategy: :one_for_one)

    true = Supervisor.which_children(pid) == []
    true = Supervisor.count_children(pid) == %{specs: 0, active: 0, supervisors: 0, workers: 0}

    child_spec = Supervisor.child_spec({SupervisorTest.Stack, {[:hello], []}}, [])
    {:ok, stack} = Supervisor.start_child(pid, child_spec)
    true = GenServer.call(stack, :pop) == :hello

    true =
      Supervisor.which_children(pid) ==
        [{SupervisorTest.Stack, stack, :worker, [SupervisorTest.Stack]}]

    true = Supervisor.count_children(pid) == %{specs: 1, active: 1, supervisors: 0, workers: 1}

    true = Supervisor.delete_child(pid, SupervisorTest.Stack) == {:error, :running}
    true = Supervisor.terminate_child(pid, SupervisorTest.Stack) == :ok

    {:ok, stack} = Supervisor.restart_child(pid, SupervisorTest.Stack)
    true = GenServer.call(stack, :pop) == :hello

    true = Supervisor.terminate_child(pid, SupervisorTest.Stack) == :ok
    true = Supervisor.delete_child(pid, SupervisorTest.Stack) == :ok
    Supervisor.stop(pid)

    :ok
  end

  def test_gen_server do
    # Tests are from:
    # https://github.com/elixir-lang/elixir/blob/v1.17/lib/elixir/test/elixir/gen_server_test.exs

    # test "generates child_spec/1"
    true =
      GenServerTest.Stack.child_spec([:hello]) == %{
        id: GenServerTest.Stack,
        start: {GenServerTest.Stack, :start_link, [[:hello]]}
      }

    true =
      GenServerTest.CustomStack.child_spec([:hello]) == %{
        id: :id,
        restart: :temporary,
        shutdown: :infinity,
        start: {:foo, :bar, []}
      }

    # test "start_link/3 with local"
    {:ok, pid} = GenServer.start_link(GenServerTest.Stack, [:hello], name: :stack)
    true = GenServer.call(:stack, :pop) == :hello
    :ok = GenServer.stop(pid)

    # test "start_link/2, call/2 and cast/2"
    {:ok, pid} = GenServer.start_link(GenServerTest.Stack, [:hello])

    {:links, links} = Process.info(self(), :links)
    true = pid in links

    true = GenServer.call(pid, :pop) == :hello
    true = GenServer.cast(pid, {:push, :world}) == :ok
    :timer.sleep(500)
    true = GenServer.call(pid, :pop) == :world
    :timer.sleep(50)
    true = GenServer.stop(pid) == :ok

    # true = GenServer.cast({:global, :foo}, {:push, :world}) == :ok
    # true = GenServer.cast({:via, :foo, :bar}, {:push, :world}) == :ok
    true = GenServer.cast(:foo, {:push, :world}) == :ok

    {:ok, pid} = GenServer.start_link(GenServerTest.Stack, [:hello], name: nil)

    true = Process.info(pid, :registered_name) == {:registered_name, []}
    true = GenServer.stop(pid) == :ok

    # test "start/2"
    {:ok, pid} = GenServer.start(GenServerTest.Stack, [:hello])
    {:links, links} = Process.info(self(), :links)
    false = pid in links
    GenServer.stop(pid)

    # test "whereis/1"
    name = :whereis_server

    {:ok, pid} = GenServer.start_link(GenServerTest.Stack, [], name: name)
    true = GenServer.whereis(name) == pid

    true = GenServer.whereis({name, node()}) == pid

    true = GenServer.whereis({name, :another_node}) == {name, :another_node}
    true = GenServer.whereis(pid) == pid
    true = GenServer.whereis(:whereis_bad_server) == nil

    true = GenServer.stop(pid, :normal) == :ok

    # {:ok, pid} = GenServer.start_link(GenServerTest.Stack, [], name: {:global, name})
    # true = GenServer.whereis({:global, name}) == pid
    # true = GenServer.whereis({:global, :whereis_bad_server}) == nil
    # true = GenServer.whereis({:via, :global, name}) == pid
    # true = GenServer.whereis({:via, :global, :whereis_bad_server}) == nil

    # test "stop/3", %{test: name}
    name = :test
    {:ok, pid} = GenServer.start(GenServerTest.Stack, [])
    true = GenServer.stop(pid, :normal) == :ok

    {:ok, _} = GenServer.start(GenServerTest.Stack, [], name: name)
    true = GenServer.stop(name, :normal) == :ok

    :ok
  end

  defp fact(n) when n < 0, do: :test
  defp fact(0), do: 1
  defp fact(n), do: fact(n - 1) * n

  def either(a, b, value) do
    case value do
      ^a -> a
      ^b -> b
    end
  end

  defp wait_until_registered(name) do
    unless Process.whereis(name) do
      wait_until_registered(name)
    end
  end

  def test_base() do
    # encode64/decode64

    # Encode
    "SGVsbG8=" = Base.encode64("Hello")
    "SGVsbG8" = Base.encode64("Hello", padding: false)

    # Decode
    {:ok, "Hello"} = Base.decode64("SGVsbG8=")
    {:ok, "Hello"} = Base.decode64("SGVsbG8=", padding: false)
    {:ok, "Hello"} = Base.decode64("SGVsbG8", padding: false)
    "Hello" = Base.decode64!("SGVsbG8=")

    # Missing padding
    :error = Base.decode64("SGVsbG8")
    # Just 1 byte: not allowed
    :error = Base.decode64("A", padding: false)
    # Invalid
    :error = Base.decode64("^^^", padding: false)
    # Spaces are not allowed
    :error = Base.decode64("SGV sbG8=")

    :exp_err =
      try do
        Base.decode64!("^^^", padding: false)
      rescue
        ArgumentError -> :exp_err
      end

    # url_encode64/url_decode64

    # Encode
    "-vv8_f7_AA==" = Base.url_encode64(<<250, 251, 252, 253, 254, 255, 0>>)
    "-vv8_f7_AA" = Base.url_encode64(<<250, 251, 252, 253, 254, 255, 0>>, padding: false)

    # Decode
    {:ok, <<250, 251, 252, 253, 254, 255, 0>>} = Base.url_decode64("-vv8_f7_AA==")
    {:ok, <<250, 251, 252, 253, 254, 255, 0>>} = Base.url_decode64("-vv8_f7_AA==", padding: false)
    {:ok, <<250, 251, 252, 253, 254, 255, 0>>} = Base.url_decode64("-vv8_f7_AA", padding: false)
    <<250, 251, 252, 253, 254, 255, 0>> = Base.url_decode64!("-vv8_f7_AA==")

    # Missing padding
    :error = Base.url_decode64("-vv8_f7_AA")
    # Just 1 byte: not allowed
    :error = Base.url_decode64("A", padding: false)
    # Invalid
    :error = Base.url_decode64("^^^", padding: false)
    # Spaces are not allowed
    :error = Base.url_decode64("-vv8_  f7_AA==")

    :exp_err =
      try do
        Base.url_decode64!("^^^", padding: false)
      rescue
        ArgumentError -> :exp_err
      end

    :ok
  end

  defp test_json() do
    {:ok, nil} = JSON.decode("null")
    {:ok, true} = JSON.decode("true")
    {:ok, false} = JSON.decode("false")
    {:ok, 42} = JSON.decode("42")
    {:ok, 3.14} = JSON.decode("3.14")
    {:ok, "hello"} = JSON.decode(~s("hello"))
    {:ok, [1, 2, 3]} = JSON.decode("[1,2,3]")
    {:ok, %{"a" => 1}} = JSON.decode(~s({"a":1}))

    {:ok, [nil, true, false]} = JSON.decode("[null, true, false]")

    {:ok, %{"coord" => %{"lat" => 37.0198}}} =
      JSON.decode(~s({"coord": {"lat": 37.0198}}))

    {:error, {:unexpected_end, _}} = JSON.decode("")
    {:error, {:invalid_byte, _, _}} = JSON.decode("x")
    {:error, {:invalid_byte, _, _}} = JSON.decode("[1] extra")

    {nil, :ok, ""} = JSON.decode("null", :ok, [])
    {:none, :ok, ""} = JSON.decode("null", :ok, null: :none)

    decoders = [
      object_start: fn _ -> [] end,
      object_push: fn k, v, acc -> [{k, v} | acc] end,
      object_finish: fn acc, old_acc -> {Enum.reverse(acc), old_acc} end
    ]

    {[{"a", 1}, {"b", 2}], :ok, ""} = JSON.decode(~s({"a":1,"b":2}), :ok, decoders)

    42 = JSON.decode!("42")
    [1, nil, "test"] = JSON.decode!("[1,null,\"test\"]")

    :got_error =
      try do
        JSON.decode!("")
      rescue
        _e in [JSON.DecodeError] -> :got_error
      end

    :got_error =
      try do
        JSON.decode!("x")
      rescue
        _e in [JSON.DecodeError] -> :got_error
      end

    "null" = JSON.encode!(nil)
    "true" = JSON.encode!(true)
    "false" = JSON.encode!(false)
    "42" = JSON.encode!(42)
    "-1" = JSON.encode!(-1)
    ~s("hello") = JSON.encode!("hello")
    ~s("hello\\nworld") = JSON.encode!("hello\nworld")

    ~s("hello") = JSON.encode!(:hello)

    "[]" = JSON.encode!([])
    "[1,2,3]" = JSON.encode!([1, 2, 3])
    ~s([1,"two",true,null]) = JSON.encode!([1, "two", true, nil])

    "{}" = JSON.encode!(%{})
    decoded = JSON.decode!(JSON.encode!(%{"a" => 1, "b" => 2}))
    1 = decoded["a"]
    2 = decoded["b"]

    atom_decoded = JSON.decode!(JSON.encode!(%{foo: 1, bar: 2}))
    1 = atom_decoded["foo"]
    2 = atom_decoded["bar"]

    nested = %{"a" => [1, %{"b" => true}]}
    ^nested = JSON.decode!(JSON.encode!(nested))

    iodata = JSON.encode_to_iodata!([1, 2, 3])
    "[1,2,3]" = IO.iodata_to_binary(iodata)

    terms = [42, -1, 3.14, true, false, nil, "hello", "", [], [1, 2, 3], %{}, %{"k" => "v"}]

    :ok =
      Enum.each(terms, fn term ->
        ^term = JSON.decode!(JSON.encode!(term))
      end)

    :ok
  end
end
