# frozen_string_literal: true

require_relative "../../image_size"

module Modootoday
  module Check
    module AAA
      # Backwards-compatible delegate to Modootoday::ImageSize.
      module ImageSize
        module_function

        def read(path) = Modootoday::ImageSize.read(path)
        def png(bytes) = Modootoday::ImageSize.png(bytes)
        def gif(bytes) = Modootoday::ImageSize.gif(bytes)
        def webp(bytes) = Modootoday::ImageSize.webp(bytes)
        def jpeg(bytes) = Modootoday::ImageSize.jpeg(bytes)
        def avif(bytes) = Modootoday::ImageSize.avif(bytes)
        def svg(text) = Modootoday::ImageSize.svg(text)
      end
    end
  end
end
