test_that("ifo_url() returns expected result", {
  local_mocked_bindings(
    read_html = \(x) rvest::read_html(test_path("fixtures", "ifo-time-series.html"))
  )
  expected <- "https://www.ifo.de/en/download/ifo-business-climate-november-2026"
  expect_identical(ifo_url("germany"), expected)
  expect_identical(ifo_url("sectors"), expected)
  types <- c(
    "germany",
    "sectors",
    "eastern",
    "saxony",
    "export",
    "employment",
    "export_climate",
    "import_climate",
    "world",
    "euro",
    "vintage_germany",
    "vintage_industry",
    "vintage_manufacturing",
    "vintage_services",
    "vintage_trade",
    "vintage_wholesale",
    "vintage_retail",
    "vintage_construction"
  )
  lapply(types, \(type) expect_length(ifo_url(type), 1L))
})

test_that("ifo_url() errors if the page has no time series links", {
  html <- "<html><head><title>Client Challenge</title></head><body></body></html>"
  local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))
  expect_snapshot(ifo_url("germany"), error = TRUE)
})

test_that("ifo_url() finds the employment workbook by its title", {
  for (file in c("empl-e-202609.xlsx", "ifo-beschbaro-e-202608.xlsx")) {
    href <- paste0("/sites/default/files/secure/timeseries/", file)
    html <- sprintf(
      paste0(
        '<div class="paragraph--linkliste">',
        '<a href="%s" title="ifo Employment Barometer for Germany (September 2026)"></a>',
        "</div>"
      ),
      href
    )
    local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))

    expect_identical(ifo_url("employment"), paste0("https://www.ifo.de", href))
  }
})

test_that("ifo_url() finds the climate workbooks by their link text", {
  html <- paste0(
    '<div class="paragraph--linkliste">',
    '<a href="https://www.ifo.de/en/media/59084/download" title="Download">',
    "<span>ifo Export Climate September 2026</span></a>",
    '<a href="https://www.ifo.de/en/media/59043/download" title="Download">',
    "<span>ifo Import Climate September 2026</span></a>",
    "</div>"
  )
  local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))

  expect_identical(ifo_url("export_climate"), "https://www.ifo.de/en/media/59084/download")
  expect_identical(ifo_url("import_climate"), "https://www.ifo.de/en/media/59043/download")
})

test_that("ifo_url() finds the business and expectation workbooks by their link text", {
  texts <- c(
    germany = "ifo Business Climate (November 2026)",
    export = "ifo Export Expectations (November 2026)",
    eastern = "ifo Business Climate for Eastern Germany (November 2026)",
    saxony = "ifo Business Climate Saxony (November 2026).",
    export_climate = "ifo Export Climate October 2026"
  )
  hrefs <- paste0("https://www.ifo.de/en/download/", names(texts))
  links <- sprintf('<a href="%s" title="Download"><span>%s</span></a>', hrefs, texts)
  html <- sprintf('<div class="paragraph--linkliste">%s</div>', paste(links, collapse = ""))
  local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))

  for (type in names(texts)) {
    expect_identical(ifo_url(type), paste0("https://www.ifo.de/en/download/", type))
  }
  expect_identical(ifo_url("sectors"), "https://www.ifo.de/en/download/germany")
})

test_that("ifo_url() ignores non-breaking and repeated spaces in link titles", {
  html <- paste0(
    '<div class="paragraph--linkliste">',
    '<a href="https://www.ifo.de/en/download/germany" ',
    'title="ifo  Business\nClimate&nbsp;(November 2026)"></a>',
    "</div>"
  )
  local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))

  expect_identical(ifo_url("germany"), "https://www.ifo.de/en/download/germany")
})

test_that("ifo_url() finds the vintage workbooks", {
  files <- c(
    germany = "Germany",
    industry = "Industry_and_Trade",
    manufacturing = "Manufacturing",
    services = "Services",
    trade = "Trade",
    wholesale = "Wholesale_Trade",
    retail = "Retail_Trade",
    construction = "Construction"
  )
  links <- sprintf(
    '<a href="/sites/default/files/facts/vintage/%s-ifo-vintage.xlsx" title="%s"></a>',
    files,
    gsub("_", " ", files)
  )
  html <- sprintf('<div class="paragraph--linkliste">%s</div>', paste(links, collapse = ""))
  local_mocked_bindings(read_html = \(x) rvest::read_html(charToRaw(html)))

  for (type in names(files)) {
    expected <- sprintf(
      "https://www.ifo.de/sites/default/files/facts/vintage/%s-ifo-vintage.xlsx",
      files[[type]]
    )
    expect_identical(ifo_url(paste0("vintage_", type)), expected)
  }
})

test_that("ifo_file() downloads the workbook for a type", {
  local_mocked_bindings(ifo_url = \(type) paste0("https://example.org/", type, ".xlsx"))
  local_mocked_bindings(
    curl_download = \(url, destfile, ...) writeBin(charToRaw(paste0("PK\003\004", url)), destfile),
    .package = "curl"
  )

  path <- ifo_file("export")
  on.exit(unlink(path))
  expect_match(path, "\\.xlsx$")
  expect_identical(rawToChar(readBin(path, "raw", 100L)[-(1:4)]), "https://example.org/export.xlsx")
})

test_that("ifo_file() errors if the download is not a workbook", {
  local_mocked_bindings(
    ifo_url = \(type) "https://www.ifo.de/en/download/ifo-export-expectations-november-2026"
  )
  local_mocked_bindings(
    curl_download = \(url, destfile, ...) writeLines("<title>Client Challenge</title>", destfile),
    .package = "curl"
  )
  expect_snapshot(ifo_file("export"), error = TRUE)
})

test_that("ifo_expectation() drops rows without observations", {
  tab <- data.table(
    yearmonth = as.Date(c("2025-01-01", "2025-02-01", "2025-03-01")),
    x = c(1, 2, NA),
    y = c(1, NA, NA)
  )
  local_mocked_bindings(ifo_download = \(...) copy(tab))

  expect_identical(ifo_expectation("export"), setDF(tab[1:2]))
})

test_that("ifo_vintage() returns one observation per month and vintage", {
  sheet <- \(scale) {
    data.frame(
      Date = c("January 2005", "February 2005", "March 2005"),
      v2005m02 = scale * c(1, 2, NA),
      v2005m03 = scale * c(1.5, 2, 3)
    )
  }
  sheets <- list(Climate = sheet(1), Situation = sheet(10), Expectations = sheet(100))
  local_mocked_bindings(ifo_file = \(type) tempfile())
  local_mocked_bindings(read_xlsx = \(path, sheet, ...) sheets[[sheet]], .package = "readxl")

  tab <- ifo_vintage("germany")
  expect_named(tab, c("yearmonth", "vintage", "indicator", "series", "value"))
  expect_identical(nrow(tab), 15L)
  expect_identical(unique(tab$series), "index")
  expect_identical(unique(tab$indicator), c("climate", "situation", "expectation"))
  expect_identical(
    tab[tab$indicator == "climate", ],
    data.frame(
      yearmonth = as.Date(c("2005-01-01", "2005-01-01", "2005-02-01", "2005-02-01", "2005-03-01")),
      vintage = as.Date(c("2005-02-01", "2005-03-01", "2005-02-01", "2005-03-01", "2005-03-01")),
      indicator = "climate",
      series = "index",
      value = c(1, 1.5, 2, 2, 3),
      row.names = c(1L, 4L, 7L, 10L, 13L)
    )
  )

  expect_identical(unique(ifo_vintage("manufacturing")$series), "balance")
})

test_that("parse_monthname() parses month names", {
  expect_identical(
    parse_monthname(c("January 2005", "December 2025")),
    as.Date(c("2005-01-01", "2025-12-01"))
  )
  expect_identical(parse_monthname("Januar 2005"), as.Date(NA))
})

test_that("parse_yearmonth() parses monthly labels", {
  expect_identical(
    parse_yearmonth(c("01/2005", "07/2005", "12/2005")),
    as.Date(c("2005-01-01", "2005-07-01", "2005-12-01"))
  )
})

test_that("parse_yearmonth() parses quarterly labels", {
  expect_identical(
    parse_yearmonth(c("01/1990", "02/1990", "03/1990", "04/1990"), quarterly = TRUE),
    as.Date(c("1990-01-01", "1990-04-01", "1990-07-01", "1990-10-01"))
  )
})

test_that("parse_yearmonth() truncates dates to the start of the month", {
  expect_identical(
    parse_yearmonth(as.POSIXct(c("2005-01-15", "2005-02-28"), tz = "UTC")),
    as.Date(c("2005-01-01", "2005-02-01"))
  )
})

test_that("parse_yearmonth() returns NA for rows without a date", {
  labels <- c(NA, "01/1990", "Source: ifo Institute")
  expect_identical(parse_yearmonth(labels), as.Date(c(NA, "1990-01-01", NA)))
  expect_identical(parse_yearmonth(labels, quarterly = TRUE), as.Date(c(NA, "1990-01-01", NA)))
})
