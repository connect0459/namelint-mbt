///|
pub fn severity_name(severity : @rule.Severity) -> String {
  match severity {
    Error => "error"
    Warn => "warn"
    Off => "off"
  }
}

///|
pub fn count_errors(diagnostics : Array[@rule.Diagnostic]) -> Int32 {
  diagnostics.filter(fn(d) { d.severity() == Error }).length()
}

///|
pub fn format_text(
  diagnostics : Array[@rule.Diagnostic],
  errors : Array[String],
  ignore_files~ : Array[String] = [],
) -> String {
  let lines : Array[String] = []
  for d in diagnostics {
    lines.push(
      "\{d.file()}:\{d.line()}:\{d.column()}: \{severity_name(d.severity())} [\{d.rule_id()}] \{d.message()}",
    )
  }
  for error in errors {
    lines.push("namelint: \{error}")
  }
  for file in ignore_files {
    lines.push("namelint: ignore file: \{file}")
  }
  if diagnostics.is_empty() {
    lines.push("No diagnostics")
  } else {
    let error_count = count_errors(diagnostics)
    let warning_count = diagnostics.length() - error_count
    lines.push(
      "Found \{diagnostics.length()} diagnostics (\{error_count} errors, \{warning_count} warnings)",
    )
  }
  lines.join("\n")
}

///|
pub fn format_json(
  diagnostics : Array[@rule.Diagnostic],
  errors : Array[String],
  ignore_files? : Array[String],
) -> String {
  let items = diagnostics.map(fn(d) {
    Json::object({
      "file": Json::string(d.file()),
      "line": Json::number(d.line().to_double()),
      "column": Json::number(d.column().to_double()),
      "severity": Json::string(severity_name(d.severity())),
      "rule": Json::string(d.rule_id()),
      "name": Json::string(d.name()),
      "message": Json::string(d.message()),
    })
  })
  let error_count = count_errors(diagnostics)
  let root : Map[String, Json] = {
    "diagnostics": Json::array(items),
    "summary": Json::object({
      "total": Json::number(diagnostics.length().to_double()),
      "errors": Json::number(error_count.to_double()),
      "warnings": Json::number((diagnostics.length() - error_count).to_double()),
    }),
    "errors": Json::array(errors.map(fn(e) { Json::string(e) })),
  }
  match ignore_files {
    Some(files) =>
      root["ignore_files"] = Json::array(
        files.map(fn(file) { Json::string(file) }),
      )
    None => ()
  }
  Json::object(root).stringify(indent=2)
}
