# This file based on elixir-lang Integer module.
#
# Copyright 2012-2022 Elixir Contributors
# https://github.com/elixir-lang/elixir/commits/v1.14.3/lib/elixir/lib/integer.ex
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

defmodule Integer do
  @compile {:autoload, false}
  @moduledoc """
  This module provides functions for working with integers.
  This is not a full implementation of the Elixir Integer module.
  """

  import Bitwise

  defguard is_odd(integer) when is_integer(integer) and (integer &&& 1) == 1

  defguard is_even(integer) when is_integer(integer) and (integer &&& 1) == 0

  def floor_div(dividend, divisor) do
    if dividend * divisor < 0 and rem(dividend, divisor) != 0 do
      div(dividend, divisor) - 1
    else
      div(dividend, divisor)
    end
  end

  def gcd(integer1, integer2) when is_integer(integer1) and is_integer(integer2) do
    gcd_positive(abs(integer1), abs(integer2))
  end

  defp gcd_positive(0, integer2), do: integer2
  defp gcd_positive(integer1, 0), do: integer1
  defp gcd_positive(integer1, integer2), do: gcd_positive(integer2, rem(integer1, integer2))

  def mod(dividend, divisor) do
    remainder = rem(dividend, divisor)

    if remainder * divisor < 0 do
      remainder + divisor
    else
      remainder
    end
  end

  def to_charlist(integer, base \\ 10) do
    :erlang.integer_to_list(integer, base)
  end

  def to_string(integer, base \\ 10) do
    :erlang.integer_to_binary(integer, base)
  end

  @doc """
  Returns the ordered digits for the given `integer`, in the given `base`.

  ## Examples

      iex> Integer.digits(123)
      [1, 2, 3]
      iex> Integer.digits(-170, 2)
      [-1, 0, -1, 0, -1, 0, -1, 0]

  """
  @spec digits(integer, pos_integer) :: [integer, ...]
  def digits(integer, base \\ 10)
      when is_integer(integer) and is_integer(base) and base >= 2 do
    case integer do
      0 -> [0]
      _integer -> digits(integer, base, [])
    end
  end

  defp digits(0, _base, acc), do: acc

  defp digits(integer, base, acc),
    do: digits(div(integer, base), base, [rem(integer, base) | acc])

  @doc """
  Returns the integer represented by the ordered `digits`, in the given
  `base`.

  ## Examples

      iex> Integer.undigits([1, 2, 3])
      123
      iex> Integer.undigits([1, 4], 16)
      20

  """
  @spec undigits([integer], pos_integer) :: integer
  def undigits(digits, base \\ 10) when is_list(digits) and is_integer(base) and base >= 2 do
    undigits(digits, base, 0)
  end

  defp undigits([], _base, acc), do: acc

  defp undigits([digit | _], base, _)
       when is_integer(digit) and (digit >= base or digit <= -base),
       do: raise(ArgumentError, "invalid digit #{digit} in base #{base}")

  defp undigits([digit | tail], base, acc) when is_integer(digit),
    do: undigits(tail, base, acc * base + digit)

  @doc """
  Parses a text representation of an integer in the given `base`.

  Returns `{integer, remainder_of_binary}` on success, `:error` otherwise.

  ## Examples

      iex> Integer.parse("34")
      {34, ""}
      iex> Integer.parse("34.5")
      {34, ".5"}
      iex> Integer.parse("-ff rest", 16)
      {-255, " rest"}
      iex> Integer.parse("three")
      :error

  """
  @spec parse(binary, 2..36) :: {integer, binary} | :error
  def parse(binary, base \\ 10)

  def parse(_binary, base) when not (is_integer(base) and base >= 2 and base <= 36) do
    raise ArgumentError, "invalid base #{inspect(base)}"
  end

  def parse(binary, base) when is_binary(binary) do
    case count_digits(binary, base) do
      0 ->
        :error

      count ->
        {digits, rest} = :erlang.split_binary(binary, count)
        {:erlang.binary_to_integer(digits, base), rest}
    end
  end

  defp count_digits(<<sign, rest::binary>>, base) when sign == ?+ or sign == ?- do
    case count_digits(rest, base, 0) do
      0 -> 0
      count -> count + 1
    end
  end

  defp count_digits(binary, base), do: count_digits(binary, base, 0)

  defp count_digits(<<char, rest::binary>>, base, count) do
    if digit_value(char) < base, do: count_digits(rest, base, count + 1), else: count
  end

  defp count_digits(<<>>, _base, count), do: count

  defp digit_value(char) when char in ?0..?9, do: char - ?0
  defp digit_value(char) when char in ?A..?Z, do: char - ?A + 10
  defp digit_value(char) when char in ?a..?z, do: char - ?a + 10
  defp digit_value(_char), do: 36

  @doc since: "1.12.0"
  @spec extended_gcd(integer, integer) :: {non_neg_integer, integer, integer}
  def extended_gcd(0, 0), do: {0, 0, 0}
  def extended_gcd(0, b), do: {b, 0, 1}
  def extended_gcd(a, 0), do: {a, 1, 0}

  def extended_gcd(integer1, integer2) when is_integer(integer1) and is_integer(integer2) do
    extended_gcd(integer2, integer1, 0, 1, 1, 0)
  end

  defp extended_gcd(r1, r0, s1, s0, t1, t0) do
    div = div(r0, r1)

    case r0 - div * r1 do
      0 when r1 > 0 -> {r1, s1, t1}
      0 when r1 < 0 -> {-r1, -s1, -t1}
      r2 -> extended_gcd(r2, r1, s0 - div * s1, s1, t0 - div * t1, t1)
    end
  end
end
