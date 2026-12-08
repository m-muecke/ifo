# ifo (development version)

# ifo 0.3.3

* `ifo_business()` and `ifo_expectation("export")` work again after ifo moved the business climate, export expectations, Eastern Germany, and Saxony workbooks to generic download links. The workbooks are now found by their link text.

# ifo 0.3.2

* `ifo_climate("import")` and `ifo_climate("export")` work again after ifo moved both workbooks to generic download links. The workbooks are now found by their link text.

# ifo 0.3.1

* `ifo_expectation("employment")` works again after ifo renamed the employment workbook. The workbook is now found by its link title, which has stayed stable across filename changes.

# ifo 0.3.0

## Breaking changes

* `ifo_business()` sorts the long format output by `yearmonth`. Previously rows were grouped by indicator and series.
* `ifo_climate("export")` names the climate column `climate` instead of `ifo_climate`, matching `ifo_climate("import")`.

## New features and bug fixes

* `ifo_expectation("employment")` finds the current employment workbook after ifo changed its filename.
* `ifo_expectation()` no longer returns rows without observations.
* New `ifo_vintage()` returns the real-time vintages of the ifo business climate for Germany and its sectors.

# ifo 0.2.5

* Trailing undated rows used for workbook footnotes are no longer returned.
* `ifo_business()` no longer emits coercion warnings for `type = "eastern"` and `type = "saxony"`.
* `ifo_business("sectors")` now labels the industry index and balance columns correctly.
* `ifo_climate("world")` and `ifo_climate("euro")` now return quarter-start dates instead of treating quarter labels as months.
* `ifo_expectation("export")` no longer drops the first observation.

# ifo 0.2.4

* Clearer error when the ifo website returns multiple urls for a single type.

# ifo 0.2.3

* `ifo_expectation()` now returns column `expectation` instead of the
  misspelled `expecation`.

# ifo 0.2.2

* Documentation improvements.

# ifo 0.2.1

* Adjust to new ifo website urls.

# ifo 0.2.0

* Move to curl package for HTTP requests.

# ifo 0.1.0

* Initial CRAN submission.
