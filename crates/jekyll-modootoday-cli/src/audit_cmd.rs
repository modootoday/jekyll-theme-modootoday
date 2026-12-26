use jekyll_modootoday_audit::{
    audit_site_with_config, check_freshness, check_llms_budget, render_sarif, AuditConfig,
};
use jekyll_modootoday_core::Envelope;

use crate::args::{err_json, take_opt};

pub(crate) fn cmd_audit(args: &[String]) -> Result<String, (u8, String)> {
    let (baseurl, rest) = take_opt(args, "--baseurl")?;
    let (budget_opt, rest) = take_opt(&rest, "--llms-budget")?;
    let (fresh_opt, rest) = take_opt(&rest, "--freshness")?;
    let (report_fmt, pos) = take_opt(&rest, "--report")?;
    let budget = match budget_opt {
        Some(b) => {
            let n = b
                .parse::<usize>()
                .map_err(|_| (2, err_json("invalid_input", "invalid --llms-budget")))?;
            if n == 0 {
                return Err((2, err_json("invalid_input", "--llms-budget must be >= 1")));
            }
            Some(n)
        }
        None => None,
    };
    let max_days = match fresh_opt {
        Some(d) => Some(
            d.parse::<u64>()
                .map_err(|_| (2, err_json("invalid_input", "invalid --freshness")))?,
        ),
        None => None,
    };
    let fmt = report_fmt.as_deref().unwrap_or("json");
    if fmt != "json" && fmt != "sarif" {
        return Err((
            2,
            err_json("invalid_input", "--report must be json or sarif"),
        ));
    }
    let cfg = AuditConfig {
        site_dir: pos
            .first()
            .map(String::as_str)
            .unwrap_or("_site")
            .to_owned(),
        baseurl: baseurl.unwrap_or_default(),
    };
    let mut report =
        audit_site_with_config(&cfg).map_err(|e| (1, err_json(e.code(), &e.to_string())))?;
    let mut extra = Vec::new();
    if let Some(b) = budget {
        extra.extend(
            check_llms_budget(&cfg.site_dir, b)
                .map_err(|e| (1, err_json(e.code(), &e.to_string())))?,
        );
    }
    if let Some(d) = max_days {
        extra.extend(
            check_freshness(&cfg.site_dir, d)
                .map_err(|e| (1, err_json(e.code(), &e.to_string())))?,
        );
    }
    for f in extra {
        if f.severity == "error" {
            report.errors += 1;
        } else {
            report.warnings += 1;
        }
        report.findings.push(f);
    }
    let out = if fmt == "sarif" {
        render_sarif(&report)
    } else {
        serde_json::to_string(&Envelope::ok(&report)).map_err(|e| (1, e.to_string()))?
    };
    if report.errors > 0 {
        Err((1, out))
    } else {
        Ok(out)
    }
}
