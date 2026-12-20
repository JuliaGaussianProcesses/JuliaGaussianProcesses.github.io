# Aggregates the Documenter docs of the JuliaGPs packages into one site with a shared
# navbar and search, using MultiDocumenter.jl. Each package keeps building and deploying
# its own docs to its gh-pages branch; this script only clones and combines them.
#
# Environment variables:
#   ROOTPATH  path the site is served at (default "/"; "/previews/PRn/" for PR previews)
#   OUTDIR    output directory (default aggregate/build)
#   CLONEDIR  where the gh-pages branches are cloned (default: a temporary directory)

using MultiDocumenter

const ORG = "JuliaGaussianProcesses"

# Order matters: the site root redirects to the first package.
const PACKAGES = ["AbstractGPs", "KernelFunctions", "ApproximateGPs", "TemporalGPs"]

# Only these versions are copied; older ones stay on each package's own site, which the
# version selector links to through "See All Versions".
const VERSIONS = ["stable", "dev"]

const rootpath = get(ENV, "ROOTPATH", "/")
const outdir = get(ENV, "OUTDIR", joinpath(@__DIR__, "build"))
const clonedir = get(ENV, "CLONEDIR", mktempdir())

package_site(pkg) = "https://juliagaussianprocesses.github.io/$pkg.jl/"

function clone_gh_pages(pkg)
    upstream = joinpath(clonedir, pkg)
    isdir(upstream) || run(
        `git clone --depth 1 --branch gh-pages --single-branch --no-tags
        https://github.com/$ORG/$pkg.jl.git $upstream`,
    )
    return upstream
end

# The packages insert the JuliaGPs navbar into every page on their own gh-pages
# (TuringLang/actions DocsNav). MultiDocumenter's navbar replaces it here, so it is removed
# from the clones before `make` (which rewrites the HTML and drops the comment markers).
# `make` then warns that each clone "has local changes -- not updating": that is expected.
const NAVBAR = r"<!-- NAVBAR START -->.*?<!-- NAVBAR END -->"s

function strip_package_navbars(upstream)
    # Only the copied versions; realpath because `stable` is usually a symlink to `vX.Y`.
    dirs = unique(realpath(joinpath(upstream, v)) for v in VERSIONS if ispath(joinpath(upstream, v)))
    for dir in dirs, (root, _, files) in walkdir(dir), file in files
        endswith(file, ".html") || continue
        path = joinpath(root, file)
        html = read(path, String)
        occursin(NAVBAR, html) && write(path, replace(html, NAVBAR => ""))
    end
end

# A package whose gh-pages has no deployed version yet (e.g. TemporalGPs before its first
# docs deployment) gets a plain link to its repository instead of a broken entry.
function navitem(pkg)
    upstream = clone_gh_pages(pkg)
    if !any(v -> isdir(joinpath(upstream, v)), VERSIONS)
        @warn "$pkg.jl has no deployed docs ($(join(VERSIONS, ", "))); linking to its repository"
        return MultiDocumenter.Link("$pkg.jl", "https://github.com/$ORG/$pkg.jl")
    end
    strip_package_navbars(upstream)
    return MultiDocumenter.MultiDocRef(;
        upstream,
        # Not "$pkg.jl": GitHub serves each package's own docs at /$pkg.jl/, and that
        # project site takes precedence over a same-named folder of this site.
        path = pkg,
        name = "$pkg.jl",
        # The package's own site stays the canonical copy for search engines.
        fix_canonical_url = false,
        versions = MultiDocumenter.VersionSelection(
            VERSIONS; all_versions_url = package_site(pkg),
        ),
    )
end

docs = map(navitem, PACKAGES)

MultiDocumenter.make(
    outdir,
    docs;
    assets_dir = joinpath(@__DIR__, "assets"),
    brand_image = MultiDocumenter.BrandImage("", joinpath("assets", "logo.png")),
    search_engine = MultiDocumenter.SearchConfig(;
        index_versions = VERSIONS,
        engine = MultiDocumenter.PageFind,
    ),
    rootpath,
)

# Serve files as they are (no Jekyll processing on GitHub Pages).
touch(joinpath(outdir, ".nojekyll"))
