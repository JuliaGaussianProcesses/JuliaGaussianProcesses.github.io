# JuliaGaussianProcesses.github.io

Combined documentation for the JuliaGaussianProcesses packages, built with
[MultiDocumenter.jl](https://github.com/JuliaComputing/MultiDocumenter.jl) and served at
https://juliagaussianprocesses.github.io/.

Each package still builds and deploys its own docs to its `gh-pages` branch. The
[Build and Deploy](.github/workflows/deploy.yml) workflow clones the `stable` and `dev`
docs of the packages listed in [`aggregate/make.jl`](aggregate/make.jl), adds a shared
navbar and search across all of them, and deploys the result to this repository's
`gh-pages` branch. It runs on every push to `main`, daily, and on demand
(`workflow_dispatch` or a `docs-updated` `repository_dispatch` event).

To add a package, add its name to `PACKAGES` in `aggregate/make.jl`.

To build locally:

```sh
julia --project=aggregate -e 'using Pkg; Pkg.instantiate()'
julia --project=aggregate aggregate/make.jl   # output in aggregate/build
```

Serve `aggregate/build` with any static file server. Opening the files directly does not
work, because search needs HTTP.

[Link to old website](https://github.com/JuliaGaussianProcesses/JuliaGaussianProcesses.github.io/tree/61ec9e246b5c1fe38c5c6a642ffb5e203f662071)
