# frozen_string_literal: true

require "fileutils"
require "json"
require_relative "../source"

module Modootoday
  module Stubs
    module Search
      # Deterministic Int8 TF-IDF hash-projection vector shard generator (`--search-vectors`)
      # producing search-vec.json matching assets/js/modootoday/chrome/search/hybrid.js.
      module Vectors
        DIM = 32
        OUT_REL = "search-vec.json"

        module_function

        def tokenize(text)
          text.to_s.downcase.scan(/[a-z0-9\u0080-\uffff]{2,}/)
        end

        def fnv1a(str)
          h = 2_166_136_261
          str.each_byte do |b|
            h ^= b
            h = (h * 16_777_619) & 0xffffffff
          end
          h
        end

        def quantize_vec(counts, idf, dim: DIM)
          raw = Array.new(dim, 0.0)
          counts.each do |tok, tf|
            w = tf * (idf[tok] || 1.0)
            h = fnv1a(tok)
            idx = h % dim
            sign = ((h >> 8) & 1).zero? ? 1.0 : -1.0
            raw[idx] += sign * w
          end
          norm = Math.sqrt(raw.sum { |x| x * x })
          return Array.new(dim, 0) if norm <= 0.0

          raw.map { |x| ((x / norm) * 127.0).round.clamp(-127, 127) }
        end

        def build(pages, dim: DIM)
          df = Hash.new(0)
          parsed = pages.map do |p|
            toks = tokenize("#{p[:title]} #{p[:title]} #{p[:text]}")
            counts = Hash.new(0)
            toks.each { |t| counts[t] += 1 }
            counts.each_key { |t| df[t] += 1 }
            { url: p[:url], counts: counts }
          end
          n = [parsed.size, 1].max.to_f
          idf = df.transform_values { |c| Math.log((n + 1.0) / (c + 1.0)) + 1.0 }
          vocab = {}
          idf.keys.sort.each do |tok|
            h = fnv1a(tok)
            vocab[tok] = [h % dim, ((h >> 8) & 1).zero? ? 1 : -1]
          end
          docs = parsed.sort_by { |d| d[:url].to_s }.map { |d| { "url" => d[:url], "vec" => quantize_vec(d[:counts], idf, dim: dim) } }
          { "dim" => dim, "vocab" => vocab, "docs" => docs }
        end

        def load_pages(src)
          source = Source.new(src)
          source.pages.map do |pg|
            body = Markdown.body(File.read(source.path(pg.rel), encoding: "UTF-8", invalid: :replace, undef: :replace))
            { url: pg.url, title: pg.fm["title"].to_s, text: body }
          end
        end

        def run(src, opts)
          pages = load_pages(src)
          json = "#{JSON.generate(build(pages))}\n"
          dest = File.join(src, OUT_REL)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          same = File.file?(dest) && File.read(dest, encoding: "UTF-8") == json
          if mode == "write" && !same
            FileUtils.mkdir_p(File.dirname(dest))
            File.write(dest, json, encoding: "UTF-8")
          end
          action = same ? "ok" : (File.file?(dest) ? "update" : "create")
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["search-vectors"], changes: same ? [] : [{ path: OUT_REL, action: action, reason: "Int8 vector shard" }] })
          elsif !opts.include?("--quiet") || (mode == "check" && !same)
            puts "#{action} #{OUT_REL} (#{pages.size} docs, dim=#{DIM})"
          end
          mode == "check" && !same ? 1 : 0
        rescue ConfigError => e; warn("modootoday-stubs: #{e.message}"); 2
        end
      end
    end
  end
end