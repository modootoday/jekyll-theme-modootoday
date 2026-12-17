## What and why

## Checklist

- [ ] `bundle exec rake test` passes on the GitHub Pages and Jekyll 4 gem sets
- [ ] Conventional Commit subjects; a commit whose type the changelog leaves out carries a `Changelog:` footer (`Changelog: none` for no user-visible change), and `ruby script/commit-check main..HEAD` passes
- [ ] `ruby script/changelog` run and its output amended into the commit (never edit Unreleased by hand)
- [ ] English docs updated first; `README.ko.md`, `README.ja.md` and the `*.ko.md` and `*.ja.md` pages beside them follow, stamped with `ruby script/docs-index --stamp`
- [ ] A change to the [public API](https://modootoday.github.io/jekyll-theme-modootoday/reference/api/) has a `Changelog:` line (and `Migration:` when a site must change), and a new rule, limit or public behaviour has an ADR
