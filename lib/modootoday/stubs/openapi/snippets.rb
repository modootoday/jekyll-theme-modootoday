# frozen_string_literal: true

require "json"
require "uri"

module Modootoday
  module Stubs
    module OpenAPI
      # Synthesizes idiomatic OpenAPI SDK snippets with safe header/auth placeholders.
      module Snippets
        BLOCKED_HEADER = /\A(?:authorization|host|cookie|origin|referer|content-length|proxy-|sec-)/i
        STANDARD_RUBY_HTTP = %w[Get Post Put Patch Delete Head Options Trace].freeze
        STANDARD_PY_HTTP = %w[get post put patch delete head options].freeze

        module_function

        def clean_hdr(str) = str.to_s.gsub(/[\x00-\x1f\x7f]/, "").strip
        def safe_header_name?(name) = !(s = clean_hdr(name)).empty? && !s.include?(":") && !BLOCKED_HEADER.match?(s)
        def safe_query_name?(name) = !(s = clean_hdr(name)).empty? && !s.match?(/[\s&=]/)
        def sh_quote(str) = "'#{str.to_s.gsub("'", %q('"'"'))}'"
        def py_str(str) = JSON.generate(str.to_s)

        def py_literal(val)
          case val
          when true then "True"
          when false then "False"
          when nil then "None"
          when Float then val.nan? ? 'float("nan")' : (val.infinite? ? (val.positive? ? 'float("inf")' : 'float("-inf")') : val.to_s)
          when Numeric then val.to_s
          when String then py_str(val)
          when Array then "[#{val.map { |v| py_literal(v) }.join(', ')}]"
          when Hash then "{#{val.map { |k, v| "#{py_str(k.to_s)}: #{py_literal(v)}" }.join(', ')}}"
          else py_str(val.to_s)
          end
        end

        def primary_auth(spec, op)
          schemes = spec[:security_schemes]
          return nil unless schemes.is_a?(Hash) && !schemes.empty?
          reqs = op.key?(:security) && !op[:security].nil? ? op[:security] : spec[:security]
          return nil unless reqs.is_a?(Array) && !reqs.empty?
          reqs.each do |req|
            next unless req.is_a?(Hash)
            name = req.keys.map(&:to_s).find { |k| schemes.key?(k) }
            return schemes[name] if name
          end
          nil
        end

        def encode_path_val(val)
          s = val.to_s
          return s.gsub(".", "%2E") if s == "." || s == ".."
          URI.encode_uri_component(s)
        rescue NoMethodError
          URI.encode_www_form_component(s).gsub("+", "%20")
        end

        def url_for(spec, op)
          base = Array(spec[:servers]).first&.fetch(:url, "").to_s.chomp("/")
          base = "https://api.example.com" if base.empty?
          path, query = op[:path].to_s, []
          Array(op[:parameters]).each do |p|
            next if p[:name].to_s.empty?
            if p[:in] == "path"
              path = path.gsub("{#{p[:name]}}", p[:example].nil? ? "<#{p[:name]}>" : encode_path_val(p[:example]))
            elsif p[:in] == "query" && (!p[:example].nil? || p[:required])
              query << [p[:name].to_s, p[:example].nil? ? "<#{p[:name]}>" : p[:example].to_s]
            end
          end
          auth = primary_auth(spec, op)
          query << [auth[:name], "<api_key>"] if auth && auth[:type] == "apikey-query" && safe_query_name?(auth[:name])
          full = "#{base}#{path}"
          query.empty? ? full : "#{full}#{full.include?('?') ? '&' : '?'}#{URI.encode_www_form(query)}"
        end

        def headers_for(spec, op, ctype, has_body)
          hdrs = {}
          hdrs["Content-Type"] = clean_hdr(ctype) if has_body && !clean_hdr(ctype).empty?
          Array(op[:parameters]).each do |p|
            next unless p[:in] == "header" && safe_header_name?(p[:name]) && (!p[:example].nil? || p[:required])
            hdrs[clean_hdr(p[:name])] = p[:example].nil? ? "<#{p[:name]}>" : clean_hdr(p[:example])
          end
          auth = primary_auth(spec, op)
          if auth && auth[:type] == "bearer"
            hdrs["Authorization"] ||= "Bearer <token>"
          elsif auth && auth[:type] == "apikey" && safe_header_name?(auth[:name])
            hdrs[clean_hdr(auth[:name])] ||= "<api_key>"
          end
          hdrs
        end

        def curl(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          lines = ["curl -X #{method} #{sh_quote(url)}"]
          hdrs.each { |k, v| lines << "  -H #{sh_quote("#{k}: #{v}")}" }
          lines << "  -d #{sh_quote(JSON.generate(body))}" unless body.nil?
          lines.join(" \\\n")
        end

        def javascript(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          opts = { method: method }
          opts[:headers] = hdrs unless hdrs.empty?
          opts[:body] = JSON.generate(body) unless body.nil?
          "const res = await fetch(#{JSON.generate(url)}, #{JSON.pretty_generate(opts)});\nconst data = await res.json();"
        end

        def python(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          m = method.to_s.downcase
          args = [py_str(url)]
          args << "headers=#{py_literal(hdrs)}" unless hdrs.empty?
          args << "json=#{py_literal(body)}" unless body.nil?
          call = STANDARD_PY_HTTP.include?(m) ? "requests.#{m}(#{args.join(', ')})" : "requests.request(#{py_str(method.to_s.upcase)}, #{args.join(', ')})"
          "import requests\n\nres = #{call}\nprint(res.json())"
        end

        def go(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          payload = body.nil? ? "nil" : "bytes.NewBufferString(#{JSON.generate(JSON.generate(body))})"
          imports = body.nil? ? ["\t\"net/http\""] : ["\t\"bytes\"", "\t\"net/http\""]
          lines = ["package main", "", "import (", *imports, ")", "", "func main() {",
                   "\treq, _ := http.NewRequest(#{JSON.generate(method)}, #{JSON.generate(url)}, #{payload})"]
          hdrs.each { |k, v| lines << "\treq.Header.Set(#{JSON.generate(k)}, #{JSON.generate(v)})" }
          lines.push("\tresp, _ := http.DefaultClient.Do(req)", "\tif resp != nil { defer resp.Body.Close() }", "}").join("\n")
        end

        def ruby(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          cls = method.to_s.capitalize
          req_expr = STANDARD_RUBY_HTTP.include?(cls) ? "Net::HTTP::#{cls}.new(uri)" : "Net::HTTPGenericRequest.new(#{JSON.generate(method.upcase)}, #{!body.nil?}, true, uri)"
          lines = ["require \"net/http\"", "require \"uri\"", "", "uri = URI(#{JSON.generate(url)})", "req = #{req_expr}"]
          hdrs.each { |k, v| lines << "req[#{JSON.generate(k)}] = #{JSON.generate(v)}" }
          lines << "req.body = #{JSON.generate(JSON.generate(body))}" unless body.nil?
          lines.push("res = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == \"https\") { |h| h.request(req) }", "puts res.body").join("\n")
        end

        def httpie(method, url, body, ctype, headers = nil)
          hdrs = headers || (body.nil? ? {} : { "Content-Type" => ctype })
          parts = ["http #{method} #{sh_quote(url)}"]
          hdrs.each { |k, v| parts << "  #{sh_quote("#{k}:#{v}")}" }
          parts << "  --raw #{sh_quote(JSON.generate(body))}" unless body.nil?
          parts.join(" \\\n")
        end
      end
    end
  end
end
