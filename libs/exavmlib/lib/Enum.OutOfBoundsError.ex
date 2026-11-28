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

defmodule Enum.OutOfBoundsError do
  # This avoids crashing the compiler at build time
  @compile {:autoload, false}

  defexception [:enumerable, :index, :message]

  @impl true
  def message(exception = %{message: nil}), do: message(exception.index, exception.enumerable)
  def message(%{message: message}), do: message

  defp message(nil, _enumerable), do: "out of bounds error"

  defp message(index, enumerable) do
    "out of bounds error at position #{index} when traversing enumerable #{inspect(enumerable)}"
  end
end
