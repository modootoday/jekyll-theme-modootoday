# frozen_string_literal: true

require "minitest/autorun"
require_relative "../../../lib/modootoday/stubs/openapi/schema_tree"

class SchemaTreeTest < Minitest::Test
  ST = Modootoday::Stubs::OpenAPI::SchemaTree

  def test_renders_nested_properties_and_required_flags
    doc = {
      "components" => {
        "schemas" => {
          "User" => {
            "type" => "object",
            "required" => ["id"],
            "properties" => {
              "id" => { "type" => "string", "format" => "uuid", "description" => "User ID" },
              "name" => { "type" => "string" }
            }
          }
        }
      }
    }
    html = ST.render_html(doc, { "$ref" => "#/components/schemas/User" }, title: "User schema")
    assert_includes html, "<details class=\"mt-schema-tree\"><summary>User schema</summary>"
    assert_includes html, "<code>id</code>: <code>string(uuid)</code> <em>(required)</em>"
    assert_includes html, "User ID"
  end

  def test_detects_circular_refs_and_escapes_html
    doc = {
      "components" => {
        "schemas" => {
          "Node" => {
            "type" => "object",
            "properties" => {
              "label" => { "type" => "string", "description" => "<script>alert(1)</script>" },
              "next" => { "$ref" => "#/components/schemas/Node" }
            }
          }
        }
      }
    }
    html = ST.render_html(doc, { "$ref" => "#/components/schemas/Node" })
    assert_includes html, "[circular $ref: Node]"
    refute_includes html, "<script>"
    assert_includes html, "&lt;script&gt;"
  end

  def test_enforces_max_depth_cap
    nested = { "type" => "object", "properties" => { "v" => { "type" => "string" } } }
    8.times { nested = { "type" => "object", "properties" => { "c" => nested } } }
    html = ST.render_html({}, nested, max_depth: 6)
    assert_includes html, "[max depth reached]"
  end

  def test_handles_unresolved_ref_and_empty_schema
    assert_equal "", ST.render_html({}, {})
    assert_includes ST.render_html({}, { "$ref" => "#/components/schemas/Missing" }), "[unresolved $ref: Missing]"
  end

  def test_render_markdown_emits_no_raw_html_and_handles_cycles
    doc = {
      "components" => {
        "schemas" => {
          "Item" => {
            "type" => "object",
            "required" => ["id"],
            "properties" => {
              "id" => { "type" => "string", "description" => "<b>bad</b>" },
              "tags" => { "type" => "array", "items" => { "type" => "string" } },
              "self" => { "$ref" => "#/components/schemas/Item" }
            }
          }
        }
      }
    }
    md = ST.render_markdown(doc, { "$ref" => "#/components/schemas/Item" }, title: "Request schema tree")
    refute_match(/<\/?[a-z]+/i, md)
    assert_includes md, "#### Request schema tree"
    assert_includes md, "- `id`: `string` *(required)*"
    assert_includes md, "`array[string]`"
    assert_includes md, "[circular $ref: Item]"
    assert_includes md, "&lt;b&gt;bad&lt;/b&gt;"
  end

  def test_type_label_guards_cyclic_array_items
    cyc = { "type" => "array" }
    cyc["items"] = cyc
    assert_kind_of String, ST.type_label(cyc)
  end
end
