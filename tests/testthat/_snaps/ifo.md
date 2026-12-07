# ifo_url() errors if the page has no time series links

    Code
      ifo_url("germany")
    Condition
      Error:
      ! Found no time series links on https://www.ifo.de/en/ifo-time-series. ifo.de may have changed the page or be blocking automated requests.

# ifo_file() errors if the download is not a workbook

    Code
      ifo_file("export")
    Condition
      Error:
      ! ifo.de returned a web page instead of a workbook for https://www.ifo.de/en/download/ifo-export-expectations-november-2026. ifo.de may be blocking automated requests.

