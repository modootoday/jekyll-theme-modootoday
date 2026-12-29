# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      Schema.register(Key.new(name: "lists", type: :map, keys: %w[link_chips titled_items], values: :bool,
                              message: "must be a map of link_chips and titled_items set to true or false"))
      Schema.register(Key.new(name: "external_links", type: :map, keys: %w[new_window icon], values: :bool,
                              message: "must be a map of new_window and icon set to true or false"))
      anchor_on = lambda do |ctx, path, v|
        list = ctx.mtc["components"]
        next unless v == true && list.is_a?(Array) && !list.map(&:to_s).include?("anchor")
        ctx.warns << "_config.yml: #{path}: true has no effect while modootoday.components leaves out anchor"
      end
      # zoom: true opens each raster image alone in its paragraph or figure in a popover (adr:modootoday/20261217045530).
      zoom_on = lambda do |ctx, path, v|
        list = ctx.mtc["components"]
        next unless v == true && list.is_a?(Array) && !list.map(&:to_s).include?("figure")
        ctx.warns << "_config.yml: #{path}: true has no effect while modootoday.components leaves out figure"
      end
      Schema.register(Key.new(name: "zoom", type: :bool, check: zoom_on))
      Schema.register(Key.new(name: "backlinks", type: :bool, message: "must be true or false"))
      Schema.register(Key.new(name: "link_preview", type: :bool, message: "must be true or false"))
      backlinks_graph_on = lambda do |ctx, path, v|
        next unless (v == true || v == "global") && ctx.mtc["backlinks"] != true

        ctx.warns << "_config.yml: #{path}: #{v} has no effect while modootoday.backlinks is not true"
      end
      Schema.register(Key.new(name: "backlinks_graph", type: :enum, enum: [true, false, "global"],
                              check: backlinks_graph_on, message: "must be true, false, or global"))
      Schema.register(Key.new(name: "code_run", type: :bool, message: "must be true or false"))
      Schema.register(Key.new(name: "code_annotations", type: :bool, message: "must be true or false"))
      Schema.register(Key.new(name: "code_line_numbers", type: :bool, message: "must be true or false"))
      Schema.register(Key.new(name: "doc_reading_time", type: :bool, message: "must be true or false"))
      # print: true links chrome/print.css; a map {size, header, footer, pdf} also links the paged print extensions.
      print_text = lambda do |ctx, path, key, val|
        unless val.is_a?(String) && !val.match?(/[\x00-\x1f\x7f]/)
          ctx.errs << "_config.yml: #{path}.#{key} must be a single-line string without control characters"
          return
        end
        ctx.errs << "_config.yml: #{path}.#{key} must not contain Sass interpolation \#{" if val.include?("\#{")
      end
      print_opts = lambda do |ctx, path, v|
        next if [true, false].include?(v)
        next ctx.errs << "_config.yml: #{path} must be true, false, or a map of size, header, footer, pdf, and binding" unless v.is_a?(Hash)
        extra = v.keys - %w[size header footer pdf binding]
        ctx.errs << "_config.yml: #{path} has unknown key(s) #{extra.join(', ')} (allowed: size, header, footer, pdf, binding)" unless extra.empty?
        if v.key?("size") && !%w[A4 Letter].include?(v["size"])
          ctx.errs << "_config.yml: #{path}.size must be A4 or Letter (got #{v['size'].inspect})"
        end
        print_text.call(ctx, path, "header", v["header"]) if v.key?("header")
        print_text.call(ctx, path, "footer", v["footer"]) if v.key?("footer")
        if v.key?("pdf") && ![true, false].include?(v["pdf"])
          ctx.errs << "_config.yml: #{path}.pdf must be true or false (got #{v['pdf'].inspect})"
        end
        if v.key?("binding") && ![true, false].include?(v["binding"])
          ctx.errs << "_config.yml: #{path}.binding must be true or false (got #{v['binding'].inspect})"
        end
      end
      Schema.register(Key.new(name: "print", type: :any, check: print_opts))
      Schema.register(Key.new(name: "heading_anchors", type: :bool, check: anchor_on,
                              message: "must be true or false (true links each ## and ### heading to itself)"))

      site_paths = lambda do |ctx, path, map|
        map.each do |k, v|
          ctx.errs << "_config.yml: #{path}.#{k} must be a site path like /#{k}/ (starts and ends with /)" unless Validate.ok?(Key.new(name: k, type: :site_path), v)
        end
      end
      Schema.register(Key.new(name: "archive", type: :map, keys: %w[tags categories],
                              message: "must be a map with tags: and/or categories: (archive page URLs)", check: site_paths))

      # Only the keys the checker reads are judged; the JSON-LD includes ignore the rest.
      schema_opts = lambda do |ctx, path, v|
        next unless v.is_a?(Hash)
        ctx.errs << "_config.yml: #{path}.faq must be auto or false (got #{v['faq'].inspect})" if v.key?("faq") && !["auto", false].include?(v["faq"])
        ctx.errs << "_config.yml: #{path}.strict must be true or false (got #{v['strict'].inspect})" if v.key?("strict") && ![true, false].include?(v["strict"])
      end
      Schema.register(Key.new(name: "schema", type: :off_or_map, check: schema_opts))

      robots_opts = lambda do |ctx, path, map|
        if map.key?("image_preview") && !%w[none standard large].include?(map["image_preview"])
          ctx.errs << "_config.yml: #{path}.image_preview must be none, standard or large (got #{map['image_preview'].inspect})"
        end
        if map.key?("bing_grounding") && !%w[allow disallow disallowextended].include?(map["bing_grounding"])
          ctx.errs << "_config.yml: #{path}.bing_grounding must be allow, disallow or disallowextended (got #{map['bing_grounding'].inspect})"
        end
        if map.key?("bing_training") && map["bing_training"] != "disallow"
          ctx.errs << "_config.yml: #{path}.bing_training must be disallow (got #{map['bing_training'].inspect})"
        end
      end
      Schema.register(Key.new(name: "robots", type: :map, keys: %w[image_preview bing_grounding bing_training],
                              message: "must be a map with image_preview, bing_grounding or bing_training", check: robots_opts))
    end
  end
end
