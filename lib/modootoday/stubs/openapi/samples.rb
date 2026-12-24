# frozen_string_literal: true

require "json"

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

        def append_tabs(lines, spec, op)
          url = endpoint_url(spec, op)
          rb = op[:request_body]
          ctype = rb ? rb[:content_type] : "application/json"
          body = rb && rb[:schema] ? sample_body(rb[:schema]) : nil
          lines << "### cURL" << "" << "```sh" << curl(op[:method], url, body, ctype) << "```" << ""
          lines << "### JavaScript" << "" << "```js" << javascript(op[:method], url, body, ctype) << "```" << ""
          lines << "### Python" << "" << "```python" << python(op[:method], url, body, ctype) << "```" << ""
        end

        def try_entry(spec, op)
          url = endpoint_url(spec, op)
          rb = op[:request_body]
          entry = { "method" => op[:method], "url" => url }
          if rb
            entry["content_type"] = rb[:content_type]
            entry["body"] = sample_body(rb[:schema]) if rb[:schema]
          end
          entry
        end

        def section_defs(ops, slug_fn)
          ops.map { |op| { "c" => "tabs", "name" => "#{slug_fn.call("#{op[:method]}-#{op[:path]}")}-samples", "group" => "openapi-lang" } }
        end
      end
    end
  end
end
