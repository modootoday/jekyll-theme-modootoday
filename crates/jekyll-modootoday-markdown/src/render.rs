use std::collections::HashMap;

use jekyll_modootoday_core::{MarkdownResult, RenderedHeading};
use pulldown_cmark::{html, CodeBlockKind, Event, Options, Parser, Tag, TagEnd};

use crate::code::render_code_block;
use crate::extract::normalize_outbound_link;
use crate::footnotes::{render_fn_ref, render_footnotes_block};
use crate::math::{render_display_math, render_inline_math};
use crate::render_helpers::{flush_events, push_out, render_heading_html};
use crate::slug::SlugRegistry;

pub fn parser_options() -> Options {
    Options::ENABLE_TABLES
        | Options::ENABLE_FOOTNOTES
        | Options::ENABLE_STRIKETHROUGH
        | Options::ENABLE_TASKLISTS
        | Options::ENABLE_HEADING_ATTRIBUTES
        | Options::ENABLE_MATH
        | Options::ENABLE_DEFINITION_LIST
}

/// Renders Markdown to Kramdown-compatible HTML while extracting headings and links in 1 pass.
pub fn render_with_meta(id: &str, source: &str) -> MarkdownResult {
    let mut out = String::with_capacity(source.len().saturating_mul(2));
    let mut headings = Vec::new();
    let mut links = Vec::new();
    let mut slugs = SlugRegistry::new();
    let mut fn_nums: HashMap<String, usize> = HashMap::new();
    let mut fn_order: Vec<(String, String)> = Vec::new();
    let mut active_fn: Option<(String, String)> = None;
    let mut in_code: Option<(String, String)> = None;
    let mut in_heading: Option<(u8, Option<String>, String, Vec<Event<'_>>)> = None;
    let mut evs: Vec<Event<'_>> = Vec::new();

    for ev in Parser::new_ext(source, parser_options()) {
        if let Some((ref info, ref mut code)) = in_code {
            match ev {
                Event::End(TagEnd::CodeBlock) => {
                    push_out(
                        &mut active_fn,
                        &mut evs,
                        &mut out,
                        render_code_block(info, code),
                    );
                    in_code = None;
                }
                Event::Text(t) => code.push_str(&t),
                _ => {}
            }
            continue;
        }
        if let Some((lvl, ref hid, ref mut txt, ref mut hevs)) = in_heading {
            match ev {
                Event::End(TagEnd::Heading(_)) => {
                    let slug = slugs.unique(txt, hid.as_deref());
                    let h = render_heading_html(lvl, &slug, hevs);
                    headings.push(RenderedHeading {
                        level: lvl,
                        id: slug,
                        text: txt.trim().to_owned(),
                    });
                    push_out(&mut active_fn, &mut evs, &mut out, h);
                    in_heading = None;
                }
                Event::Text(ref t) | Event::Code(ref t) => {
                    txt.push_str(t);
                    hevs.push(ev);
                }
                _ => hevs.push(ev),
            }
            continue;
        }
        match ev {
            Event::Start(Tag::CodeBlock(kind)) => {
                flush_events(&mut active_fn, &mut evs, &mut out);
                let info = match kind {
                    CodeBlockKind::Fenced(s) => s.to_string(),
                    CodeBlockKind::Indented => String::new(),
                };
                in_code = Some((info, String::new()));
            }
            Event::Start(Tag::Heading { level, id: hid, .. }) => {
                flush_events(&mut active_fn, &mut evs, &mut out);
                in_heading = Some((
                    level as u8,
                    hid.map(|s| s.to_string()),
                    String::new(),
                    Vec::new(),
                ));
            }
            Event::Start(Tag::Link { ref dest_url, .. }) => {
                if let Some(norm) = normalize_outbound_link(dest_url) {
                    links.push(norm);
                }
                evs.push(ev);
            }
            Event::Start(Tag::FootnoteDefinition(label)) => {
                flush_events(&mut active_fn, &mut evs, &mut out);
                active_fn = Some((label.to_string(), String::new()));
            }
            Event::End(TagEnd::FootnoteDefinition) => {
                if let Some((label, mut body)) = active_fn.take() {
                    html::push_html(&mut body, evs.drain(..));
                    fn_order.push((label, body));
                }
            }
            Event::FootnoteReference(label) => {
                let next = fn_nums.len() + 1;
                let num = *fn_nums.entry(label.to_string()).or_insert(next);
                push_out(
                    &mut active_fn,
                    &mut evs,
                    &mut out,
                    render_fn_ref(&label, num),
                );
            }
            Event::DisplayMath(tex) => {
                push_out(
                    &mut active_fn,
                    &mut evs,
                    &mut out,
                    render_display_math(&tex),
                );
            }
            Event::InlineMath(tex) => {
                push_out(&mut active_fn, &mut evs, &mut out, render_inline_math(&tex));
            }
            other => evs.push(other),
        }
    }
    flush_events(&mut active_fn, &mut evs, &mut out);
    if !fn_order.is_empty() {
        out.push_str(&render_footnotes_block(&fn_order));
    }
    MarkdownResult {
        id: id.to_owned(),
        html: out,
        headings,
        links,
    }
}

pub fn render_markdown(source: &str) -> String {
    render_with_meta("", source).html
}
