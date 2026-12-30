# Evaluating the ifo Business Climate as a leading indicator

Firms report their current situation and expectations before official
statistics become available, so the ifo Business Climate may reveal
changes in economic activity earlier. We test this claim by adapting the
evaluation framework of [Hüfner and Schröder
(2002)](https://ftp.zew.de/pub/zew-docs/dp/dp0256.pdf). This article
revisits the main qualitative tests with current data rather than
reproducing the original samples or forecast tables. [Lehmann
(2023)](https://link.springer.com/article/10.1007/s41549-022-00079-5)
provides a broader review of the forecasting evidence from the ifo
Business Survey.

Following [Fritsche and Stephan
(2000)](https://www.diw.de/documents/publikationen/73/diw_01.c.38582.de/dp207.pdf),
we ask whether the ifo index satisfies three criteria of a good leading
indicator:

1.  **Co-movement.** The indicator should move with industrial
    production.
2.  **Predictive content.** The relationship should be statistically
    significant and stable over time, and the indicator should improve
    on a simple autoregressive model of activity.
3.  **Forecast value.** Including the indicator should improve
    out-of-sample forecasts relative to a naive benchmark.

We use the ifo Business Climate together with the German industrial
production index. Both series are monthly, so no mixed-frequency
modeling is needed. We download industrial production from the Deutsche
Bundesbank with the [bbk](https://m-muecke.github.io/bbk/) package.

``` r

library(ifo)
library(bbk)
library(data.table)
library(ggplot2)

theme_ifo <- function(...) {
  theme_minimal(...) +
    theme(
      legend.title = element_blank(),
      legend.position = "top",
      plot.title = element_text(face = "bold"),
      plot.caption = element_text(hjust = 0, vjust = 0, size = 8, margin = margin(10, 0, 0, 0)),
      panel.grid.major.y = element_line(color = "black", linewidth = 0.2),
      panel.grid.major.x = element_blank(),
      panel.grid.minor = element_blank(),
      axis.text = element_text(color = "black"),
      axis.title = element_blank(),
      plot.margin = margin(10, 10, 10, 10)
    )
}
```

### Assembling the data

The ifo Business Climate for Germany comes in long format. We keep the
headline *index* values and reshape climate, situation, and expectations
into columns.

``` r

survey_long <- setDT(ifo_business("germany"))
survey <- dcast(survey_long[series == "index"], yearmonth ~ indicator, value.var = "value")
head(survey)
#> Key: <yearmonth>
#>     yearmonth climate expectation situation
#>        <Date>   <num>       <num>     <num>
#> 1: 2005-01-01    92.2        97.2      87.5
#> 2: 2005-02-01    92.0        96.2      88.0
#> 3: 2005-03-01    90.1        94.5      85.8
#> 4: 2005-04-01    89.9        93.7      86.3
#> 5: 2005-05-01    89.4        92.7      86.2
#> 6: 2005-06-01    89.4        93.2      85.7
```

German industrial production (producing sector excluding construction,
calendar and seasonally adjusted, 2021 = 100) is a single Bundesbank
series. We convert the level index into a **year-on-year growth rate**,
the transformation used by Hüfner and Schröder as their measure of
economic activity.

``` r

ip <- bbk_data("BBDE1", key = "M.DE.Y.BAA1.A2P100000.G.C.I21.A") |>
  setorder(date) |>
  _[, .(yearmonth = date, ip_growth = 100 * (value / shift(value, 12L) - 1))]

activity <- survey[ip, on = "yearmonth", nomatch = 0L]
```

The production series reaches back to 1991, but the ifo index for
Germany as a whole starts in January 2005, so the overlapping sample
runs from January 2005 to October 2026 (262 months). The numbers in the
text update whenever the article is rebuilt, while the interpretation
was written with data through October 2026.

### Criterion 1: co-movement

Plotting the ifo climate index against industrial-production growth
shows how closely the two series track each other (both standardized to
make them comparable on one axis).

``` r

z <- function(x) (x - mean(x)) / sd(x)
activity[, .(yearmonth, ifo = z(climate), ip = z(ip_growth))] |>
  melt(id.vars = "yearmonth") |>
  ggplot(aes(x = yearmonth, y = value, color = variable)) +
  geom_line() +
  labs(
    title = "ifo Business Climate and industrial production",
    subtitle = "Standardized (z-scores), monthly",
    caption = sprintf(
      "Sources: ifo Business Survey and Deutsche Bundesbank, %s.",
      format(max(activity$yearmonth), "%B %Y")
    )
  ) +
  scale_color_manual(
    values = c(ifo = "darkred", ip = "darkblue"),
    labels = c(ifo = "ifo Business Climate", ip = "Industrial production (YoY growth)")
  ) +
  theme_ifo()
```

![](leading-indicator_files/figure-html/comovement-1.png)

The two follow the same broad swings, though they drift apart at times,
and the contemporaneous correlation is moderate rather than tight:

``` r

cor(activity$climate, activity$ip_growth)
#> [1] 0.6185715
```

To examine the lead-lag structure, we use the cross-correlation
function. Negative lags describe the ifo index *leading* production
growth. We separate the headline climate index into the assessment of
the **current situation** and the forward-looking **expectations**.
Hüfner and Schröder stress the expectations component, since a leading
signal should come from what firms anticipate rather than from what they
already observe.

``` r

xc <- activity |>
  melt(
    id.vars = "ip_growth",
    measure.vars = c("situation", "expectation", "climate"),
    variable.name = "component",
    value.name = "ifo_value",
    variable.factor = FALSE
  ) |>
  _[,
    {
      cc <- ccf(ifo_value, ip_growth, lag.max = 12L, plot = FALSE)
      .(lag = as.integer(cc$lag), correlation = as.numeric(cc$acf))
    },
    by = component
  ]

ggplot(xc, aes(x = lag, y = correlation, color = component)) +
  geom_line() +
  geom_vline(xintercept = 0, linewidth = 0.3) +
  labs(
    title = "Cross-correlation with industrial-production growth",
    subtitle = "Negative lags: the ifo component leads production growth",
    x = "Lag (months)",
    y = "Correlation",
    caption = sprintf(
      "Sources: ifo Business Survey and Deutsche Bundesbank, %s.",
      format(max(activity$yearmonth), "%B %Y")
    )
  ) +
  scale_color_manual(
    values = c(climate = "darkred", expectation = "darkblue", situation = "darkgrey"),
    labels = c(
      climate = "Business Climate",
      expectation = "Business Expectations",
      situation = "Business Situation"
    )
  ) +
  theme_ifo() +
  theme(
    axis.title = element_text(),
    panel.grid.major.x = element_line(color = "grey85", linewidth = 0.2)
  )
```

![](leading-indicator_files/figure-html/crosscorrelation-1.png)

The lag at which each curve peaks orders the three components as the
theory suggests:

``` r

xc[, .SD[which.max(correlation)], by = component]
#>      component   lag correlation
#>         <char> <int>       <num>
#> 1:   situation     3   0.5683312
#> 2: expectation    -1   0.6112197
#> 3:     climate     0   0.6185715
```

The peak correlation occurs at lag -1 for expectations, 0 for the
climate index, and 3 for the situation assessment. Because negative lags
indicate a lead over production, only expectations peak ahead of
production, and the lead is short: the correlation is nearly flat
between lag -1 and lag 0. A formal test can determine whether the lead
holds after accounting for the history of production itself.

### Criterion 2: predictive content

#### Granger causality

A leading indicator should carry information about the *future* of the
reference series. The [Granger
causality](https://en.wikipedia.org/wiki/Granger_causality) test asks
whether past values of the ifo index improve a forecast of production
growth beyond production growth’s own past. We also test the reverse
direction: an indicator that merely reacts to production would be
predicted by it. This tests predictive information, not an economic
causal mechanism. We use three lags of each variable. The Schwarz
criterion prefers two lags, while the Akaike criterion selects twelve or
more once lags of a year are allowed, so we also run the reverse test
with twelve lags.

``` r

pval <- function(x) format(signif(x[["Pr(>F)"]][2L], 2L), scientific = FALSE)

forward <- lmtest::grangertest(ip_growth ~ climate, order = 3L, data = activity)
reverse <- lmtest::grangertest(climate ~ ip_growth, order = 3L, data = activity)
reverse_long <- lmtest::grangertest(climate ~ ip_growth, order = 12L, data = activity)
forward
#> Granger causality test
#> 
#> Model 1: ip_growth ~ Lags(ip_growth, 1:3) + Lags(climate, 1:3)
#> Model 2: ip_growth ~ Lags(ip_growth, 1:3)
#>   Res.Df Df      F    Pr(>F)    
#> 1    252                        
#> 2    255 -3 7.3648 9.474e-05 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
reverse
#> Granger causality test
#> 
#> Model 1: climate ~ Lags(climate, 1:3) + Lags(ip_growth, 1:3)
#> Model 2: climate ~ Lags(climate, 1:3)
#>   Res.Df Df     F Pr(>F)
#> 1    252                
#> 2    255 -3 0.392 0.7589
```

With three lags, the predictive relationship runs in one direction. Lags
of the ifo climate improve the production model (p = 0.000095), while
lags of production do not improve the climate model (p = 0.76). The
forward result also holds with longer lags, but the reverse result does
not: with twelve lags, production helps to predict the climate index as
well (p = 0.014).

Consistent with the cross-correlation, the forward-looking expectations
component gives a slightly stronger signal than the headline climate
index.

``` r

lmtest::grangertest(ip_growth ~ expectation, order = 3L, data = activity)
#> Granger causality test
#> 
#> Model 1: ip_growth ~ Lags(ip_growth, 1:3) + Lags(expectation, 1:3)
#> Model 2: ip_growth ~ Lags(ip_growth, 1:3)
#>   Res.Df Df      F    Pr(>F)    
#> 1    252                        
#> 2    255 -3 8.5017 2.118e-05 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

#### In-sample fit

The second criterion also asks the indicator to improve on a simple
autoregressive model of activity. Does the ifo index add anything beyond
what production growth already says about itself? We compare an
autoregressive benchmark that predicts production growth from its own
three lags against the same model augmented with three lags of the ifo
climate index (the specification underlying the Granger test above). The
comparison is in-sample: it measures fit, not out-of-sample forecast
accuracy.

``` r

dt <- activity |>
  _[, .(
    yearmonth,
    ip_growth,
    g1 = shift(ip_growth, 1L),
    g2 = shift(ip_growth, 2L),
    g3 = shift(ip_growth, 3L),
    c1 = shift(climate, 1L),
    c2 = shift(climate, 2L),
    c3 = shift(climate, 3L)
  )] |>
  na.omit()

fit_ar <- lm(ip_growth ~ g1 + g2 + g3, data = dt)
fit_ar_ifo <- lm(ip_growth ~ g1 + g2 + g3 + c1 + c2 + c3, data = dt)

rmse <- function(x) sqrt(mean(residuals(x)^2))
data.table(
  model = c("AR(3)", "AR(3) + ifo"),
  adj_r2 = c(summary(fit_ar)$adj.r.squared, summary(fit_ar_ifo)$adj.r.squared),
  rmse_in_sample = c(rmse(fit_ar), rmse(fit_ar_ifo))
)
#>          model    adj_r2 rmse_in_sample
#>         <char>     <num>          <num>
#> 1:       AR(3) 0.7474892       3.432924
#> 2: AR(3) + ifo 0.7650800       3.291656
```

Adding the climate index raises adjusted R² from 0.747 to 0.765 and
lowers in-sample RMSE from 3.43 to 3.29. The nested-model F test rejects
the three climate coefficients being jointly zero (p = 0.000095). This
is the same test used in the forward Granger comparison above:

``` r

anova(fit_ar, fit_ar_ifo)
#> Analysis of Variance Table
#> 
#> Model 1: ip_growth ~ g1 + g2 + g3
#> Model 2: ip_growth ~ g1 + g2 + g3 + c1 + c2 + c3
#>   Res.Df    RSS Df Sum of Sq      F    Pr(>F)    
#> 1    255 3052.3                                  
#> 2    252 2806.3  3    246.04 7.3648 9.474e-05 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

This F test assumes independent errors with constant variance. Neither
assumption is safe here: year-on-year growth rates of neighboring months
overlap by eleven months, which leaves the residuals autocorrelated at
lag twelve, and a few pandemic months are extreme. We therefore repeat
the test with Newey-West standard errors, which allow for
autocorrelation, and with HC3 standard errors, which are more cautious
when a few observations are influential. We also run it on the sample
before 2020.

``` r

robust_test <- function(data) {
  ar <- lm(formula(fit_ar), data = data)
  ar_ifo <- lm(formula(fit_ar_ifo), data = data)
  newey_west <- function(x) sandwich::NeweyWest(x, lag = 12L, prewhite = FALSE)
  list(
    months = nrow(data),
    classical = pval(anova(ar, ar_ifo)),
    newey_west = pval(lmtest::waldtest(ar, ar_ifo, vcov = newey_west)),
    hc3 = pval(lmtest::waldtest(ar, ar_ifo, vcov = sandwich::vcovHC))
  )
}
robust_scores <- rbindlist(
  list("Full sample" = robust_test(dt), "Before 2020" = robust_test(dt[year(yearmonth) < 2020L])),
  idcol = "sample"
)
robust_scores
#>         sample months classical newey_west    hc3
#>         <char>  <int>    <char>     <char> <char>
#> 1: Full sample    259  0.000095      0.014   0.14
#> 2: Before 2020    177    0.0011  0.0000095 0.0075
```

The full-sample evidence is weaker than the classical test suggests. The
p-value rises to 0.014 with Newey-West and to 0.14 with HC3 standard
errors, so the result depends on how much weight the pandemic months
receive. Before 2020, the climate index is significant under all three.

### Criterion 3: forecast value

In-sample fit does not guarantee a better forecast, so the third
criterion asks whether the indicator improves out-of-sample forecasts.
We switch from the index values used above to the balances: the
manufacturing vintages used below are balances, and Hüfner and Schröder
also work with the expectations balance. We compare the Germany-wide
climate, situation, and expectations balances in an expanding-window
design. We also include manufacturing expectations to test whether a
more closely matched survey series improves the forecast, as suggested
by Lehmann’s review. For manufacturing expectations, we use the value
first published for each month. This prevents later survey revisions
from entering earlier forecasts. The Germany-wide vintages start only in
April 2018, too late for the estimation window used here.

The transformation of the survey series may also affect the comparison.
Lehmann argues that survey indicators should either enter in levels when
the target is a cyclical component or be transformed like the forecast
target. Because our target is year-on-year production growth, we compare
the Germany-wide climate and expectations balances in levels and as
twelve-month differences. All specifications use the same sample, which
ends with the latest manufacturing vintage. Starting with ten years of
data, we re-estimate each model monthly and predict the next
observation.

``` r

germany_components <- survey_long |>
  _[series == "balance"] |>
  dcast(yearmonth ~ indicator, value.var = "value") |>
  setnames(
    c("climate", "situation", "expectation"),
    c("de_climate", "de_situation", "de_expectation")
  )
manufacturing_expectation <- setDT(ifo_vintage("manufacturing"))[
  vintage == yearmonth & series == "balance" & indicator == "expectation",
  .(yearmonth, mfg_expectation = value)
]
forecast_data <- mergelist(
  list(
    activity[, .(yearmonth, ip_growth)],
    germany_components,
    manufacturing_expectation
  ),
  on = "yearmonth",
  how = "inner"
)

diff12 <- function(x) x - shift(x, 12L)
survey_variables <- setdiff(names(forecast_data), c("yearmonth", "ip_growth"))
forecast_data[,
  paste0(survey_variables, "_diff") := lapply(.SD, diff12),
  .SDcols = survey_variables
]
lag_variables <- setdiff(names(forecast_data), "yearmonth")
lags <- 1:3
lag_columns <- paste0(rep(lag_variables, each = length(lags)), lags)
forecast_data[, (lag_columns) := shift(.SD, lags), .SDcols = lag_variables]
forecast_data <- na.omit(forecast_data)
initial_window <- 120L
forecast_months <- initial_window + seq_len(nrow(forecast_data) - initial_window)

indicators <- c(
  "Germany climate" = "de_climate",
  "Germany situation" = "de_situation",
  "Germany expectations" = "de_expectation",
  "Manufacturing expectations" = "mfg_expectation"
)
specs <- CJ(model = names(indicators), transformation = c("levels", "differences"), sorted = FALSE)[
  transformation == "levels" | model %in% c("Germany climate", "Germany expectations")
]
specs[, variable := indicators[model]]
specs[transformation == "differences", variable := paste0(variable, "_diff")]
ar_terms <- paste0("ip_growth", lags)

roll_forecast <- function(predictors, model, transformation) {
  formula <- reformulate(predictors, response = "ip_growth")
  predicted <- vapply(
    forecast_months,
    function(month) {
      fit <- lm(formula, data = forecast_data[seq_len(month - 1L)])
      predict(fit, newdata = forecast_data[month])
    },
    numeric(1L)
  )
  data.table(
    model,
    transformation,
    yearmonth = forecast_data$yearmonth[forecast_months],
    actual = forecast_data$ip_growth[forecast_months],
    predicted
  )
}

predictions <- rbindlist(c(
  list(roll_forecast(ar_terms, "AR(3)", "levels")),
  Map(
    function(variable, model, transformation) {
      roll_forecast(c(ar_terms, paste0(variable, lags)), model, transformation)
    },
    specs$variable,
    specs$model,
    specs$transformation
  )
))

forecast_scores <- predictions |>
  _[,
    .(months = .N, rmse = sqrt(mean((actual - predicted)^2))),
    by = .(model, transformation)
  ] |>
  _[, improvement_over_ar := 100 * (rmse[model == "AR(3)"] - rmse) / rmse[model == "AR(3)"]] |>
  _[, let(rmse = round(rmse, 2L), improvement_over_ar = round(improvement_over_ar, 1L))]
improvement <- function(which_model, which_transformation) {
  forecast_scores[
    model == which_model & transformation == which_transformation,
    improvement_over_ar
  ]
}
forecast_scores[]
#>                         model transformation months  rmse improvement_over_ar
#>                        <char>         <char>  <int> <num>               <num>
#> 1:                      AR(3)         levels    117  4.83                 0.0
#> 2:            Germany climate         levels    117  4.80                 0.5
#> 3:            Germany climate    differences    117  4.57                 5.4
#> 4:          Germany situation         levels    117  4.88                -1.0
#> 5:       Germany expectations         levels    117  4.79                 0.8
#> 6:       Germany expectations    differences    117  4.68                 3.0
#> 7: Manufacturing expectations         levels    117  4.58                 5.1
```

The 117 forecasts run from April 2016 to December 2025. The survey
series in levels repeat the ranking from the lead-lag analysis.
Germany-wide expectations lower RMSE by 0.8% relative to the AR
benchmark and the climate balance by 0.5%, while the situation balance
offers no improvement (-1%). Manufacturing expectations lower RMSE by
5.1%, so the closer sectoral match appears to matter. Matching the
transformation changes this picture. As twelve-month differences, the
Germany-wide climate balance lowers RMSE by 5.4%, on par with
manufacturing expectations in levels at 5.1%. Germany-wide expectations
improve to 3%. The differenced headline series therefore produces a
similar full-sample RMSE improvement to manufacturing expectations. This
remains a pseudo-out-of-sample exercise because industrial production
and the Germany-wide balances use their latest vintages. The
manufacturing series uses first-release values.

Are these gains statistically distinguishable from the benchmark? A
[Diebold and Mariano
(1995)](https://doi.org/10.1080/07350015.1995.10524599) test on the
squared-error differentials would be conservative here because the
models are nested: each survey model contains the AR(3) benchmark, so
its extra coefficients add estimation noise to its forecasts. [Clark and
West (2007)](https://doi.org/10.1016/j.jeconom.2006.05.023) correct for
this by adding the squared difference between the two forecasts back to
the loss differential. The adjusted statistic is approximately standard
normal, and the test is one-sided: does the survey model improve on the
benchmark?

``` r

clark_west <- function(actual, benchmark, predicted) {
  f <- (actual - benchmark)^2 - (actual - predicted)^2 + (benchmark - predicted)^2
  mean(f) / sqrt(var(f) / length(f))
}

survey_predictions <- predictions |>
  copy() |>
  _[, benchmark := predicted[model == "AR(3)"], by = yearmonth] |>
  _[model != "AR(3)"]
cw_scores <- survey_predictions |>
  _[,
    .(cw_statistic = clark_west(actual, benchmark, predicted)),
    by = .(model, transformation)
  ] |>
  _[, p_value := pnorm(-cw_statistic)]
cw_p <- function(which_model, which_transformation) {
  cw_scores[
    model == which_model & transformation == which_transformation,
    sprintf("%.2f", p_value)
  ]
}
cw_scores[, .(
  model,
  transformation,
  cw_statistic = round(cw_statistic, 2L),
  p_value = round(p_value, 2L)
)]
#>                         model transformation cw_statistic p_value
#>                        <char>         <char>        <num>   <num>
#> 1:            Germany climate         levels         0.99    0.16
#> 2:            Germany climate    differences         2.04    0.02
#> 3:          Germany situation         levels         0.53    0.30
#> 4:       Germany expectations         levels         1.28    0.10
#> 5:       Germany expectations    differences         1.68    0.05
#> 6: Manufacturing expectations         levels         1.90    0.03
```

In levels, only manufacturing expectations clear the 5% level (p =
0.03). Germany-wide expectations are borderline (p = 0.10), and the
climate and situation balances are clearly insignificant. As
twelve-month differences, the Germany-wide climate balance clears the 5%
level (p = 0.02), and expectations sit at the threshold (p = 0.05). The
transformation materially changes the ranking: evidence for added
predictive content is not confined to manufacturing expectations.
Whether that evidence rests on a few extreme months is the next
question.

### Criterion 2 revisited: stability over time

The second criterion also requires the relationship to be stable over
time, and the average RMSE hides when the forecast gains occur. We
accumulate the monthly difference in squared errors between the AR
benchmark and the three survey models with the largest gains. The line
rises when the survey model produces the smaller error and falls when
the benchmark does.

``` r

shown <- data.table(
  model = c("Germany expectations", "Manufacturing expectations", "Germany climate"),
  transformation = c("differences", "levels", "differences")
)
shown_predictions <- survey_predictions |>
  _[shown, on = .(model, transformation)] |>
  _[, label := paste0(model, " (", transformation, ")")] |>
  setorder(label, yearmonth)
forecast_gain <- shown_predictions[,
  .(
    yearmonth,
    cumulative_gain = cumsum((actual - benchmark)^2 - (actual - predicted)^2)
  ),
  by = label
]

ggplot(forecast_gain, aes(x = yearmonth, y = cumulative_gain, color = label)) +
  annotate(
    "rect",
    xmin = as.Date("2020-01-01"),
    xmax = as.Date("2021-12-31"),
    ymin = -Inf,
    ymax = Inf,
    fill = "grey90",
    color = NA
  ) +
  geom_hline(yintercept = 0, linewidth = 0.3) +
  geom_line() +
  labs(
    title = "Forecast gains are concentrated in the pandemic",
    subtitle = "Cumulative reduction in squared error relative to AR(3)",
    y = "Cumulative squared-error reduction",
    caption = sprintf(
      "Shaded area: January 2020 to December 2021.\nSources: ifo Business Survey and Deutsche Bundesbank, %s.",
      format(max(forecast_gain$yearmonth), "%B %Y")
    )
  ) +
  scale_color_manual(
    values = c(
      "Germany expectations (differences)" = "darkred",
      "Manufacturing expectations (levels)" = "darkblue",
      "Germany climate (differences)" = "darkgrey"
    )
  ) +
  guides(color = guide_legend(nrow = 2L)) +
  theme_ifo() +
  theme(axis.title.y = element_text())
```

![](leading-indicator_files/figure-html/forecast-stability-1.png)

Cumulative squared errors are dominated by the months with the largest
errors. Splitting the forecasts into three periods shows how each model
performs relative to the benchmark in calmer times:

``` r

period_scores <- shown_predictions |>
  _[,
    period := fcase(
      year(yearmonth) < 2020L , "before 2020" ,
      year(yearmonth) < 2022L , "2020-2021"   ,
      default = "from 2022"
    )
  ] |>
  _[,
    .(
      months = .N,
      improvement_over_ar = round(
        100 * (1 - sqrt(mean((actual - predicted)^2) / mean((actual - benchmark)^2))),
        1L
      ),
      p_value = signif(pnorm(-clark_west(actual, benchmark, predicted)), 2L)
    ),
    by = .(label, period)
  ]
period_improvement <- function(which_label, which_period) {
  period_scores[label == which_label & period == which_period, improvement_over_ar]
}
period_scores[]
#>                                  label      period months improvement_over_ar
#>                                 <char>      <char>  <int>               <num>
#> 1:       Germany climate (differences) before 2020     45                12.3
#> 2:       Germany climate (differences)   2020-2021     24                13.1
#> 3:       Germany climate (differences)   from 2022     48               -32.9
#> 4:  Germany expectations (differences) before 2020     45                12.7
#> 5:  Germany expectations (differences)   2020-2021     24                15.4
#> 6:  Germany expectations (differences)   from 2022     48               -53.0
#> 7: Manufacturing expectations (levels) before 2020     45                 3.7
#> 8: Manufacturing expectations (levels)   2020-2021     24                13.4
#> 9: Manufacturing expectations (levels)   from 2022     48               -32.8
#>    p_value
#>      <num>
#> 1: 0.00015
#> 2: 0.02900
#> 3: 0.35000
#> 4: 0.00026
#> 5: 0.04600
#> 6: 0.60000
#> 7: 0.02000
#> 8: 0.03400
#> 9: 0.39000
```

Before 2020, all three models beat the benchmark. The differenced
climate balance lowers RMSE by 12.3% and differenced expectations by
12.7%, compared with 3.7% for manufacturing expectations. The gains
continue through the pandemic and then reverse: from 2022, all three
models forecast worse than the benchmark, with RMSE higher by 32.9%,
53%, and 32.8%, respectively. The chart shows that these losses fall
between early 2022 and spring 2023. Since then the cumulative gains have
been nearly flat, so the survey models have performed about as well as
the benchmark.

### Summary

Measured against the three criteria, the evidence for the ifo indicators
is mixed:

1.  **Co-movement: met.** The ifo climate and production growth share
    the same broad swings. The lead is short, however, and only
    expectations peak ahead of production.
2.  **Predictive content: partly met.** The climate index adds
    information to an autoregressive model, clearly so before 2020. Over
    the full sample, the significance depends on the choice of standard
    errors, and the forecast gains are not stable over time.
3.  **Forecast value: partly met.** Manufacturing expectations and the
    differenced Germany-wide series improve on the benchmark over the
    full sample, but they lost ground in 2022 and early 2023 and have
    added little since.

### Caveats

**The pandemic has an outsized influence on the sample.** Most of the
cumulative forecast gain appears in 2020 and 2021. By the end of the
sample, differenced Germany-wide expectations have lost 76% of the gain
accumulated through 2021, the differenced climate balance 50%, and
manufacturing expectations 51%. The periods are also short, so their
p-values are only indicative.

**Year-on-year growth may understate the lead.** Lehmann argues that
growth rates still contain the trend of the original series and thereby
mask the leading properties of the ifo indicators. A cyclical component
of production would be an alternative target.

**Industrial production and the Germany-wide ifo series use their latest
vintages.** Manufacturing expectations use first-release values. The ifo
survey appears during its reference month, while official production
figures appear several weeks later and are revised. A fully real-time
nowcast would need release-date-aligned production vintages and could
not use unpublished production lags. See [Lehmann and Reif
(2021)](https://link.springer.com/article/10.1007/s41549-021-00055-5)
for a real-time comparison. This exercise demonstrates how to assess a
leading indicator. It does not settle the ifo survey’s forecasting
record.
