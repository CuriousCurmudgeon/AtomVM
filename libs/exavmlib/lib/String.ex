#
# This file is part of AtomVM.
#
# Copyright 2026 Brian Meeker <brian@brianmeeker.me>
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

defmodule String do
  @moduledoc """
  Functions for working with UTF-8 encoded strings (binaries).

  This is a reduced version of Elixir's `String` module, sized for
  microcontrollers. It does not ship the Unicode database, which leads to
  the following differences:

    * functions documented as working on graphemes in Elixir, such as
      `length/1`, `slice/2`, `at/2`, `reverse/1` or `pad_leading/3`, work on
      codepoints instead, so a character followed by combining marks or an
      emoji sequence counts as several characters. `graphemes/1` is an alias
      of `codepoints/1`.

    * `upcase/2`, `downcase/2` and `capitalize/2` only convert ASCII letters
      and leave any other character unchanged, whatever the mode.

  Bytes that are not valid UTF-8 are handled as one character each.
  """

  # This avoids crashing the compiler at build time
  @compile {:autoload, false}

  import Kernel, except: [length: 1, to_charlist: 1]

  @type t :: binary
  @type codepoint :: t
  @type grapheme :: t
  @type pattern :: t | [nonempty_binary]

  # Unicode White_Space characters
  defguardp is_whitespace(cp)
            when cp in 0x09..0x0D or cp == 0x20 or cp == 0x85 or cp == 0xA0 or cp == 0x1680 or
                   cp in 0x2000..0x200A or cp == 0x2028 or cp == 0x2029 or cp == 0x202F or
                   cp == 0x205F or cp == 0x3000

  # White_Space characters other than the non-breaking ones
  defguardp is_breaking_whitespace(cp)
            when is_whitespace(cp) and cp != 0xA0 and cp != 0x2007 and cp != 0x202F

  ## Length and codepoints

  @doc """
  Returns the number of codepoints in a UTF-8 string.

  Unlike Elixir, this counts codepoints, not graphemes.

  ## Examples

      iex> String.length("elixir")
      6
      iex> String.length("héllo")
      5

  """
  @spec length(t) :: non_neg_integer
  def length(string) when is_binary(string), do: length(string, 0)

  defp length(<<_::utf8, rest::binary>>, count), do: length(rest, count + 1)
  defp length(<<_, rest::binary>>, count), do: length(rest, count + 1)
  defp length(<<>>, count), do: count

  @doc """
  Returns a list of the codepoints in `string`, each as a string.

  ## Examples

      iex> String.codepoints("héllo")
      ["h", "é", "l", "l", "o"]

  """
  @spec codepoints(t) :: [codepoint]
  def codepoints(string) when is_binary(string), do: do_codepoints(string)

  defp do_codepoints(<<cp::utf8, rest::binary>>), do: [<<cp::utf8>> | do_codepoints(rest)]
  defp do_codepoints(<<byte, rest::binary>>), do: [<<byte>> | do_codepoints(rest)]
  defp do_codepoints(<<>>), do: []

  @doc """
  Same as `codepoints/1`: grapheme clusters are not supported.
  """
  @spec graphemes(t) :: [grapheme]
  def graphemes(string) when is_binary(string), do: do_codepoints(string)

  @doc """
  Returns the next codepoint in `string` and the rest of the string, or
  `nil` if `string` is empty.

  ## Examples

      iex> String.next_codepoint("olá")
      {"o", "lá"}

  """
  @spec next_codepoint(t) :: {codepoint, t} | nil
  def next_codepoint(<<cp::utf8, rest::binary>>), do: {<<cp::utf8>>, rest}
  def next_codepoint(<<byte, rest::binary>>), do: {<<byte>>, rest}
  def next_codepoint(<<>>), do: nil

  @doc """
  Returns `true` if `string` is valid UTF-8.

  ## Examples

      iex> String.valid?("olá")
      true
      iex> String.valid?(<<0xFF>>)
      false

  """
  @spec valid?(t, :default | :fast_ascii) :: boolean
  def valid?(string, mode \\ :default)

  def valid?(<<_::utf8, rest::binary>>, mode), do: valid?(rest, mode)
  def valid?(<<>>, _mode), do: true
  def valid?(string, _mode) when is_binary(string), do: false

  @doc """
  Checks if `string` contains only printable characters, up to
  `character_limit` characters.

  ## Examples

      iex> String.printable?("abc")
      true
      iex> String.printable?("abc" <> <<0>>)
      false

  """
  @spec printable?(t, 0) :: true
  @spec printable?(t, pos_integer | :infinity) :: boolean
  def printable?(string, character_limit \\ :infinity)
      when is_binary(string) and
             (character_limit == :infinity or
                (is_integer(character_limit) and character_limit >= 0)) do
    do_printable?(string, character_limit)
  end

  defp do_printable?(_string, 0), do: true
  defp do_printable?(<<>>, _limit), do: true

  defp do_printable?(<<cp::utf8, rest::binary>>, limit)
       when cp in 0x20..0x7E or cp in 0x07..0x0D or cp == 0x1B or cp in 0xA0..0xD7FF or
              cp in 0xE000..0xFFFD or cp in 0x10000..0x10FFFF do
    do_printable?(rest, if(limit == :infinity, do: limit, else: limit - 1))
  end

  defp do_printable?(_string, _limit), do: false

  ## Case

  @doc """
  Converts all ASCII characters in `string` to uppercase.

  Unlike Elixir, characters outside of the ASCII range are left unchanged,
  whatever the `mode`.

  ## Examples

      iex> String.upcase("abcd")
      "ABCD"

  """
  @spec upcase(t, :default | :ascii | :greek | :turkic) :: t
  def upcase(string, _mode \\ :default) when is_binary(string) do
    :erlang.list_to_binary(upcase_bytes(:erlang.binary_to_list(string)))
  end

  @doc """
  Converts all ASCII characters in `string` to lowercase.

  Unlike Elixir, characters outside of the ASCII range are left unchanged,
  whatever the `mode`.

  ## Examples

      iex> String.downcase("ABCD")
      "abcd"

  """
  @spec downcase(t, :default | :ascii | :greek | :turkic) :: t
  def downcase(string, _mode \\ :default) when is_binary(string) do
    :erlang.list_to_binary(downcase_bytes(:erlang.binary_to_list(string)))
  end

  @doc """
  Converts the first character in `string` to uppercase and the remainder
  to lowercase, only changing ASCII characters.

  ## Examples

      iex> String.capitalize("abcd")
      "Abcd"
      iex> String.capitalize("ABCD")
      "Abcd"

  """
  @spec capitalize(t, :default | :ascii | :greek | :turkic) :: t
  def capitalize(string, mode \\ :default)

  def capitalize(<<first, rest::binary>>, mode) when first in ?a..?z do
    <<first - 32, downcase(rest, mode)::binary>>
  end

  def capitalize(<<first, rest::binary>>, mode), do: <<first, downcase(rest, mode)::binary>>
  def capitalize(<<>>, _mode), do: <<>>

  defp upcase_bytes([byte | rest]) when byte in ?a..?z, do: [byte - 32 | upcase_bytes(rest)]
  defp upcase_bytes([byte | rest]), do: [byte | upcase_bytes(rest)]
  defp upcase_bytes([]), do: []

  defp downcase_bytes([byte | rest]) when byte in ?A..?Z, do: [byte + 32 | downcase_bytes(rest)]
  defp downcase_bytes([byte | rest]), do: [byte | downcase_bytes(rest)]
  defp downcase_bytes([]), do: []

  ## Trimming and padding

  @doc """
  Returns a string where all leading and trailing Unicode whitespaces have
  been removed.

  ## Examples

      iex> String.trim("\\n  abc\\n  ")
      "abc"

  """
  @spec trim(t) :: t
  def trim(string) when is_binary(string), do: string |> trim_leading() |> trim_trailing()

  @doc """
  Returns a string where all leading and trailing `to_trim` characters have
  been removed.

  ## Examples

      iex> String.trim("_ abc __", "_")
      " abc "

  """
  @spec trim(t, t) :: t
  def trim(string, to_trim) when is_binary(string) and is_binary(to_trim) do
    string |> trim_leading(to_trim) |> trim_trailing(to_trim)
  end

  @doc """
  Returns a string where all leading Unicode whitespaces have been removed.

  ## Examples

      iex> String.trim_leading("\\n  abc   ")
      "abc   "

  """
  @spec trim_leading(t) :: t
  def trim_leading(<<cp::utf8, rest::binary>>) when is_whitespace(cp), do: trim_leading(rest)
  def trim_leading(string) when is_binary(string), do: string

  @doc """
  Returns a string where all leading `to_trim` characters have been removed.

  ## Examples

      iex> String.trim_leading("__ abc _", "_")
      " abc _"

  """
  @spec trim_leading(t, t) :: t
  def trim_leading(string, "") when is_binary(string), do: raise_empty_trim()

  def trim_leading(string, to_trim) when is_binary(string) and is_binary(to_trim) do
    if starts_with?(string, to_trim) do
      size = byte_size(to_trim)
      trim_leading(binary_part(string, size, byte_size(string) - size), to_trim)
    else
      string
    end
  end

  @doc """
  Returns a string where all trailing Unicode whitespaces have been removed.

  ## Examples

      iex> String.trim_trailing("   abc\\n  ")
      "   abc"

  """
  @spec trim_trailing(t) :: t
  def trim_trailing(string) when is_binary(string) do
    binary_part(string, 0, trailing_whitespace_start(string, string, 0))
  end

  # Returns the byte offset right after the last non-whitespace character
  defp trailing_whitespace_start(<<cp::utf8, rest::binary>>, string, last)
       when is_whitespace(cp) do
    trailing_whitespace_start(rest, string, last)
  end

  defp trailing_whitespace_start(<<_, rest::binary>>, string, _last) do
    trailing_whitespace_start(rest, string, byte_size(string) - byte_size(rest))
  end

  defp trailing_whitespace_start(<<>>, _string, last), do: last

  @doc """
  Returns a string where all trailing `to_trim` characters have been
  removed.

  ## Examples

      iex> String.trim_trailing("_ abc __", "_")
      "_ abc "

  """
  @spec trim_trailing(t, t) :: t
  def trim_trailing(string, "") when is_binary(string), do: raise_empty_trim()

  def trim_trailing(string, to_trim) when is_binary(string) and is_binary(to_trim) do
    if ends_with?(string, to_trim) do
      trim_trailing(binary_part(string, 0, byte_size(string) - byte_size(to_trim)), to_trim)
    else
      string
    end
  end

  defp raise_empty_trim() do
    raise ArgumentError, "cannot use an empty string as the match to replace"
  end

  @doc """
  Returns a new string padded with a leading filler which is made of
  characters from `padding`, so that the result has `count` characters.

  ## Examples

      iex> String.pad_leading("abc", 5)
      "  abc"
      iex> String.pad_leading("abc", 6, "12")
      "121abc"
      iex> String.pad_leading("abc", 2)
      "abc"

  """
  @spec pad_leading(t, non_neg_integer, t | [t]) :: t
  def pad_leading(string, count, padding \\ " ") do
    case padding_for(string, count, padding) do
      [] -> string
      fill -> :erlang.iolist_to_binary([fill, string])
    end
  end

  @doc """
  Returns a new string padded with a trailing filler which is made of
  characters from `padding`, so that the result has `count` characters.

  ## Examples

      iex> String.pad_trailing("abc", 5)
      "abc  "
      iex> String.pad_trailing("abc", 6, "12")
      "abc121"

  """
  @spec pad_trailing(t, non_neg_integer, t | [t]) :: t
  def pad_trailing(string, count, padding \\ " ") do
    case padding_for(string, count, padding) do
      [] -> string
      fill -> :erlang.iolist_to_binary([string, fill])
    end
  end

  defp padding_for(string, count, padding) when is_list(padding) do
    padding_for(string, count, :erlang.iolist_to_binary(padding))
  end

  defp padding_for(string, count, padding)
       when is_binary(string) and is_integer(count) and count >= 0 and is_binary(padding) and
              padding != "" do
    padding_size = length(padding)

    case count - length(string) do
      missing when missing > 0 ->
        [
          :binary.copy(padding, div(missing, padding_size))
          | slice(padding, 0, rem(missing, padding_size))
        ]

      _ ->
        []
    end
  end

  ## Searching

  @doc """
  Returns `true` if `string` starts with any of the given prefixes.

  ## Examples

      iex> String.starts_with?("elixir", "eli")
      true
      iex> String.starts_with?("elixir", ["erlang", "elixir"])
      true

  """
  @spec starts_with?(t, t | [t]) :: boolean
  def starts_with?(string, [prefix | rest]) do
    starts_with?(string, prefix) or starts_with?(string, rest)
  end

  def starts_with?(string, []) when is_binary(string), do: false

  def starts_with?(string, prefix) when is_binary(string) and is_binary(prefix) do
    size = byte_size(prefix)
    byte_size(string) >= size and binary_part(string, 0, size) == prefix
  end

  @doc """
  Returns `true` if `string` ends with any of the given suffixes.

  ## Examples

      iex> String.ends_with?("language", "age")
      true
      iex> String.ends_with?("language", ["youth", "age"])
      true

  """
  @spec ends_with?(t, t | [t]) :: boolean
  def ends_with?(string, [suffix | rest]) do
    ends_with?(string, suffix) or ends_with?(string, rest)
  end

  def ends_with?(string, []) when is_binary(string), do: false

  def ends_with?(string, suffix) when is_binary(string) and is_binary(suffix) do
    string_size = byte_size(string)
    size = byte_size(suffix)
    string_size >= size and binary_part(string, string_size - size, size) == suffix
  end

  @doc """
  Returns `true` if `string` contains any of the given `contents`.

  ## Examples

      iex> String.contains?("elixir of life", "of")
      true
      iex> String.contains?("elixir of life", ["death", "mercury"])
      false

  """
  @spec contains?(t, t | [t]) :: boolean
  def contains?(string, []) when is_binary(string), do: false

  def contains?(string, contents) when is_binary(string) do
    if contents == "" or (is_list(contents) and :lists.member("", contents)) do
      true
    else
      :binary.match(string, contents) != :nomatch
    end
  end

  ## Splitting

  @doc """
  Divides a string into substrings at each Unicode whitespace occurrence,
  ignoring leading and trailing whitespace. Groups of whitespace count as a
  single occurrence. Non-breaking whitespace does not divide the string.

  ## Examples

      iex> String.split(" foo   bar\\tbaz\\n")
      ["foo", "bar", "baz"]

  """
  @spec split(t) :: [t]
  def split(string) when is_binary(string), do: split_whitespace(string, string, 0, 0, [])

  defp split_whitespace(<<cp::utf8, rest::binary>>, string, start, pos, acc)
       when is_breaking_whitespace(cp) do
    next = byte_size(string) - byte_size(rest)
    split_whitespace(rest, string, next, next, add_part(string, start, pos, acc))
  end

  defp split_whitespace(<<_, rest::binary>>, string, start, _pos, acc) do
    split_whitespace(rest, string, start, byte_size(string) - byte_size(rest), acc)
  end

  defp split_whitespace(<<>>, string, start, pos, acc) do
    :lists.reverse(add_part(string, start, pos, acc))
  end

  defp add_part(_string, start, start, acc), do: acc
  defp add_part(string, start, pos, acc), do: [binary_part(string, start, pos - start) | acc]

  @doc """
  Divides a string into parts based on a pattern, which is a string or a
  list of strings. Regular expressions are not supported.

  ## Options

    * `:parts` (positive integer or `:infinity`) - the string is split into
      at most this many parts. Defaults to `:infinity`.

    * `:trim` (boolean) - if `true`, empty strings are removed from the
      result. Defaults to `false`.

  ## Examples

      iex> String.split("a,b,c", ",")
      ["a", "b", "c"]
      iex> String.split("a,b,c", ",", parts: 2)
      ["a", "b,c"]
      iex> String.split(" a b c ", " ", trim: true)
      ["a", "b", "c"]
      iex> String.split("a,b;c", [",", ";"])
      ["a", "b", "c"]
      iex> String.split("abc", "")
      ["", "a", "b", "c", ""]

  """
  @spec split(t, pattern, keyword) :: [t]
  def split(string, pattern, options \\ []) when is_binary(string) do
    parts = Keyword.get(options, :parts, :infinity)
    trim = Keyword.get(options, :trim, false)

    if pattern == "" or pattern == [""] do
      split_empty(["" | codepoints(string)] ++ [""], parts, trim, [])
    else
      split_pattern(string, pattern, parts, trim, [])
    end
  end

  defp split_pattern(string, _pattern, 1, trim, acc), do: last_part(string, trim, acc)

  defp split_pattern(string, pattern, parts, trim, acc) do
    case :binary.match(string, pattern) do
      :nomatch ->
        last_part(string, trim, acc)

      {pos, len} ->
        part = binary_part(string, 0, pos)
        rest = binary_part(string, pos + len, byte_size(string) - pos - len)

        if trim and part == "" do
          split_pattern(rest, pattern, parts, trim, acc)
        else
          split_pattern(rest, pattern, decrement(parts), trim, [part | acc])
        end
    end
  end

  defp split_empty(list, parts, true, acc) do
    split_empty(:lists.filter(fn part -> part != "" end, list), parts, false, acc)
  end

  defp split_empty([], _parts, _trim, acc), do: :lists.reverse(acc)

  defp split_empty(list, 1, _trim, acc) do
    :lists.reverse(acc, [:erlang.iolist_to_binary(list)])
  end

  defp split_empty([part | rest], parts, trim, acc) do
    split_empty(rest, decrement(parts), trim, [part | acc])
  end

  defp last_part("", true, acc), do: :lists.reverse(acc)
  defp last_part(string, _trim, acc), do: :lists.reverse(acc, [string])

  defp decrement(:infinity), do: :infinity
  defp decrement(count), do: count - 1

  @doc """
  Splits a string into two at the specified codepoint offset. A negative
  offset counts from the end of the string.

  ## Examples

      iex> String.split_at("sweetelixir", 5)
      {"sweet", "elixir"}
      iex> String.split_at("sweetelixir", -6)
      {"sweet", "elixir"}

  """
  @spec split_at(t, integer) :: {t, t}
  def split_at(string, position) when is_binary(string) and is_integer(position) do
    position = if position < 0, do: max(length(string) + position, 0), else: position
    rest = skip(string, position)
    {binary_part(string, 0, byte_size(string) - byte_size(rest)), rest}
  end

  ## Replacing

  @doc """
  Returns a new string created by replacing occurrences of `pattern` in
  `subject` with `replacement`.

  `pattern` is a string or a list of strings. `replacement` is a string or
  a function that receives the matched string and returns the replacement.

  ## Options

    * `:global` - when `false`, only the first occurrence is replaced.
      Defaults to `true`.

  ## Examples

      iex> String.replace("a,b,c", ",", "-")
      "a-b-c"
      iex> String.replace("a,b,c", ",", "-", global: false)
      "a-b,c"
      iex> String.replace("a,b,c", ",", fn match -> match <> match end)
      "a,,b,,c"

  """
  @spec replace(t, pattern, t | (t -> t | iodata), keyword) :: t
  def replace(subject, pattern, replacement, options \\ [])
      when is_binary(subject) and (is_binary(replacement) or is_function(replacement, 1)) do
    global = Keyword.get(options, :global, true)

    iodata =
      if pattern == "" or pattern == [""] do
        replace_empty(subject, replacement, global)
      else
        replace_pattern(subject, pattern, replacement, global, [])
      end

    :erlang.iolist_to_binary(iodata)
  end

  defp replace_pattern(subject, pattern, replacement, global, acc) do
    case :binary.match(subject, pattern) do
      :nomatch ->
        [acc, subject]

      {pos, len} ->
        rest = binary_part(subject, pos + len, byte_size(subject) - pos - len)
        match = binary_part(subject, pos, len)
        acc = [acc, binary_part(subject, 0, pos), replacement_for(replacement, match)]

        if global do
          replace_pattern(rest, pattern, replacement, global, acc)
        else
          [acc, rest]
        end
    end
  end

  defp replace_empty(subject, replacement, false), do: [replacement_for(replacement, ""), subject]

  defp replace_empty(subject, replacement, true) do
    [
      replacement_for(replacement, "")
      | :lists.map(fn cp -> [cp, replacement_for(replacement, "")] end, codepoints(subject))
    ]
  end

  defp replacement_for(replacement, _match) when is_binary(replacement), do: replacement
  defp replacement_for(replacement, match), do: replacement.(match)

  ## Slicing

  @doc """
  Returns a substring starting at the offset `start` with `length`
  codepoints. A negative `start` counts from the end of the string.

  ## Examples

      iex> String.slice("elixir", 1, 3)
      "lix"
      iex> String.slice("elixir", -4, 2)
      "ix"
      iex> String.slice("elixir", 10, 3)
      ""

  """
  @spec slice(t, integer, non_neg_integer) :: t
  def slice(string, start, length)
      when is_binary(string) and is_integer(start) and is_integer(length) and length >= 0 do
    start = if start < 0, do: max(length(string) + start, 0), else: start
    rest = skip(string, start)
    tail = skip(rest, length)
    binary_part(rest, 0, byte_size(rest) - byte_size(tail))
  end

  @doc """
  Returns a substring from the offset given by the start of the range to
  the offset given by its end. Negative offsets count from the end of the
  string. The step of the range, if any, must be positive.

  ## Examples

      iex> String.slice("elixir", 1..3)
      "lix"
      iex> String.slice("elixir", -4..-1)
      "ixir"
      iex> String.slice("elixir", 2..-1//1)
      "ixir"
      iex> String.slice("elixir", 0..-1//2)
      "eii"

  """
  @spec slice(t, Range.t()) :: t
  def slice(string, %{__struct__: Range, first: first, last: last} = range)
      when is_binary(string) do
    step =
      case Map.get(range, :step) do
        nil when first <= last -> 1
        nil -> -1
        step -> step
      end

    cond do
      step > 0 ->
        slice_range(string, first, last, step)

      step == -1 and first > last ->
        slice_range(string, first, last, 1)

      true ->
        raise ArgumentError,
              "String.slice/2 does not accept ranges with negative steps, got: #{inspect(range)}"
    end
  end

  defp slice_range(string, first, last, step) do
    {first, last} =
      if first < 0 or last < 0 do
        len = length(string)

        {max(if(first < 0, do: len + first, else: first), 0),
         if(last < 0, do: len + last, else: last)}
      else
        {first, last}
      end

    if first > last do
      ""
    else
      slice = slice(string, first, last - first + 1)

      if step == 1 do
        slice
      else
        slice |> do_codepoints() |> take_every(step, 0) |> :erlang.iolist_to_binary()
      end
    end
  end

  defp take_every([head | tail], step, 0), do: [head | take_every(tail, step, step - 1)]
  defp take_every([_ | tail], step, skip), do: take_every(tail, step, skip - 1)
  defp take_every([], _step, _skip), do: []

  @doc """
  Returns the codepoint at the `position` of the given string, or `nil` if
  `position` is out of bounds. A negative `position` counts from the end.

  ## Examples

      iex> String.at("elixir", 0)
      "e"
      iex> String.at("elixir", -1)
      "r"
      iex> String.at("elixir", 10)
      nil

  """
  @spec at(t, integer) :: codepoint | nil
  def at(string, position) when is_binary(string) and is_integer(position) and position >= 0 do
    case next_codepoint(skip(string, position)) do
      {codepoint, _rest} -> codepoint
      nil -> nil
    end
  end

  def at(string, position) when is_binary(string) and is_integer(position) do
    case length(string) + position do
      position when position >= 0 -> at(string, position)
      _ -> nil
    end
  end

  @doc """
  Returns the first codepoint of `string`, or `nil` if it is empty.

  ## Examples

      iex> String.first("elixir")
      "e"

  """
  @spec first(t) :: codepoint | nil
  def first(string) when is_binary(string) do
    case next_codepoint(string) do
      {codepoint, _rest} -> codepoint
      nil -> nil
    end
  end

  @doc """
  Returns the last codepoint of `string`, or `nil` if it is empty.

  ## Examples

      iex> String.last("elixir")
      "r"

  """
  @spec last(t) :: codepoint | nil
  def last(""), do: nil
  def last(string) when is_binary(string), do: at(string, -1)

  @doc """
  Reverses the codepoints in `string`.

  ## Examples

      iex> String.reverse("abcd")
      "dcba"

  """
  @spec reverse(t) :: t
  def reverse(string) when is_binary(string) do
    :erlang.iolist_to_binary(:lists.reverse(do_codepoints(string)))
  end

  # Skips the first count codepoints
  defp skip(string, 0), do: string
  defp skip(<<_::utf8, rest::binary>>, count), do: skip(rest, count - 1)
  defp skip(<<_, rest::binary>>, count), do: skip(rest, count - 1)
  defp skip(<<>>, _count), do: <<>>

  ## Conversions

  @doc """
  Returns `string` repeated `n` times.

  Inlined by the compiler.

  ## Examples

      iex> String.duplicate("abc", 2)
      "abcabc"

  """
  @spec duplicate(t, non_neg_integer) :: t
  def duplicate(string, n) when is_binary(string) and is_integer(n) and n >= 0 do
    :binary.copy(string, n)
  end

  @doc """
  Returns an integer whose text representation is `string`, in the given
  `base`.

  Inlined by the compiler.

  ## Examples

      iex> String.to_integer("123")
      123
      iex> String.to_integer("3FF", 16)
      1023

  """
  @spec to_integer(t, 2..36) :: integer
  def to_integer(string, base \\ 10), do: :erlang.binary_to_integer(string, base)

  @doc """
  Returns a float whose text representation is `string`.

  Inlined by the compiler.
  """
  @spec to_float(t) :: float
  def to_float(string), do: :erlang.binary_to_float(string)

  @doc """
  Converts a string to an atom.

  Inlined by the compiler.
  """
  @spec to_atom(t) :: atom
  def to_atom(string), do: :erlang.binary_to_atom(string, :utf8)

  @doc """
  Converts a string to an existing atom, raising if the atom does not
  exist.

  Inlined by the compiler.
  """
  @spec to_existing_atom(t) :: atom
  def to_existing_atom(string), do: :erlang.binary_to_existing_atom(string, :utf8)

  @doc """
  Converts a string to a charlist.

  ## Examples

      iex> String.to_charlist("héllo")
      [104, 233, 108, 108, 111]

  """
  @spec to_charlist(t) :: charlist
  def to_charlist(string) when is_binary(string) do
    case :unicode.characters_to_list(string) do
      result when is_list(result) ->
        result

      {:error, _converted, rest} ->
        raise ArgumentError, "invalid UTF-8 sequence: #{inspect(rest)}"

      {:incomplete, _converted, rest} ->
        raise ArgumentError, "incomplete UTF-8 sequence: #{inspect(rest)}"
    end
  end
end
