# frozen_string_literal: true

require "json"
require "socket"

module Modootoday
  module Dev
    # Dev-only loopback check overlay (adr:modootoday/20261225014505).
    # Serves escaped HTML/JSON check status on 127.0.0.1/localhost/::1 only; never touches _site/.
    module Overlay
      LOOPBACK_HOSTS = %w[127.0.0.1 localhost ::1].freeze
      ESCAPES = { "&" => "&amp;", "<" => "&lt;", ">" => "&gt;", '"' => "&quot;", "'" => "&#39;" }.freeze
      CSP = "default-src 'none'; style-src 'unsafe-inline'"

      module_function

      def loopback?(host)
        LOOPBACK_HOSTS.include?(host.to_s.strip.downcase)
      end

      def assert_loopback!(host)
        return host if loopback?(host)

        raise ArgumentError, "overlay requires loopback host (127.0.0.1, localhost, or ::1), got #{host.inspect}"
      end

      def escape_html(text)
        text.to_s.gsub(/[&<>"']/) { |ch| ESCAPES.fetch(ch) }
      end

      def payload(results, host: "127.0.0.1")
        assert_loopback!(host)
        items = Array(results).map do |r|
          { "name" => r[:name].to_s, "ok" => r[:ok] == true, "detail" => r[:detail].to_s }
        end
        { "loopback_only" => true, "host" => host, "ok" => items.all? { |i| i["ok"] }, "checks" => items }
      end

      def render_json(results, host: "127.0.0.1")
        "#{JSON.generate(payload(results, host: host))}\n"
      end

      def render_html(results, host: "127.0.0.1")
        data = payload(results, host: host)
        badge = data["ok"] ? "PASS" : "DRIFT"
        rows = data["checks"].map do |c|
          st = c["ok"] ? "OK" : "DRIFT"
          det = escape_html(c["detail"])
          "<tr><td>#{escape_html(c['name'])}</td><td>#{st}</td><td><pre>#{det}</pre></td></tr>"
        end.join("\n")
        <<~HTML
          <!doctype html>
          <html lang="en">
          <head>
          <meta charset="utf-8">
          <title>modootoday dev overlay (#{badge})</title>
          <style>body{font:14px/1.5 ui-sans-serif,system-ui,sans-serif;margin:1.5rem}table{border-collapse:collapse;width:100%}th,td{border:1px solid #cbd5e1;padding:.5rem;text-align:left;vertical-align:top}pre{margin:0;white-space:pre-wrap;font-size:12px}</style>
          </head>
          <body>
          <h1>Dev Check Overlay: #{badge}</h1>
          <p>Loopback only (#{escape_html(host)}). Production output is unchanged.</p>
          <table><thead><tr><th>Check</th><th>Status</th><th>Details</th></tr></thead><tbody>
          #{rows}
          </tbody></table>
          </body>
          </html>
        HTML
      end

      def http_response(req_line, results, host:)
        method, path = req_line.to_s.split(" ", 3)
        return ["405 Method Not Allowed", "text/plain; charset=utf-8", "Method Not Allowed\n"] unless method == "GET"

        case path
        when "/", "/index.html"
          ["200 OK", "text/html; charset=utf-8", render_html(results, host: host)]
        when "/status.json"
          ["200 OK", "application/json; charset=utf-8", render_json(results, host: host)]
        else
          ["404 Not Found", "text/plain; charset=utf-8", "Not Found\n"]
        end
      end

      def start_server(host: "127.0.0.1", port: 4001, provider:)
        assert_loopback!(host)
        server = TCPServer.new(host, port)
        thread = Thread.new do
          loop do
            sock = server.accept
            begin
              req_line = sock.gets("\n", 4096)&.strip
              status, ctype, body = http_response(req_line, provider.call, host: host)
              sock.write("HTTP/1.1 #{status}\r\nContent-Type: #{ctype}\r\nContent-Length: #{body.bytesize}\r\n" \
                         "Content-Security-Policy: #{CSP}\r\nX-Content-Type-Options: nosniff\r\n" \
                         "Cache-Control: no-store\r\nConnection: close\r\n\r\n#{body}")
            ensure
              sock.close
            end
          end
        rescue IOError, Errno::EBADF
          nil
        end
        [server, thread]
      end
    end
  end
end
