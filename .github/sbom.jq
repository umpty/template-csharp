[.components[]? | select(.scope == "excluded") | ."bom-ref"] as $excluded
| .components = [
    .components[]?
    | select(.scope != "excluded")
    | ($reviewed[0]["\(.name)@\(.version)"] // null) as $license
    | if $license then .licenses = [{license: {name: $license}}] else . end
  ]
| .dependencies = [
    .dependencies[]?
    | select(.ref as $ref | $excluded | index([$ref]) | not)
    | if .dependsOn then .dependsOn -= $excluded else . end
  ]
