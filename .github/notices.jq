($sbom[0].components // [] | map({
  key: "\(.name)/\(.version)",
  value: {license: ([.licenses[]? | .expression // .license.id // .license.name] | join(" OR ")), copyright}
}) | from_entries) as $known
| [
    inputs
    | (
        .targets[] | to_entries[]
        | select(.value.type == "package")
        | select([.value.runtime, .value.native | . // {} | keys[]] | any(endswith("_._") | not))
        | .key
      ),
      (.libraries | to_entries[] | select(.value.type == "runtimepack") | .key)
  ]
| unique[]
| ltrimstr("runtimepack.") as $key
| ($known[$key] // {license: (if startswith("runtimepack.") then "MIT" else "unknown" end)}) as $package
| ($key | split("/")) as [$name, $version]
| [$name, $version, $package.license, "\($root)/\($key | ascii_downcase)", ($package.copyright // "" | gsub("\\s+"; " "))]
| @tsv
