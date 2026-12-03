///|
fn example_report(
  name : String,
  directories : Array[String],
) -> (Int32, Array[String]) {
  let lines : Array[String] = []
  let paths = directories.map(fn(directory) { "examples/\{name}/\{directory}" })
  let code = @cli.run_to(
    [
      "namelint",
      "--no-global-gitignore",
      "--config",
      "examples/\{name}/namelint.json",
      ..paths,
    ],
    fn(line) { lines.push(line) },
  )
  let entries = lines[0]
    .split("\n")
    .map(fn(line) {
      let text = line.to_owned()
      match text.find("]") {
        Some(index) => text[:index + 1].to_owned()
        None => text
      }
    })
  (code, entries.collect())
}

///|
test "the Kotlin example reports what its README shows" {
  let (code, entries) = example_report("kotlin", ["src"])
  assert_eq(code, 1)
  assert_eq(entries, [
    "examples/kotlin/src/main/OrderService.kt:4:9: warn [type-metadata]", "examples/kotlin/src/main/OrderService.kt:5:9: warn [boolean-prefix]",
    "examples/kotlin/src/main/OrderService.kt:6:9: warn [negated-boolean]", "examples/kotlin/src/main/OrderService.kt:11:9: warn [synonym]",
    "examples/kotlin/src/main/OrderService.kt:11:35: error [abbreviation]", "examples/kotlin/src/main/OrderService.kt:13:9: warn [synonym]",
    "examples/kotlin/src/main/OrderService.kt:15:15: warn [single-letter-name]",
    "examples/kotlin/src/main/OrderService.kt:15:23: warn [single-letter-name]",
    "examples/kotlin/src/main/OrderService.kt:18:11: warn [interface-suffix]", "examples/kotlin/src/main/OrderService.kt:22:7: warn [acronym-case]",
    "examples/kotlin/src/test/OrderServiceTest.kt:6:26: error [abbreviation]", "Found 11 diagnostics (2 errors, 9 warnings)",
  ])
}

///|
test "the Swift example reports what its README shows" {
  let (code, entries) = example_report("swift", ["Sources", "Tests"])
  assert_eq(code, 1)
  assert_eq(entries, [
    "examples/swift/Sources/Catalog/CatalogViewController.swift:1:10: warn [interface-suffix]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:5:9: error [acronym-case]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:7:9: error [acronym-case]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:9:9: warn [boolean-prefix]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:11:9: warn [negated-boolean]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:15:10: warn [synonym]",
    "examples/swift/Sources/Catalog/CatalogViewController.swift:22:7: error [acronym-case]",
    "examples/swift/Tests/CatalogTests/CatalogViewControllerTests.swift:4:10: warn [abbreviation]",
    "examples/swift/Tests/CatalogTests/CatalogViewControllerTests.swift:4:26: warn [abbreviation]",
    "Found 9 diagnostics (3 errors, 6 warnings)",
  ])
}

///|
test "the PHP example reports what its README shows" {
  let (code, entries) = example_report("php", ["src", "tests"])
  assert_eq(code, 0)
  assert_eq(entries, [
    "examples/php/src/OrderRepository.php:3:11: warn [interface-suffix]", "examples/php/src/OrderRepository.php:9:20: warn [type-metadata]",
    "examples/php/src/OrderRepository.php:10:19: warn [boolean-prefix]", "examples/php/src/OrderRepository.php:14:21: warn [synonym]",
    "examples/php/src/OrderRepository.php:14:53: warn [negated-boolean]", "examples/php/src/OrderRepository.php:18:33: warn [single-letter-name]",
    "examples/php/src/OrderRepository.php:18:41: warn [single-letter-name]", "examples/php/src/OrderRepository.php:28:7: warn [acronym-case]",
    "examples/php/tests/OrderRepositoryTest.php:9:21: warn [abbreviation]", "examples/php/tests/OrderRepositoryTest.php:9:49: warn [abbreviation]",
    "Found 10 diagnostics (0 errors, 10 warnings)",
  ])
}

///|
test "the templates are valid configuration and vocabulary files" {
  let config = @fs.read_file_to_string("templates/namelint.json") catch {
    _ => abort("cannot read the configuration template")
  }
  let vocabulary = @fs.read_file_to_string("templates/vocabulary.json") catch {
    _ => abort("cannot read the vocabulary template")
  }
  let parsed = @config.Config::parse(config)
  assert_eq(parsed.vocabulary_path(), Some("vocabulary.json"))
  assert_eq(parsed.gitignore(), Some(true))
  assert_eq(@vocabulary.Vocabulary::parse(vocabulary).synonyms().length(), 0)
}
