# catalogue-customisations

Customise the admin UI of the OpenG2P catalogue (Master Data Service) for a
deployment, without forking or changing the
[`master-data-service`](https://github.com/OpenG2P/master-data-service) repo.
The catalogue keeps publishing its standard UI image; this repo builds a
customised one from the catalogue's UI source plus your changed files.

Concepts and the full guide:
[UI Customisations](https://docs.openg2p.org/platform/platform-services/master-data-service/ui-customisations).

| Path | What it is |
|---|---|
| `ui-overrides/` | Your changed and added files, at the same paths as in `master-data-ui/` |
| `ui-source.json` | Which catalogue UI to build on: repo, ref (branch, tag or commit) and path |
| `ui-protected-paths.txt` | Files `ui-overrides/` must not replace (sign-in, CSRF, API proxy) |
| `scripts/ui.sh` | Local development: `setup`, `sync`, `dev`, `build`, `reset` |
| `scripts/fetch-ui-source.sh`, `scripts/apply-ui-overrides.sh` | Used by `ui.sh` and the image build |
| `docker/ui/Dockerfile` | Builds the customised UI image |
| `helm/commons-services-values.yaml` | Runs your image in place of the standard UI |
| `.github/workflows/build-publish.yml` | CI: builds and publishes the image |

```bash
scripts/ui.sh setup      # fetch the catalogue UI into .ui-source/, make .app/, install packages
scripts/ui.sh dev        # start the dev server on .app/ (edit ui-overrides/, then scripts/ui.sh sync)
docker build -f docker/ui/Dockerfile -t <your-org>/catalogue-customisations-ui:local .
```

`.ui-source/` and `.app/` are generated; never edit them.
