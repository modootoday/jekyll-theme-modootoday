use jekyll_modootoday_core::{escape_html, DetailMeta};

use super::super::safe_href;

fn row(dt: &str, dd_html: &str) -> String {
    format!("<div><dt>{dt}</dt><dd>{dd_html}</dd></div>")
}

fn time_row(dt: &str, val: &str) -> String {
    let t = val.trim();
    if t.is_empty() {
        return String::new();
    }
    let e = escape_html(t);
    row(dt, &format!("<time datetime=\"{e}\">{e}</time>"))
}

/// Renders `_includes/modootoday/detail/facts.html` per detail kind.
pub(crate) fn render_facts(kind: &str, d: &DetailMeta, base: &str) -> String {
    let mut f = String::new();
    match kind {
        "project" | "case-study" => {
            if !d.client.trim().is_empty() {
                f.push_str(&row("Client", &escape_html(d.client.trim())));
            }
            if !d.role.trim().is_empty() {
                f.push_str(&row("Role", &escape_html(d.role.trim())));
            }
            if !d.year.trim().is_empty() {
                f.push_str(&row("Year", &escape_html(d.year.trim())));
            }
            if !d.stack.is_empty() {
                let items: String = d
                    .stack
                    .iter()
                    .map(|s| format!("<li>{}</li>", escape_html(s)))
                    .collect();
                f.push_str(&row(
                    "Stack",
                    &format!("<ul class=\"mt-detail-tags\">{items}</ul>"),
                ));
            }
            if !d.links.is_empty() {
                let items: String = d
                    .links
                    .iter()
                    .filter_map(|l| {
                        safe_href(&l.url, base).map(|href| {
                            let tw = if l.new_window {
                                " target=\"_blank\" rel=\"noopener noreferrer\""
                            } else {
                                ""
                            };
                            format!(
                                "<li><a href=\"{href}\"{tw}>{}</a></li>",
                                escape_html(&l.label)
                            )
                        })
                    })
                    .collect();
                if !items.is_empty() {
                    f.push_str(&row(
                        "Links",
                        &format!("<ul class=\"mt-detail-links\">{items}</ul>"),
                    ));
                }
            }
        }
        "job" => {
            if !d.location.trim().is_empty() {
                f.push_str(&row("Location", &escape_html(d.location.trim())));
            }
            if !d.employment.is_empty() {
                let joined = d
                    .employment
                    .iter()
                    .map(|s| escape_html(s))
                    .collect::<Vec<_>>()
                    .join(", ");
                f.push_str(&row("Employment", &joined));
            }
            if !d.salary.trim().is_empty() {
                f.push_str(&row("Salary", &escape_html(d.salary.trim())));
            }
            f.push_str(&time_row("Posted", &d.date));
            f.push_str(&time_row("Deadline", &d.deadline));
        }
        "event" => {
            f.push_str(&time_row("Starts", &d.starts));
            f.push_str(&time_row("Ends", &d.ends));
            if !d.venue.trim().is_empty() {
                let addr = if d.address.trim().is_empty() {
                    String::new()
                } else {
                    format!("<br>{}", escape_html(d.address.trim()))
                };
                f.push_str(&row(
                    "Venue",
                    &format!("{}{addr}", escape_html(d.venue.trim())),
                ));
            }
            if let Some(href) = safe_href(&d.online, base) {
                let label = escape_html(
                    d.online
                        .trim()
                        .strip_prefix("https://")
                        .unwrap_or(d.online.trim()),
                );
                f.push_str(&row("Online", &format!("<a href=\"{href}\">{label}</a>")));
            }
            if !d.price.trim().is_empty() {
                f.push_str(&row("Price", &escape_html(d.price.trim())));
            }
        }
        "episode" => {
            f.push_str(&time_row("Posted", &d.date));
            if !d.duration.trim().is_empty() {
                f.push_str(&row(
                    "Duration",
                    &format!("{} min", escape_html(d.duration.trim())),
                ));
            }
        }
        _ => {}
    }
    if f.is_empty() {
        String::new()
    } else {
        format!("<dl class=\"mt-detail-facts\">{f}</dl>")
    }
}
