# frozen_string_literal: true
# Default development bundle: plain Jekyll 4. For the GitHub Pages stack use
#   BUNDLE_GEMFILE=gemfiles/github-pages.gemfile bundle install
source "https://rubygems.org"
gemspec
gem "jekyll", "~> 4.4"
# front-matter-less twin mode (modootoday.twins: source); GitHub Pages ships both by default
gem "jekyll-optional-front-matter", "~> 0.3.2", group: :jekyll_plugins
gem "jekyll-titles-from-headings", "~> 0.5.3", group: :jekyll_plugins
# the other plugins docs/_config.yml and the starters name, at the github-pages 232 versions
gem "jekyll-sitemap", "1.4.0"
gem "jekyll-relative-links", "0.9.2"
gem "webrick"
# Liquid 4.0.4 requires bigdecimal without declaring it, and Ruby 3.4 no longer ships it as a default gem.
gem "bigdecimal"
gem "minitest", ">= 5"
gem "rake"
