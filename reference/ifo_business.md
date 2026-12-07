# Return ifo business climate data

Return ifo business climate data

## Usage

``` r
ifo_business(
  type = c("germany", "sectors", "eastern", "saxony"),
  long_format = TRUE
)
```

## Source

<https://www.ifo.de/en/ifo-time-series>

## Arguments

- type:

  (`character(1)`)  
  Defaults to `"germany"`. One of:

  - `"germany"`: returns the ifo business climate index for Germany.

  - `"sectors"`: returns the ifo business climate index for different
    sectors.

  - `"eastern"`: returns the ifo business climate index for eastern
    Germany.

  - `"saxony"`: returns the ifo business climate index for Saxony.

- long_format:

  (`logical(1)`)  
  If `TRUE` return the data in long format. Only applies to `type`
  `"germany"` and `"sectors"`. Default `TRUE`.

## Value

A [`data.frame()`](https://rdrr.io/r/base/data.frame.html) containing
the monthly ifo business climate time series.

## Details

With `long_format = TRUE`, `type = "germany"` and `type = "sectors"`
return one observation per row in `value`. The other columns describe
each observation:

- `indicator`: climate, situation, or expectation.

- `series`: index or balance.

- `sector`: the sector, returned only for `type = "sectors"`.

For `type = "sectors"`, `sector = "industry"` corresponds to "Industry
and Trade" in the source. It is the only sector available as both an
index and a balance; all other sectors are balances.

For `type = "germany"`, `uncertainty` and `economic_expansion` repeat
across the six `indicator` and `series` combinations for each month.

## See also

The
[article](https://m-muecke.github.io/ifo/articles/getting-started.html)
for a reproducible example.

## Examples

``` r
if (FALSE) { # \dontrun{
business <- ifo_business("germany")
head(business)
} # }
```
