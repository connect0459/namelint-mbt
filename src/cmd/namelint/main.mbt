///|
#cfg(target="js")
fn cli_args() -> Array[String] {
  let args = @env.args()
  if args.is_empty() {
    []
  } else {
    args[1:].to_owned()
  }
}

///|
#cfg(not(target="js"))
fn cli_args() -> Array[String] {
  @env.args()
}

///|
fn main {
  let code = @cli.run_to(cli_args(), fn(line) { println(line) })
  if code != 0 {
    @env.exit(code)
  }
}
