# frozen_string_literal: true

module Modootoday
  module Check
    # IndexNow key files (layout: indexnow, adr:modootoday/20261217053444): the file name is the key, 8 to 128 letters, digits
    # or dashes; engines look for it at the host root, so a file in a folder or under a baseurl needs keyLocation in every ping.
    module IndexNow
      KEY = /\A[a-zA-Z0-9-]{8,128}\z/
      SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}

      module_function

      def call(ctx)
        files = Dir.glob("**/*.txt", base: ctx.src).reject { |r| r =~ SKIP }.select { |r| stub?(File.join(ctx.src, r)) }
        files.each { |r| file(ctx, r) }
        return if files.empty?

        base = ctx.site_cfg["baseurl"].to_s.chomp("/")
        ctx.warns << "#{files.first}: the IndexNow key file is served under baseurl #{base}, not at the host root; every ping must name it as keyLocation, and it covers only URLs under #{base}/" unless base.empty?
        ctx.warns << "#{files.join(', ')}: more than one IndexNow key file; a host needs one" if files.size > 1
      end

      def stub?(f)
        head = File.read(f, 4096).to_s
        return false unless head.start_with?("---")

        fm = (Markdown.fm(File.read(f)) rescue nil)
        fm.is_a?(Hash) && fm["layout"] == "indexnow"
      end

      def file(ctx, r)
        key = File.basename(r, ".txt")
        ctx.errs << "#{r}: an IndexNow key is 8 to 128 characters, only letters a-z and A-Z, digits and - (the file name is the key; got #{key.inspect})" unless KEY.match?(key)
        ctx.errs << "#{r}: a key file has no body; the layout prints the key from the file name" unless Markdown.body(File.read(File.join(ctx.src, r))).strip.empty?
        ctx.warns << "#{r}: engines look for the key file at the root (/#{File.basename(r)}); in a folder, every ping must name it as keyLocation" if r.include?("/")
      end
    end
  end
end
