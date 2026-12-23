// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "connect0459/namelint"

version = "0.0.1"

readme = "README.mbt.md"

repository = "https://github.com/connect0459/namelint-mbt"

license = "Apache-2.0"

keywords = [ "linter", "naming", "kotlin", "swift", "php" ]

description = "A naming linter for Kotlin, Swift, and PHP, based on the principles of Naming Things"

source = "src"

import {
  "moonbitlang/x@0.5.10",
}
