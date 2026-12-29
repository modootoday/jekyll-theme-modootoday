# frozen_string_literal: true

require "json"

module Modootoday
  module Check
    module WellKnown
      # Rejects duplicate object keys in JSON payloads before parsing (RFC 7515 section 10.12).
      module AgentCardJCSJson
        module_function

        def no_dup_keys?(json_str)
          stack, i, n = [], 0, json_str.length
          while i < n
            ch = json_str[i]
            if ch == "{"
              stack << [:obj, {}, :key]
            elsif ch == "["
              stack << [:arr]
            elsif ch == "}" || ch == "]"
              stack.pop
            elsif ch == ":" && stack.last&.first == :obj
              stack.last[2] = :val
            elsif ch == "," && stack.last&.first == :obj
              stack.last[2] = :key
            elsif ch == '"'
              j = i + 1
              j += json_str[j] == "\\" ? 2 : 1 while j < n && json_str[j] != '"'
              if stack.last&.first == :obj && stack.last[2] == :key
                k = JSON.parse(json_str[i..j])
                return false if stack.last[1].key?(k)

                stack.last[1][k] = true
              end
              i = j
            end
            i += 1
          end
          true
        end
      end
    end
  end
end
