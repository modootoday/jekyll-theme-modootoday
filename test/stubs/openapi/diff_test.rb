# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../../lib/modootoday/stubs"

# Tests for deterministic OpenAPI breaking-change diff CLI (--openapi-diff=OLD:NEW).
class OpenApiDiffTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  OLD_SPEC = <<~YAML
    openapi: "3.1.0"
    info: {title: Widget API, version: "1.0.0"}
    paths:
      /widgets:
        get:
          parameters:
            - {name: q, in: query, required: false, schema: {type: string}}
          responses:
            "200":
              description: OK
              content:
                application/json:
                  schema:
                    type: object
                    required: [id]
                    properties:
                      id: {type: string}
                      status: {type: string, enum: [open]}
                      count: {type: integer}
                      note: {type: ["string", "null"]}
        post:
          requestBody:
            required: false
            content:
              application/json:
                schema:
                  type: object
                  properties:
                    price: {type: integer}
                    role: {type: string, enum: [user, admin]}
          responses:
            "201": {description: Created}
      /legacy:
        delete:
          responses:
            "204": {description: Gone}
    webhooks:
      widgetUpdated:
        post:
          requestBody:
            content:
              application/json:
                schema:
                  type: object
                  required: [id]
                  properties:
                    id: {type: string}
  YAML

  NEW_SPEC = <<~YAML
    openapi: "3.1.0"
    info: {title: Widget API, version: "2.0.0"}
    security:
      - bearerAuth: []
    paths:
      /widgets:
        get:
          deprecated: true
          parameters:
            - {name: q, in: query, required: true, schema: {type: string}}
            - {name: tenant, in: header, required: true, schema: {type: string}}
          responses:
            "200":
              description: OK
              content:
                application/json:
                  schema:
                    type: object
                    properties:
                      id: {type: string}
                      status: {type: string, enum: [open, closed]}
                      count: {type: number}
                      note: {type: string}
                      extra: {type: boolean}
        post:
          requestBody:
            required: true
            content:
              application/json:
                schema:
                  type: object
                  required: [title]
                  properties:
                    title: {type: string}
                    price: {type: number}
                    role: {type: string, enum: [user]}
          responses:
            "201": {description: Created}
      /health:
        get:
          responses:
            "200": {description: OK}
    webhooks:
      widgetUpdated:
        post:
          requestBody:
            content:
              application/json:
                schema:
                  type: object
                  properties:
                    added: {type: string}
  YAML

  def test_detects_contravariant_request_and_covariant_response_and_webhook_changes
    Dir.mktmpdir do |d|
      File.write(File.join(d, "v1.yml"), OLD_SPEC)
      File.write(File.join(d, "v2.yml"), NEW_SPEC)

      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=v1.yml:v2.yml", "--json", "--check")
      assert_equal 1, st.exitstatus, out
      data = JSON.parse(out)
      breaking_codes = data["breaking"].map { |f| f["code"] }
      non_breaking_codes = data["non_breaking"].map { |f| f["code"] }

      assert_includes breaking_codes, "path_removed"
      assert_includes breaking_codes, "parameter_became_required"
      assert_includes breaking_codes, "required_parameter_added"
      assert_includes breaking_codes, "request_body_became_required"
      assert_includes breaking_codes, "request_required_property_added"
      assert_includes breaking_codes, "schema_enum_removed"
      assert_includes breaking_codes, "schema_enum_added"
      assert_includes breaking_codes, "response_property_removed"
      assert_includes breaking_codes, "property_became_optional"
      assert_includes breaking_codes, "schema_type_changed"
      assert_includes breaking_codes, "security_required_added"

      # Widening request integer->number is non-breaking; adding response property and deprecating are non-breaking
      assert_includes non_breaking_codes, "schema_type_widened"
      assert_includes non_breaking_codes, "response_property_added"
      assert_includes non_breaking_codes, "path_added"
      assert_includes non_breaking_codes, "operation_deprecated"
      assert_includes non_breaking_codes, "schema_nullable_removed"
      assert data["breaking"].any? { |f| f["scope"] == "webhook" && f["code"] == "response_property_removed" }
    end
  end

  def test_writes_markdown_report_and_handles_clean_diff_and_errors
    Dir.mktmpdir do |d|
      File.write(File.join(d, "v1.yml"), OLD_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=v1.yml:v1.yml", "--out=reports", "--write")
      assert st.success?, out
      md = File.read(File.join(d, "reports/diff.md"))
      assert_includes md, "No differences detected."
      refute_match(/<\/?[a-z]+/i, md)

      _, st_ok = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=v1.yml:v1.yml", "--out=reports", "--check")
      assert_equal 0, st_ok.exitstatus

      File.write(File.join(d, "reports/diff.md"), "stale\n")
      _, st_drift = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=v1.yml:v1.yml", "--out=reports", "--check")
      assert_equal 1, st_drift.exitstatus

      _, st_bad = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=onlyone")
      assert_equal 2, st_bad.exitstatus

      _, st_trav = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=v1.yml:v1.yml", "--out=../escape")
      assert_equal 3, st_trav.exitstatus

      # Ancestor symlink rejection on input spec paths
      outside = Dir.mktmpdir
      File.write(File.join(outside, "v1.yml"), OLD_SPEC)
      File.symlink(outside, File.join(d, "symdir"))
      _, st_sym_in = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi-diff=symdir/v1.yml:v1.yml")
      assert_equal 3, st_sym_in.exitstatus
      FileUtils.rm_rf(outside)
    end
  end
end
