defmodule ParseJson do
  def is_whitespace(c), do: c in [?\s, ?\t, ?\n, ?\r]

  def parse_list(res, <<c, rest::binary>>) do
    cond do
      is_whitespace(c) ->
        parse_list(res, rest)

      c == ?] ->
        {res, rest}

      true ->
        {value, after_value} = parse(<<c>> <> rest)
        parse_list([value | res], after_value)
    end
  end

  def parse_number(res, <<c, rest::binary>>) do
    cond do
      is_whitespace(c) ->
        {res, rest}

      c == ?, ->
        {res, rest}

      c == ?. ->
        {num, after_num} = parse_number(0, rest)
        {final_num, ""} = Float.parse(to_string(res) <> <<?.>> <> to_string(num))
        {final_num, after_num}

      c in ?0..?9 ->
        parse_number(res * 10 + c - ?0, rest)

      true ->
        IO.puts("malformed number #{res} with last digit #{<<c>>}")
        :error
    end
  end

  def parse(<<c, rest::binary>>) do
    {value, after_value} =
      cond do
        is_whitespace(c) ->
          parse(rest)

        c == ?" ->
          parse_string("", rest)

        c in ?0..?9 ->
          parse_number(c - ?0, rest)

        c == ?{ ->
          parse_object(%{}, rest)

        c == ?[ ->
          parse_list([], rest)

        c == ?f ->
          with <<"alse", after_true::binary>> <- rest do
            {false, after_true}
          else
            _ ->
              IO.puts("value started with f but wasnt false")
              :error
          end

        c == ?t ->
          with <<"rue", after_true::binary>> <- rest do
            {true, after_true}
          else
            _ ->
              IO.puts("value started with t but wasnt true")
              :error
          end

        c == ?n ->
          with <<"ull", after_null::binary>> <- rest do
            {nil, after_null}
          else
            _ ->
              IO.puts("value started with n but wasnt null")
              :error
          end

        true ->
          IO.puts("unrecognized value type")
          :error
      end

    with <<",", after_comma::binary>> <- after_value do
      {value, after_comma}
    else
      _ ->
        {value, after_value}
    end
  end

  def parse_string(res, <<c, rest::binary>>) do
    cond do
      c == ?" ->
        {res, rest}

      c == ?\\ ->
        with <<cc, rester::binary>> <- rest do
          parse_string(<<cc>> <> res, rester)
        else
          _ ->
            IO.puts("string ended with \\")
            :error
        end

      true ->
        parse_string(res <> <<c>>, rest)
    end
  end

  def parse_object(res, <<c, rest::binary>>) do
    cond do
      is_whitespace(c) ->
        parse_object(res, rest)

      c == ?" ->
        {key, after_key} = parse_string("", rest)

        with <<":", value_binary::binary>> <- after_key do
          {value, after_value} = parse(value_binary)
          parse_object(Map.put(res, key, value), after_value)
        else
          _ ->
            IO.puts("key wasnt followed by :")
            :error
        end

      c == ?} ->
        {res, rest}

      true ->
        :error
    end
  end

  def parse(res, "", _), do: res

  def from_file(path) do
    str = File.read!(path)
    IO.puts(str)
    start(str)
  end

  def start(<<c, rest::binary>>) do
    parse(<<c>> <> rest)
  end
end
