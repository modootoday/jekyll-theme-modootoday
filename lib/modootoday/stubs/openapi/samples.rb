# frozen_string_literal: true

require "json"
require "uri"

module Modootoday
  module Stubs
    module OpenAPI
      # Generates deterministic md-components v1 c: tabs request samples (cURL, JavaScript, Python)
      # and opt-in openapi_try front matter payloads (adr:modootoday/20261224084502).
      module Samples
        module_function

        def endpoint_url(spec, op)
          base = spec[:servers].first&.fetch(:url, "").to_s.chomp("/")
          base = "https://api.example.com" if base.empty?
          "#{base}#{op[:path]}"
        end

        def sample_body(schema)
          case schema
          when Hash then schema.transform_values { |v| sample_body(v) }
          when Array then schema.map { |v| sample_body(v) }
          when "integer", "number" then 1
          when "boolean" then true
          else schema.is_a?(String) ? schema : "value"
          end
        end

        def sh_quote(str) = "'#{str.to_s.gsub("'", %q('"'"'))}'"

        def py_str(str) = JSON.generate(str.to_s)

        def curl(method, url, body, ctype)
          lines = ["curl -X #{method} #{sh_quote(url)}"]
          if body
            lines << "  -H #{sh_quote("Content-Type: #{ctype}")}"
            lines << "  -d #{sh_quote(JSON.generate(body))}"
          end
          lines.join(" \\\n")
        end

        def javascript(method, url, body, ctype)
          opts = { method: method }
          if body
            opts[:headers] = { "Content-Type" => ctype }
            opts[:body] = JSON.generate(body)
          end
          "const res = await fetch(#{JSON.generate(url)}, #{JSON.pretty_generate(opts)});\nconst data = await res.json();"
        end

        def python(method, url, body, ctype)
          args = [py_str(url)]
          args << "headers={\"Content-Type\": #{py_str(ctype)}}" if body
          args << "json=#{JSON.generate(body)}" if body
          "import requests\n\nres = requests.#{method.downcase}(#{args.join(', ')})\nprint(res.json())"
        end

        def go(method, url, body, ctype)
          payload = body ? "bytes.NewBufferString(#{JSON.generate(JSON.generate(body))})" : "nil"
          imports = body ? ["\t\"bytes\"", "\t\"net/http\""] : ["\t\"net/http\""]
          lines = ["package main", "", "import (", *imports, ")", "", "func main() {"]
          lines << "\treq, _ := http.NewRequest(#{JSON.generate(method)}, #{JSON.generate(url)}, #{payload})"
          lines << "\treq.Header.Set(\"Content-Type\", #{JSON.generate(ctype)})" if body
          lines << "\tresp, _ := http.DefaultClient.Do(req)" << "\tif resp != nil { defer resp.Body.Close() }" << "}"
          lines.join("\n")
        end

        def ruby(method, url, body, ctype)
          cls = method.capitalize
          lines = ["require \"net/http\"", "require \"uri\"", "", "uri = URI(#{JSON.generate(url)})", "req = Net::HTTP::#{cls}.new(uri)"]
          if body
            lines << "req[\"Content-Type\"] = #{JSON.generate(ctype)}"
            lines << "req.body = #{JSON.generate(JSON.generate(body))}"
          end
          lines << "res = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == \"https\") { |h| h.request(req) }"
          lines << "puts res.body"
          lines.join("\n")
        end

        def httpie(method, url, body, ctype)
          parts = ["http #{method} #{sh_quote(url)}"]
          if body
            parts << "  #{sh_quote("Content-Type:#{ctype}")}"
            parts << "  --raw #{sh_quote(JSON.generate(body))}"
          end
          parts.join(" \\\n")
        end

        def append_tabs(lines, spec, op)
          url = endpoint_url(spec, op)
          rb = op[:request_body]
          ctype = rb ? rb[:content_type] : "application/json"
          body = rb && rb[:schema] ? sample_body(rb[:schema]) : nil
          lines << "### cURL" << "" << "```sh" << curl(op[:method], url, body, ctype) << "```" << ""
          lines << "### JavaScript" << "" << "```js" << javascript(op[:method], url, body, ctype) << "```" << ""
          lines << "### Python" << "" << "```python" << python(op[:method], url, body, ctype) << "```" << ""
          lines << "### Go" << "" << "```go" << go(op[:method], url, body, ctype) << "```" << ""
          lines << "### Ruby" << "" << "```ruby" << ruby(op[:method], url, body, ctype) << "```" << ""
          lines << "### HTTPie" << "" << "```sh" << httpie(op[:method], url, body, ctype) << "```" << ""
        end

        def safe_https_server(raw)
          s = raw.to_s.strip.chomp("/")
          return nil if s.empty? || s.match?(/[\x00-\x1f\x7f]/)
          uri = URI.parse(s)
          return nil unless uri.scheme == "https" && uri.host && !uri.host.empty? && uri.userinfo.nil?
          s
        rescue URI::InvalidURIError
          nil
        end

        def try_entry(spec, op)
          url = endpoint_url(spec, op)
          rb = op[:request_body]
          entry = { "method" => op[:method], "url" => url }
          if rb
            entry["content_type"] = rb[:content_type]
            entry["body"] = sample_body(rb[:schema]) if rb[:schema]
          end
          servers = Array(spec[:servers]).filter_map { |s| safe_https_server(s[:url]) }.uniq
          entry["servers"] = servers unless servers.empty?
          path_t = op[:path].to_s
          entry["path_template"] = path_t unless path_t.empty? || path_t.match?(/[\x00-\x1f\x7f]/)
          params = Array(op[:parameters]).select { |p| %w[path query].include?(p[:in]) }.map do |p|
            item = { "name" => p[:name], "in" => p[:in], "required" => p[:required] == true }
            ex = p[:example]
            item["example"] = ex if ex.is_a?(String) || ex.is_a?(Numeric) || ex == true || ex == false
            item
          end
          entry["params"] = params unless params.empty?
          entry
        end

        def section_defs(ops, slug_fn)
          ops.map { |op| { "c" => "tabs", "name" => "#{slug_fn.call("#{op[:method]}-#{op[:path]}")}-samples", "group" => "openapi-lang" } }
        end
      end
    end
  end
end
