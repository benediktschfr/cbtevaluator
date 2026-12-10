# missing and outdated Node.js give install instructions

    Code
      .abort_node(list(state = "missing"))
    Condition
      Error in `.abort_node()`:
      ! Node.js wurde nicht gefunden.
      i `cbt` braucht Node.js; die R-Funktionen des Pakets funktionieren auch ohne.
      * Download (LTS-Version, Standardoptionen): <https://nodejs.org/en/download>
      * Windows: `winget install OpenJS.NodeJS.LTS`
      * macOS: `brew install node`
      * Linux: Paketmanager oder <https://github.com/nvm-sh/nvm>
      i Danach R neu starten und `cbtevaluator::install_cbt()` erneut ausführen.

---

    Code
      .abort_node(list(state = "old", version = "v18.19.0"))
    Condition
      Error in `.abort_node()`:
      ! Node.js v18.19.0 ist zu alt (benötigt wird Version 20 oder neuer).
      i `cbt` braucht Node.js; die R-Funktionen des Pakets funktionieren auch ohne.
      * Download (LTS-Version, Standardoptionen): <https://nodejs.org/en/download>
      * Windows: `winget install OpenJS.NodeJS.LTS`
      * macOS: `brew install node`
      * Linux: Paketmanager oder <https://github.com/nvm-sh/nvm>
      i Danach R neu starten und `cbtevaluator::install_cbt()` erneut ausführen.

# install_cbt stops early without Node.js

    Code
      install_cbt()
    Condition
      Error in `.abort_node()`:
      ! Node.js wurde nicht gefunden.
      i `cbt` braucht Node.js; die R-Funktionen des Pakets funktionieren auch ohne.
      * Download (LTS-Version, Standardoptionen): <https://nodejs.org/en/download>
      * Windows: `winget install OpenJS.NodeJS.LTS`
      * macOS: `brew install node`
      * Linux: Paketmanager oder <https://github.com/nvm-sh/nvm>
      i Danach R neu starten und `cbtevaluator::install_cbt()` erneut ausführen.

