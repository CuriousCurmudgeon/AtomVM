#
# This file is part of elixir-lang.
#
# Copyright 2012-2019 Elixir Contributors
# https://github.com/elixir-lang/elixir/blob/v1.11.4/lib/elixir/lib/map.ex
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
# SPDX-License-Identifier: Apache-2.0
#

defmodule Map do
  # This avoids crashing the compiler at build time
  @compile {:autoload, false}

  @type key :: any
  @type value :: any
  @type default :: any

  @doc """
  Returns a new empty map.
  """
  @spec new() :: map
  def new(), do: %{}

  @doc """
  Creates a map from an `enumerable` of key-value pairs.
  """
  @spec new(Enumerable.t()) :: map
  def new(list) when is_list(list), do: :maps.from_list(list)
  def new(%_{} = struct), do: new_from_enum(struct, fn x -> x end)
  def new(%{} = map), do: map
  def new(enumerable), do: new_from_enum(enumerable, fn x -> x end)

  @doc """
  Creates a map from an `enumerable` via the given `transform` function,
  which must return `{key, value}` tuples.

  ## Examples

      iex> Map.new([:a, :b], fn x -> {x, x} end)
      %{a: :a, b: :b}

  """
  @spec new(Enumerable.t(), (term -> {key, value})) :: map
  def new(enumerable, transform) when is_function(transform, 1) do
    new_from_enum(enumerable, transform)
  end

  defp new_from_enum(enumerable, transform) do
    Enum.reduce(enumerable, %{}, fn item, acc ->
      {key, value} = transform.(item)
      :maps.put(key, value, acc)
    end)
  end

  @doc """
  Builds a map from the given `keys` and the fixed `value`.

  Inlined by the compiler.
  """
  @spec from_keys([key], value) :: map
  defdelegate from_keys(keys, value), to: :maps

  @doc """
  Returns all keys from `map`.

  Inlined by the compiler.
  """
  @spec keys(map) :: [key]
  defdelegate keys(map), to: :maps

  @doc """
  Returns all values from `map`.

  Inlined by the compiler.
  """
  @spec values(map) :: [value]
  defdelegate values(map), to: :maps

  @doc """
  Converts `map` to a list of `{key, value}` tuples.

  Inlined by the compiler.
  """
  @spec to_list(map) :: [{key, value}]
  defdelegate to_list(map), to: :maps

  def has_key?(map, key), do: :maps.is_key(key, map)

  def fetch(map, key), do: :maps.find(key, map)

  def fetch!(map, key) do
    :maps.get(key, map)
  end

  def get(map, key, default \\ nil) do
    case map do
      %{^key => value} ->
        value

      %{} ->
        default

      other ->
        :erlang.error({:badmap, other}, [map, key, default])
    end
  end

  def put(map, key, value) do
    :maps.put(key, value, map)
  end

  def delete(map, key), do: :maps.remove(key, map)

  @doc """
  Merges two maps into one. Keys in `map2` override keys in `map1`.

  Inlined by the compiler.
  """
  @spec merge(map, map) :: map
  defdelegate merge(map1, map2), to: :maps

  @doc """
  Merges two maps into one, resolving conflicts through the given `fun`,
  invoked as `fun.(key, value1, value2)`.

  ## Examples

      iex> Map.merge(%{a: 1, b: 2}, %{a: 3, d: 4}, fn _k, v1, v2 -> v1 + v2 end)
      %{a: 4, b: 2, d: 4}

  """
  @spec merge(map, map, (key, value, value -> value)) :: map
  def merge(map1, map2, fun) when is_function(fun, 3) do
    :maps.merge_with(fun, map1, map2)
  end

  @doc """
  Intersects two maps, returning a map with the keys present in both and the
  values from `map2`.

  Inlined by the compiler.
  """
  @spec intersect(map, map) :: map
  defdelegate intersect(map1, map2), to: :maps

  @doc """
  Intersects two maps, resolving the values through `fun`, invoked as
  `fun.(key, value1, value2)`.
  """
  @spec intersect(map, map, (key, value, value -> value)) :: map
  def intersect(map1, map2, fun) when is_function(fun, 3) do
    :maps.intersect_with(fun, map1, map2)
  end

  @doc """
  Puts the given `value` under `key` unless `key` is already present.
  """
  @spec put_new(map, key, value) :: map
  def put_new(map, key, value) do
    case map do
      %{^key => _} -> map
      %{} -> :maps.put(key, value, map)
      other -> :erlang.error({:badmap, other})
    end
  end

  @doc """
  Evaluates `fun` and puts the result under `key` unless `key` is already
  present.
  """
  @spec put_new_lazy(map, key, (-> value)) :: map
  def put_new_lazy(map, key, fun) when is_function(fun, 0) do
    case map do
      %{^key => _} -> map
      %{} -> :maps.put(key, fun.(), map)
      other -> :erlang.error({:badmap, other})
    end
  end

  @doc """
  Gets the value for `key`, or the result of `fun` if `key` is not present.
  """
  @spec get_lazy(map, key, (-> value)) :: value
  def get_lazy(map, key, fun) when is_function(fun, 0) do
    case map do
      %{^key => value} -> value
      %{} -> fun.()
      other -> :erlang.error({:badmap, other}, [map, key, fun])
    end
  end

  @doc """
  Updates `key` with the given `fun`, or puts `default` if `key` is not
  present.

  ## Examples

      iex> Map.update(%{a: 1}, :a, 13, fn v -> v * 2 end)
      %{a: 2}
      iex> Map.update(%{a: 1}, :b, 11, fn v -> v * 2 end)
      %{a: 1, b: 11}

  """
  @spec update(map, key, default :: value, (value -> value)) :: map
  def update(map, key, default, fun) when is_function(fun, 1) do
    case map do
      %{^key => value} -> %{map | key => fun.(value)}
      %{} -> :maps.put(key, default, map)
      other -> :erlang.error({:badmap, other}, [map, key, default, fun])
    end
  end

  @doc """
  Updates `key` with the given `fun`, raising `KeyError` if `key` is not
  present.
  """
  @spec update!(map, key, (value -> value)) :: map
  def update!(map, key, fun) when is_function(fun, 1) do
    case map do
      %{^key => value} -> %{map | key => fun.(value)}
      %{} -> raise KeyError, key: key, term: map
      other -> :erlang.error({:badmap, other}, [map, key, fun])
    end
  end

  @doc """
  Removes `key` from `map` and returns its value along with the updated map,
  or `{default, map}` if `key` is not present.

  ## Examples

      iex> Map.pop(%{a: 1}, :a)
      {1, %{}}
      iex> Map.pop(%{a: 1}, :b, 3)
      {3, %{a: 1}}

  """
  @spec pop(map, key, default) :: {value, map}
  def pop(map, key, default \\ nil) do
    case map do
      %{^key => value} -> {value, :maps.remove(key, map)}
      %{} -> {default, map}
      other -> :erlang.error({:badmap, other}, [map, key, default])
    end
  end

  @doc """
  Removes `key` from `map` and returns its value along with the updated map,
  raising `KeyError` if `key` is not present.
  """
  @spec pop!(map, key) :: {value, map}
  def pop!(map, key) do
    case map do
      %{^key => value} -> {value, :maps.remove(key, map)}
      %{} -> raise KeyError, key: key, term: map
      other -> :erlang.error({:badmap, other}, [map, key])
    end
  end

  @doc """
  Returns a new map with only the given `keys` that are present in `map`.
  """
  @spec take(map, [key]) :: map
  def take(map, keys) when is_map(map) do
    Enum.reduce(keys, %{}, fn key, acc ->
      case map do
        %{^key => value} -> :maps.put(key, value, acc)
        %{} -> acc
      end
    end)
  end

  def take(non_map, keys), do: :erlang.error({:badmap, non_map}, [non_map, keys])

  @doc """
  Drops the given `keys` from `map`.
  """
  @spec drop(map, [key]) :: map
  def drop(map, keys) when is_map(map) do
    Enum.reduce(keys, map, fn key, acc -> :maps.remove(key, acc) end)
  end

  def drop(non_map, keys), do: :erlang.error({:badmap, non_map}, [non_map, keys])

  @doc """
  Splits `map` into two maps: one with the given `keys` and one with the rest.

  ## Examples

      iex> Map.split(%{a: 1, b: 2, c: 3}, [:a, :c, :e])
      {%{a: 1, c: 3}, %{b: 2}}

  """
  @spec split(map, [key]) :: {map, map}
  def split(map, keys) when is_map(map) do
    Enum.reduce(keys, {%{}, map}, fn key, {inc, exc} = acc ->
      case exc do
        %{^key => value} -> {:maps.put(key, value, inc), :maps.remove(key, exc)}
        %{} -> acc
      end
    end)
  end

  def split(non_map, keys), do: :erlang.error({:badmap, non_map}, [non_map, keys])

  @doc """
  Splits `map` into two maps according to `fun`, which receives each
  `{key, value}` pair. The first map holds the pairs for which `fun` returned
  a truthy value.
  """
  @spec split_with(map, ({key, value} -> as_boolean(term))) :: {map, map}
  def split_with(map, fun) when is_map(map) and is_function(fun, 1) do
    :maps.fold(
      fn key, value, {while_true, while_false} ->
        if fun.({key, value}) do
          {:maps.put(key, value, while_true), while_false}
        else
          {while_true, :maps.put(key, value, while_false)}
        end
      end,
      {%{}, %{}},
      map
    )
  end

  @doc """
  Returns a map containing only the pairs for which `fun` returns a truthy
  value. `fun` receives each `{key, value}` pair.
  """
  @spec filter(map, ({key, value} -> as_boolean(term))) :: map
  def filter(map, fun) when is_map(map) and is_function(fun, 1) do
    :maps.filter(fn key, value -> if fun.({key, value}), do: true, else: false end, map)
  end

  @doc """
  Returns a map without the pairs for which `fun` returns a truthy value.
  `fun` receives each `{key, value}` pair.
  """
  @spec reject(map, ({key, value} -> as_boolean(term))) :: map
  def reject(map, fun) when is_map(map) and is_function(fun, 1) do
    :maps.filter(fn key, value -> if fun.({key, value}), do: false, else: true end, map)
  end

  def from_struct(struct) when is_atom(struct) do
    delete(struct.__struct__(), :__struct__)
  end

  def from_struct(%_{} = struct) do
    delete(struct, :__struct__)
  end

  def equal?(%{} = map1, %{} = map2), do: map1 === map2
  def equal?(%{} = map1, map2), do: :erlang.error({:badmap, map2}, [map1, map2])
  def equal?(term, other), do: :erlang.error({:badmap, term}, [term, other])

  @doc """
  Puts a value under `key` only if the `key` already exists in `map`.

  ## Examples

      iex> Map.replace(%{a: 1, b: 2}, :a, 3)
      %{a: 3, b: 2}

      iex> Map.replace(%{a: 1}, :b, 2)
      %{a: 1}

  """
  @doc since: "1.11.0"
  @spec replace(map, key, value) :: map
  def replace(map, key, value) do
    case map do
      %{^key => _value} ->
        %{map | key => value}

      %{} ->
        map

      other ->
        :erlang.error({:badmap, other})
    end
  end

  @doc """
  Puts a value under `key` only if the `key` already exists in `map`.

  If `key` is not present in `map`, a `KeyError` exception is raised.

  Inlined by the compiler.

  ## Examples

      iex> Map.replace!(%{a: 1, b: 2}, :a, 3)
      %{a: 3, b: 2}

      iex> Map.replace!(%{a: 1}, :b, 2)
      ** (KeyError) key :b not found in: %{a: 1}

  """
  @doc since: "1.5.0"
  @spec replace!(map, key, value) :: map
  def replace!(map, key, value) do
    :maps.update(key, value, map)
  end

  @doc """
  Replaces the value under `key` with the result of `fun`, only if `key`
  already exists in `map`.
  """
  @spec replace_lazy(map, key, (value -> value)) :: map
  def replace_lazy(map, key, fun) when is_function(fun, 1) do
    case map do
      %{^key => value} -> %{map | key => fun.(value)}
      %{} -> map
      other -> :erlang.error({:badmap, other}, [map, key, fun])
    end
  end
end
