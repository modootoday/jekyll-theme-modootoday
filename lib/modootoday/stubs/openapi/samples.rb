# frozen_string_literal: true

require "json"
require "uri"
require_relative "snippets"

module Modootoday
  module Stubs
    module OpenAPI
      # Generates deterministic md-components v1 c: tabs request samples (cURL, JavaScript, Python,
      # Go, Ruby, HTTPie) and opt-in openapi_try front matter payloads (adr:modootoday/20261224084502).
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

        def body_payload(rb)
          return nil unless rb
          return rb[:example] if rb.key?(:example)

          rb[:schema] ? sample_body(rb[:schema]) : nil
        end

        def sh_quote(str) = Snippets.sh_quote(str)
        def py_str(str) = Snippets.py_str(str)
        def curl(method, url, body, ctype, headers = nil) = Snippets.curl(method, url, body, ctype, headers)
        def javascript(method, url, body, ctype, headers = nil) = Snippets.javascript(method, url, body, ctype, headers)
        def python(method, url, body, ctype, headers = nil) = Snippets.python(method, url, body, ctype, headers)
        def go(method, url, body, ctype, headers = nil) = Snippets.go(method, url, body, ctype, headers)
        def ruby(method, url, body, ctype, headers = nil) = Snippets.ruby(method, url, body, ctype, headers)
        def httpie(method, url, body, ctype, headers = nil) = Snippets.httpie(method, url, body, ctype, headers)

        def append_tabs(lines, spec, op)
          url = Snippets.url_for(spec, op)
          rb = op[:request_body]
          ctype = rb ? rb[:content_type] : "application/json"
          body = body_payload(rb)
          hdrs = Snippets.headers_for(spec, op, ctype, !body.nil?)
          lines << "### cURL" << "" << "```sh" << curl(op[:method], url, body, ctype, hdrs) << "```" << ""
          lines << "### JavaScript" << "" << "```js" << javascript(op[:method], url, body, ctype, hdrs) << "```" << ""
          lines << "### Python" << "" << "```python" << python(op[:method], url, body, ctype, hdrs) << "```" << ""
          lines << "### Go" << "" << "```go" << go(op[:method], url, body, ctype, hdrs) << "```" << ""
          lines << "### Ruby" << "" << "```ruby" << ruby(op[:method], url, body, ctype, hdrs) << "```" << ""
          lines << "### HTTPie" << "" << "```sh" << httpie(op[:method], url, body, ctype, hdrs) << "```" << ""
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
          body = body_payload(rb)
          entry = { "method" => op[:method], "url" => url }
          entry["summary"] = op[:summary] unless op[:summary].to_s.empty?
          if rb
            entry["content_type"] = rb[:content_type]
            entry["body"] = body unless body.nil?
          end
          servers = Array(spec[:servers]).filter_map { |s| safe_https_server(s[:url]) }.uniq
          entry["servers"] = servers unless servers.empty?
          path_t = op[:path].to_s
          entry["path_template"] = path_t unless path_t.empty? || path_t.match?(/[\x00-\x1f\x7f]/)
          params = Array(op[:parameters]).filter_map do |p|
            loc = p[:in]
            next unless %w[path query header].include?(loc)
            next if loc == "header" && !Snippets.safe_header_name?(p[:name])

            item = { "name" => p[:name], "in" => loc, "required" => p[:required] == true }
            ex = p[:example]
            item["example"] = ex if ex.is_a?(String) || ex.is_a?(Numeric) || ex == true || ex == false
            item
          end
          entry["params"] = params unless params.empty?
          auth = Snippets.primary_auth(spec, op)
          if auth
            entry["auth"] = auth[:type] == "bearer" ? { "type" => "bearer" } : { "type" => auth[:type], "name" => auth[:name] }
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
